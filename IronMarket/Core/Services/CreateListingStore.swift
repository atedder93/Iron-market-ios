import Foundation
import Observation

struct DraftListingPhoto: Identifiable, Equatable, Sendable {
    let id: UUID
    var jpegData: Data
}

@MainActor
@Observable
final class CreateListingStore {
    private let listingRepository: any ListingRepository
    private let sellerRepository: any SellerListingRepository
    private let uploadService: any ListingUploadService
    private let geocoder: any ListingGeocoding
    private let authStore: AuthStore

    var draft = CreateListingDraft()
    var photos: [DraftListingPhoto] = []
    var categories: [Category] = Category.seeded
    var fieldErrors: [String: String] = [:]
    var errorMessage: String?
    var progressMessage: String?
    var isPublishing = false
    var isLoadingCategories = false
    var didPublish = false
    var publishedListing: Listing?

    init(
        listingRepository: any ListingRepository,
        sellerRepository: any SellerListingRepository,
        uploadService: any ListingUploadService,
        geocoder: any ListingGeocoding,
        authStore: AuthStore
    ) {
        self.listingRepository = listingRepository
        self.sellerRepository = sellerRepository
        self.uploadService = uploadService
        self.geocoder = geocoder
        self.authStore = authStore
    }

    var remainingPhotoSlots: Int {
        max(0, CreateListingValidation.maxPhotos - photos.count)
    }

    func loadCategories() async {
        isLoadingCategories = true
        defer { isLoadingCategories = false }
        do {
            let loaded = try await listingRepository.fetchCategories()
            if !loaded.isEmpty {
                categories = loaded
            }
            if draft.categoryId == nil {
                draft.categoryId = categories.first?.id
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func applyPreset(_ metro: Metro) {
        draft.city = metro.name
        draft.region = metro.region
        draft.latitude = metro.coordinate.latitude
        draft.longitude = metro.coordinate.longitude
        fieldErrors["city"] = nil
        fieldErrors["region"] = nil
        errorMessage = nil
    }

    func locationDidChange() {
        if let preset = Metro.presets.first(where: {
            $0.name.compare(draft.city, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
                && $0.region.compare(draft.region, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }) {
            draft.latitude = preset.coordinate.latitude
            draft.longitude = preset.coordinate.longitude
            return
        }
        draft.latitude = nil
        draft.longitude = nil
    }

    func addJPEGPhotos(_ payloads: [Data]) {
        errorMessage = nil
        fieldErrors["photos"] = nil
        for payload in payloads {
            guard remainingPhotoSlots > 0 else {
                fieldErrors["photos"] = "You can add up to \(CreateListingValidation.maxPhotos) photos."
                break
            }
            guard let jpeg = ListingImageProcessor.jpegData(from: payload) else {
                errorMessage = "One of the selected photos could not be read."
                continue
            }
            photos.append(DraftListingPhoto(id: UUID(), jpegData: jpeg))
        }
        draft.photoCount = photos.count
    }

    func addPreparedJPEG(_ data: Data) {
        guard remainingPhotoSlots > 0 else {
            fieldErrors["photos"] = "You can add up to \(CreateListingValidation.maxPhotos) photos."
            return
        }
        photos.append(DraftListingPhoto(id: UUID(), jpegData: data))
        draft.photoCount = photos.count
        fieldErrors["photos"] = nil
    }

    func removePhoto(id: UUID) {
        photos.removeAll { $0.id == id }
        draft.photoCount = photos.count
        fieldErrors["photos"] = nil
    }

    func movePhoto(id: UUID, by offset: Int) {
        guard let index = photos.firstIndex(where: { $0.id == id }) else { return }
        let destination = index + offset
        guard photos.indices.contains(destination) else { return }
        photos.swapAt(index, destination)
    }

    @discardableResult
    func publish() async -> Bool {
        errorMessage = nil
        progressMessage = nil
        didPublish = false
        publishedListing = nil
        draft.photoCount = photos.count
        fieldErrors = CreateListingValidation.fieldErrors(for: draft)
        if let first = CreateListingValidation.firstError(for: draft) {
            errorMessage = first
            return false
        }

        guard let userId = authStore.userId else {
            authStore.presentAuthSheet()
            errorMessage = "Sign in to post a listing."
            return false
        }
        guard let categoryId = draft.categoryId, let priceCents = draft.parsedPriceCents else {
            errorMessage = "Check the listing details and try again."
            return false
        }

        isPublishing = true
        defer {
            isPublishing = false
            progressMessage = nil
        }

        do {
            progressMessage = "Looking up location…"
            let coordinate = try await resolvedCoordinate()

            let displayName = authStore.profile?.displayName.nilIfBlank
                ?? authStore.email?.split(separator: "@").first.map(String.init)
                ?? "IronMarket seller"

            let insert = ListingInsert(
                sellerId: userId,
                sellerDisplayName: displayName,
                categoryId: categoryId,
                title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
                description: draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
                priceCents: priceCents,
                currency: "USD",
                condition: draft.condition.rawValue,
                year: draft.parsedYear,
                make: draft.make.nilIfBlank,
                model: draft.model.nilIfBlank,
                hoursOrMiles: draft.parsedUsage,
                hoursOrMilesUnit: draft.parsedUsage == nil ? nil : draft.usageUnit.rawValue,
                city: draft.city.trimmingCharacters(in: .whitespacesAndNewlines),
                region: draft.region.trimmingCharacters(in: .whitespacesAndNewlines),
                country: "US",
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                status: ListingStatus.active.rawValue
            )

            progressMessage = "Creating listing…"
            var listing = try await sellerRepository.createListing(insert)

            var uploadedURLs: [URL] = []
            do {
                var imageRows: [ListingImageInsert] = []
                for (index, photo) in photos.enumerated() {
                    progressMessage = "Uploading photo \(index + 1) of \(photos.count)…"
                    let url = try await uploadService.uploadJPEG(
                        photo.jpegData,
                        userId: userId,
                        listingId: listing.id,
                        fileId: photo.id
                    )
                    uploadedURLs.append(url)
                    imageRows.append(
                        ListingImageInsert(
                            listingId: listing.id,
                            imageURL: url.absoluteString,
                            sortOrder: index
                        )
                    )
                }
                if !imageRows.isEmpty {
                    progressMessage = "Saving photos…"
                    try await sellerRepository.insertImages(imageRows)
                    listing.imageURLs = uploadedURLs
                }
            } catch {
                try? await sellerRepository.deleteListing(id: listing.id)
                for url in uploadedURLs {
                    try? await uploadService.deletePublicImage(at: url)
                }
                throw error
            }

            publishedListing = listing
            didPublish = true
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func resolvedCoordinate() async throws -> Coordinate {
        if let latitude = draft.latitude, let longitude = draft.longitude {
            return Coordinate(latitude: latitude, longitude: longitude)
        }
        let coordinate = try await geocoder.coordinate(city: draft.city, region: draft.region)
        draft.latitude = coordinate.latitude
        draft.longitude = coordinate.longitude
        return coordinate
    }
}
