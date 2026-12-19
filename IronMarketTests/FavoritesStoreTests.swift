import XCTest
@testable import IronMarket

@MainActor
final class FavoritesStoreTests: XCTestCase {
    func testOptimisticToggleAddsThenRemovesFavorite() async {
        let listing = MockListingRepository.seededListings[0]
        let authStore = await signedInStore()
        let repository = MockFavoritesRepository()
        let store = FavoritesStore(repository: repository, authStore: authStore)

        let added = await store.toggle(listing)
        XCTAssertTrue(added)
        XCTAssertTrue(store.isFavorite(listing.id))
        XCTAssertEqual(store.savedListings.map(\.id), [listing.id])

        let removed = await store.toggle(listing)
        XCTAssertTrue(removed)
        XCTAssertFalse(store.isFavorite(listing.id))
        XCTAssertTrue(store.savedListings.isEmpty)
    }

    func testToggleRollsBackWhenRepositoryFails() async {
        let listing = MockListingRepository.seededListings[1]
        let authStore = await signedInStore()
        let repository = MockFavoritesRepository()
        repository.shouldFailMutations = true
        let store = FavoritesStore(repository: repository, authStore: authStore)

        let result = await store.toggle(listing)
        XCTAssertFalse(result)
        XCTAssertFalse(store.isFavorite(listing.id))
        XCTAssertTrue(store.savedListings.isEmpty)
        XCTAssertNotNil(store.lastToggleError)
    }

    func testRefreshLoadsSavedListingsForSignedInUser() async {
        let listing = MockListingRepository.seededListings[2]
        let authStore = await signedInStore()
        let repository = MockFavoritesRepository(favoriteIDs: [listing.id])
        let store = FavoritesStore(repository: repository, authStore: authStore)

        await store.refresh()
        XCTAssertEqual(store.favoriteIDs, [listing.id])
        XCTAssertEqual(store.savedListings.map(\.id), [listing.id])
    }

    func testDecodesFavoriteRowsWithNestedListing() throws {
        let json = """
        [
          {
            "listing_id": "73426cc4-f31f-476c-bd4b-4d0550553d0d",
            "created_at": "2026-12-19T19:25:13.01924+00:00",
            "listings": {
              "id": "73426cc4-f31f-476c-bd4b-4d0550553d0d",
              "seller_id": null,
              "seller_display_name": "Carolina Fleet Sales",
              "category_id": "491eb5b0-8445-4719-879d-18bb46844a72",
              "title": "2019 Ford F-150 XLT SuperCrew 4x4",
              "description": "Work truck",
              "price_cents": 2899500,
              "currency": "USD",
              "condition": "Used - Good",
              "year": 2019,
              "make": "Ford",
              "model": "F-150 XLT",
              "hours_or_miles": 61400,
              "hours_or_miles_unit": "miles",
              "city": "Charlotte",
              "region": "NC",
              "country": "US",
              "latitude": 35.2271,
              "longitude": -80.8431,
              "status": "active",
              "created_at": "2026-12-19T19:25:13.01924+00:00",
              "updated_at": "2026-12-19T19:25:13.01924+00:00",
              "categories": { "slug": "vehicles" },
              "listing_images": [
                {
                  "listing_id": "73426cc4-f31f-476c-bd4b-4d0550553d0d",
                  "image_url": "https://images.unsplash.com/photo-1551830820-330a71b99659?w=1600&q=80&auto=format&fit=crop",
                  "sort_order": 0
                }
              ]
            }
          }
        ]
        """.data(using: .utf8)!

        let rows = try SupabaseJSON.decoder.decode([FavoriteListingRow].self, from: json)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].listings?.title, "2019 Ford F-150 XLT SuperCrew 4x4")
        XCTAssertEqual(rows[0].listings?.categorySlug, "vehicles")
        XCTAssertEqual(rows[0].listings?.imageURLs.count, 1)
    }

    private func signedInStore() async -> AuthStore {
        let userId = UUID()
        let session = AuthSession(
            accessToken: "access",
            refreshToken: "refresh",
            expiresAt: Date().addingTimeInterval(3_600),
            user: AuthUser(id: userId, email: "buyer@example.com")
        )
        var auth = MockAuthService()
        auth.signInResult = .success(session)
        let authStore = AuthStore(
            authService: auth,
            sessionStore: InMemorySessionStore(),
            profileRepository: MockProfileRepository()
        )
        _ = await authStore.signIn(email: "buyer@example.com", password: "secret1")
        return authStore
    }
}
