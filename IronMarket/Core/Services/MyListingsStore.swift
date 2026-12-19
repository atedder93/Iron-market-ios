import Foundation
import Observation

@MainActor
@Observable
final class MyListingsStore {
    private let repository: any SellerListingRepository
    private let uploadService: any ListingUploadService
    private let authStore: AuthStore

    var listings: [Listing] = []
    var isLoading = false
    var errorMessage: String?
    var actionError: String?
    var listingPendingDeletion: Listing?
    var mutatingListingID: UUID?

    init(
        repository: any SellerListingRepository,
        uploadService: any ListingUploadService,
        authStore: AuthStore
    ) {
        self.repository = repository
        self.uploadService = uploadService
        self.authStore = authStore
    }

    func refresh() async {
        guard let sellerId = authStore.userId else {
            listings = []
            errorMessage = nil
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            listings = try await repository.fetchMyListings(sellerId: sellerId)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    @discardableResult
    func toggleSoldStatus(for listing: Listing) async -> Bool {
        actionError = nil
        let nextStatus = listing.isSold ? ListingStatus.active.rawValue : ListingStatus.sold.rawValue
        mutatingListingID = listing.id
        defer { mutatingListingID = nil }
        do {
            let updated = try await repository.updateStatus(listingId: listing.id, status: nextStatus)
            if let index = listings.firstIndex(where: { $0.id == listing.id }) {
                listings[index] = updated
            }
            return true
        } catch {
            actionError = error.localizedDescription
            return false
        }
    }

    func confirmDelete(_ listing: Listing) {
        listingPendingDeletion = listing
    }

    func cancelDelete() {
        listingPendingDeletion = nil
    }

    @discardableResult
    func deletePendingListing() async -> Bool {
        guard let listing = listingPendingDeletion else { return false }
        return await delete(listing)
    }

    @discardableResult
    func delete(_ listing: Listing) async -> Bool {
        actionError = nil
        mutatingListingID = listing.id
        defer {
            mutatingListingID = nil
            listingPendingDeletion = nil
        }
        do {
            try await repository.deleteListing(id: listing.id)
            for url in listing.imageURLs {
                try? await uploadService.deletePublicImage(at: url)
            }
            listings.removeAll { $0.id == listing.id }
            return true
        } catch {
            actionError = error.localizedDescription
            return false
        }
    }
}
