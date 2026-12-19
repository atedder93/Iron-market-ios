import Foundation

protocol FavoritesRepository: Sendable {
    func fetchFavoriteIDs() async throws -> Set<UUID>
    func fetchSavedListings() async throws -> [Listing]
    func addFavorite(listingId: UUID, userId: UUID) async throws
    func removeFavorite(listingId: UUID, userId: UUID) async throws
}

struct SupabaseFavoritesRepository: FavoritesRepository {
    let client: SupabaseAPIClient
    let tokens: any AuthTokenProviding

    func fetchFavoriteIDs() async throws -> Set<UUID> {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/favorites", queryItems: [
            URLQueryItem(name: "select", value: "listing_id")
        ])
        let request = client.authenticatedRequest(url: url, method: "GET", accessToken: token)
        let rows: [FavoriteIDRow] = try await client.send(request)
        return Set(rows.map(\.listingId))
    }

    func fetchSavedListings() async throws -> [Listing] {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/favorites", queryItems: [
            URLQueryItem(
                name: "select",
                value: "listing_id,created_at,listings(*,categories(slug),listing_images(listing_id,image_url,sort_order))"
            ),
            URLQueryItem(name: "order", value: "created_at.desc")
        ])
        let request = client.authenticatedRequest(url: url, method: "GET", accessToken: token)
        let rows: [FavoriteListingRow] = try await client.send(request)
        return rows.compactMap(\.listings)
    }

    func addFavorite(listingId: UUID, userId: UUID) async throws {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/favorites")
        var request = client.authenticatedRequest(url: url, method: "POST", accessToken: token)
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "user_id": userId.uuidString.lowercased(),
            "listing_id": listingId.uuidString.lowercased()
        ])
        _ = try await client.sendData(request)
    }

    func removeFavorite(listingId: UUID, userId: UUID) async throws {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/favorites", queryItems: [
            URLQueryItem(name: "user_id", value: "eq.\(userId.uuidString.lowercased())"),
            URLQueryItem(name: "listing_id", value: "eq.\(listingId.uuidString.lowercased())")
        ])
        let request = client.authenticatedRequest(url: url, method: "DELETE", accessToken: token)
        _ = try await client.sendData(request)
    }
}

final class MockFavoritesRepository: FavoritesRepository, @unchecked Sendable {
    var listingsByID: [UUID: Listing]
    var favoriteIDs: Set<UUID>
    var shouldFailMutations = false
    var mutationError: Error = APIError.message("Could not update favorites.")

    init(listings: [Listing] = MockListingRepository.seededListings, favoriteIDs: Set<UUID> = []) {
        self.listingsByID = Dictionary(uniqueKeysWithValues: listings.map { ($0.id, $0) })
        self.favoriteIDs = favoriteIDs
    }

    func fetchFavoriteIDs() async throws -> Set<UUID> {
        favoriteIDs
    }

    func fetchSavedListings() async throws -> [Listing] {
        favoriteIDs.compactMap { listingsByID[$0] }
    }

    func addFavorite(listingId: UUID, userId: UUID) async throws {
        if shouldFailMutations { throw mutationError }
        favoriteIDs.insert(listingId)
    }

    func removeFavorite(listingId: UUID, userId: UUID) async throws {
        if shouldFailMutations { throw mutationError }
        favoriteIDs.remove(listingId)
    }
}

private struct FavoriteIDRow: Decodable {
    let listingId: UUID

    enum CodingKeys: String, CodingKey {
        case listingId = "listing_id"
    }
}

struct FavoriteListingRow: Decodable, Sendable {
    let listingId: UUID
    let createdAt: Date?
    let listings: Listing?

    enum CodingKeys: String, CodingKey {
        case listingId = "listing_id"
        case createdAt = "created_at"
        case listings
    }
}
