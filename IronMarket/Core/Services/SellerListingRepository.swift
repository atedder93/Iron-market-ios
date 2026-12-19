import Foundation

protocol SellerListingRepository: Sendable {
    func createListing(_ insert: ListingInsert) async throws -> Listing
    func insertImages(_ images: [ListingImageInsert]) async throws
    func fetchMyListings(sellerId: UUID) async throws -> [Listing]
    func updateStatus(listingId: UUID, status: String) async throws -> Listing
    func deleteListing(id: UUID) async throws
}

struct SupabaseSellerListingRepository: SellerListingRepository {
    let client: SupabaseAPIClient
    let tokens: any AuthTokenProviding

    private let listingSelect = "*,categories(slug),listing_images(listing_id,image_url,sort_order)"

    func createListing(_ insert: ListingInsert) async throws -> Listing {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/listings", queryItems: [
            URLQueryItem(name: "select", value: listingSelect)
        ])
        var request = client.authenticatedRequest(url: url, method: "POST", accessToken: token)
        request.httpBody = try SupabaseJSON.encoder.encode(insert)
        let listings: [Listing] = try await client.send(request)
        guard let listing = listings.first else {
            throw APIError.message("Could not create the listing.")
        }
        return listing
    }

    func insertImages(_ images: [ListingImageInsert]) async throws {
        guard !images.isEmpty else { return }
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/listing_images", queryItems: [
            URLQueryItem(name: "select", value: "id,listing_id,image_url,sort_order")
        ])
        var request = client.authenticatedRequest(url: url, method: "POST", accessToken: token)
        request.httpBody = try SupabaseJSON.encoder.encode(images)
        _ = try await client.sendData(request)
    }

    func fetchMyListings(sellerId: UUID) async throws -> [Listing] {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/listings", queryItems: [
            URLQueryItem(name: "select", value: listingSelect),
            URLQueryItem(name: "seller_id", value: "eq.\(sellerId.uuidString.lowercased())"),
            URLQueryItem(name: "order", value: "created_at.desc")
        ])
        let request = client.authenticatedRequest(url: url, method: "GET", accessToken: token)
        return try await client.send(request)
    }

    func updateStatus(listingId: UUID, status: String) async throws -> Listing {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/listings", queryItems: [
            URLQueryItem(name: "id", value: "eq.\(listingId.uuidString.lowercased())"),
            URLQueryItem(name: "select", value: listingSelect)
        ])
        var request = client.authenticatedRequest(url: url, method: "PATCH", accessToken: token)
        request.httpBody = try SupabaseJSON.encoder.encode(ListingStatusUpdate(status: status))
        let listings: [Listing] = try await client.send(request)
        guard let listing = listings.first else {
            throw APIError.message("Could not update that listing.")
        }
        return listing
    }

    func deleteListing(id: UUID) async throws {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/listings", queryItems: [
            URLQueryItem(name: "id", value: "eq.\(id.uuidString.lowercased())")
        ])
        let request = client.authenticatedRequest(url: url, method: "DELETE", accessToken: token)
        _ = try await client.sendData(request)
    }
}

final class MockSellerListingRepository: SellerListingRepository, @unchecked Sendable {
    var listings: [Listing]
    var createdInserts: [ListingInsert] = []
    var insertedImages: [ListingImageInsert] = []
    var shouldFailMutations = false
    var mutationError: Error = APIError.message("Could not update listings.")
    var nextListingID = UUID()

    init(listings: [Listing] = []) {
        self.listings = listings
    }

    func createListing(_ insert: ListingInsert) async throws -> Listing {
        if shouldFailMutations { throw mutationError }
        createdInserts.append(insert)
        let listing = Listing(
            id: nextListingID,
            sellerId: insert.sellerId,
            sellerDisplayName: insert.sellerDisplayName,
            categoryId: insert.categoryId,
            categorySlug: Category.seeded.first { $0.id == insert.categoryId }?.slug ?? "",
            title: insert.title,
            description: insert.description,
            priceCents: insert.priceCents,
            currency: insert.currency,
            condition: insert.condition,
            year: insert.year,
            make: insert.make,
            model: insert.model,
            hoursOrMiles: insert.hoursOrMiles,
            hoursOrMilesUnit: insert.hoursOrMilesUnit,
            city: insert.city,
            region: insert.region,
            country: insert.country,
            latitude: insert.latitude,
            longitude: insert.longitude,
            status: insert.status,
            createdAt: .now,
            updatedAt: .now,
            imageURLs: []
        )
        listings.insert(listing, at: 0)
        nextListingID = UUID()
        return listing
    }

    func insertImages(_ images: [ListingImageInsert]) async throws {
        if shouldFailMutations { throw mutationError }
        insertedImages.append(contentsOf: images)
        for image in images {
            guard let index = listings.firstIndex(where: { $0.id == image.listingId }) else { continue }
            var listing = listings[index]
            if let url = URL(string: image.imageURL) {
                listing.imageURLs.append(url)
            }
            listings[index] = listing
        }
    }

    func fetchMyListings(sellerId: UUID) async throws -> [Listing] {
        listings.filter { $0.sellerId == sellerId }
    }

    func updateStatus(listingId: UUID, status: String) async throws -> Listing {
        if shouldFailMutations { throw mutationError }
        guard let index = listings.firstIndex(where: { $0.id == listingId }) else {
            throw APIError.message("Could not update that listing.")
        }
        let updated = listings[index].withStatus(status)
        listings[index] = updated
        return updated
    }

    func deleteListing(id: UUID) async throws {
        if shouldFailMutations { throw mutationError }
        listings.removeAll { $0.id == id }
    }
}
