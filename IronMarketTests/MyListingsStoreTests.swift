import XCTest
@testable import IronMarket

@MainActor
final class MyListingsStoreTests: XCTestCase {
    func testRefreshLoadsSellerListingsIncludingSold() async {
        let sellerId = UUID()
        let active = listing(sellerId: sellerId, status: "active", title: "Active excavator")
        let sold = listing(sellerId: sellerId, status: "sold", title: "Sold dozer")
        let other = listing(sellerId: UUID(), status: "active", title: "Someone else's truck")
        let store = MyListingsStore(
            repository: MockSellerListingRepository(listings: [active, sold, other]),
            uploadService: MockListingUploadService(),
            authStore: await signedInStore(userId: sellerId)
        )

        await store.refresh()
        XCTAssertEqual(Set(store.listings.map(\.title)), ["Active excavator", "Sold dozer"])
    }

    func testToggleMarksActiveListingSoldThenRelists() async {
        let sellerId = UUID()
        let listing = listing(sellerId: sellerId, status: "active", title: "Track loader")
        let repository = MockSellerListingRepository(listings: [listing])
        let store = MyListingsStore(
            repository: repository,
            uploadService: MockListingUploadService(),
            authStore: await signedInStore(userId: sellerId)
        )
        await store.refresh()

        let sold = await store.toggleSoldStatus(for: listing)
        XCTAssertTrue(sold)
        XCTAssertEqual(store.listings[0].status, "sold")

        let relisted = await store.toggleSoldStatus(for: store.listings[0])
        XCTAssertTrue(relisted)
        XCTAssertEqual(store.listings[0].status, "active")
    }

    func testDeleteRemovesListingAndCleansStorageURLs() async {
        let sellerId = UUID()
        var listing = listing(sellerId: sellerId, status: "active", title: "Forklift")
        listing.imageURLs = [
            URL(string: "https://example.supabase.co/storage/v1/object/public/listing-images/\(sellerId.uuidString.lowercased())/\(listing.id.uuidString.lowercased())/photo.jpg")!
        ]
        let repository = MockSellerListingRepository(listings: [listing])
        let uploader = MockListingUploadService()
        let store = MyListingsStore(
            repository: repository,
            uploadService: uploader,
            authStore: await signedInStore(userId: sellerId)
        )
        await store.refresh()
        store.confirmDelete(listing)

        let deleted = await store.deletePendingListing()
        XCTAssertTrue(deleted)
        XCTAssertTrue(store.listings.isEmpty)
        XCTAssertTrue(repository.listings.isEmpty)
        XCTAssertEqual(uploader.deletedURLs, listing.imageURLs)
        XCTAssertNil(store.listingPendingDeletion)
    }

    func testToggleAndDeleteSurfaceRepositoryErrors() async {
        let sellerId = UUID()
        let listing = listing(sellerId: sellerId, status: "active", title: "ATV")
        let repository = MockSellerListingRepository(listings: [listing])
        repository.shouldFailMutations = true
        let store = MyListingsStore(
            repository: repository,
            uploadService: MockListingUploadService(),
            authStore: await signedInStore(userId: sellerId)
        )
        await store.refresh()

        let toggled = await store.toggleSoldStatus(for: listing)
        XCTAssertFalse(toggled)
        XCTAssertEqual(store.actionError, "Could not update listings.")
        XCTAssertEqual(store.listings[0].status, "active")

        store.actionError = nil
        let deleted = await store.delete(listing)
        XCTAssertFalse(deleted)
        XCTAssertEqual(store.actionError, "Could not update listings.")
        XCTAssertEqual(store.listings.count, 1)
    }

    private func listing(sellerId: UUID, status: String, title: String) -> Listing {
        Listing(
            id: UUID(),
            sellerId: sellerId,
            sellerDisplayName: "Fleet Seller",
            categoryId: Category.seeded[0].id,
            categorySlug: "vehicles",
            title: title,
            description: "Work-ready machine",
            priceCents: 1_000_000,
            condition: "Used - Good",
            year: 2018,
            make: "Cat",
            model: "320",
            hoursOrMiles: 1200,
            hoursOrMilesUnit: "hours",
            city: "Charlotte",
            region: "NC",
            latitude: 35.2271,
            longitude: -80.8431,
            status: status
        )
    }

    private func signedInStore(userId: UUID) async -> AuthStore {
        let session = AuthSession(
            accessToken: "access",
            refreshToken: "refresh",
            expiresAt: Date().addingTimeInterval(3_600),
            user: AuthUser(id: userId, email: "seller@example.com")
        )
        var auth = MockAuthService()
        auth.signInResult = .success(session)
        let authStore = AuthStore(
            authService: auth,
            sessionStore: InMemorySessionStore(),
            profileRepository: MockProfileRepository()
        )
        _ = await authStore.signIn(email: "seller@example.com", password: "secret1")
        return authStore
    }
}
