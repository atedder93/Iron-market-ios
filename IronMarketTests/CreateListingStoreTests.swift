import XCTest
@testable import IronMarket

@MainActor
final class CreateListingStoreTests: XCTestCase {
    func testPublishCreatesListingUploadsPhotosAndSavesImageRows() async {
        let userId = UUID()
        let listingId = UUID()
        let authStore = await signedInStore(userId: userId)
        let sellerRepository = MockSellerListingRepository()
        sellerRepository.nextListingID = listingId
        let uploader = MockListingUploadService()
        let store = makeStore(
            authStore: authStore,
            sellerRepository: sellerRepository,
            uploader: uploader
        )
        fillValidDraft(store)
        store.applyPreset(Metro.presets[0])
        store.addPreparedJPEG(Data([0xFF, 0xD8, 0xFF]))
        store.addPreparedJPEG(Data([0xFF, 0xD8, 0xFE]))

        let published = await store.publish()
        XCTAssertTrue(published)
        XCTAssertTrue(store.didPublish)
        XCTAssertEqual(sellerRepository.createdInserts.count, 1)
        XCTAssertEqual(sellerRepository.createdInserts[0].sellerId, userId)
        XCTAssertEqual(sellerRepository.createdInserts[0].currency, "USD")
        XCTAssertEqual(sellerRepository.createdInserts[0].country, "US")
        XCTAssertEqual(sellerRepository.createdInserts[0].status, "active")
        XCTAssertEqual(sellerRepository.createdInserts[0].priceCents, 2_899_500)
        XCTAssertEqual(sellerRepository.createdInserts[0].city, "Charlotte")
        XCTAssertEqual(sellerRepository.createdInserts[0].latitude, 35.2271)
        XCTAssertEqual(uploader.uploaded.count, 2)
        XCTAssertTrue(uploader.uploaded[0].path.hasPrefix("\(userId.uuidString.lowercased())/\(listingId.uuidString.lowercased())/"))
        XCTAssertTrue(uploader.uploaded[0].path.hasSuffix(".jpg"))
        XCTAssertEqual(sellerRepository.insertedImages.map(\.sortOrder), [0, 1])
        XCTAssertEqual(store.publishedListing?.imageURLs.count, 2)
    }

    func testPublishStopsWhenValidationFails() async {
        let store = makeStore(
            authStore: await signedInStore(userId: UUID()),
            sellerRepository: MockSellerListingRepository(),
            uploader: MockListingUploadService()
        )

        let published = await store.publish()
        XCTAssertFalse(published)
        XCTAssertNotNil(store.errorMessage)
        XCTAssertFalse(store.fieldErrors.isEmpty)
    }

    func testPublishRollsBackListingWhenPhotoUploadFails() async {
        let sellerRepository = MockSellerListingRepository()
        let uploader = MockListingUploadService()
        uploader.shouldFailUploads = true
        let store = makeStore(
            authStore: await signedInStore(userId: UUID()),
            sellerRepository: sellerRepository,
            uploader: uploader
        )
        fillValidDraft(store)
        store.applyPreset(Metro.presets[1])
        store.addPreparedJPEG(Data([0xFF, 0xD8, 0xFF]))

        let published = await store.publish()
        XCTAssertFalse(published)
        XCTAssertEqual(store.errorMessage, "Could not upload photos.")
        XCTAssertTrue(sellerRepository.listings.isEmpty)
    }

    func testPublishUsesGeocoderWhenCoordinatesAreMissing() async {
        let geocoder = MockListingGeocoder(coordinate: Coordinate(latitude: 36.1627, longitude: -86.7816))
        let sellerRepository = MockSellerListingRepository()
        let store = CreateListingStore(
            listingRepository: MockListingRepository(),
            sellerRepository: sellerRepository,
            uploadService: MockListingUploadService(),
            geocoder: geocoder,
            authStore: await signedInStore(userId: UUID())
        )
        fillValidDraft(store)
        store.draft.city = "Raleigh"
        store.draft.region = "NC"
        store.locationDidChange()

        let published = await store.publish()
        XCTAssertTrue(published)
        XCTAssertEqual(sellerRepository.createdInserts[0].city, "Raleigh")
        XCTAssertEqual(sellerRepository.createdInserts[0].latitude, 36.1627)
        XCTAssertEqual(sellerRepository.createdInserts[0].longitude, -86.7816)
    }

    func testPhotoLimitAndReorder() {
        let store = makeStore(
            authStore: AuthStore(
                authService: MockAuthService(),
                sessionStore: InMemorySessionStore(),
                profileRepository: MockProfileRepository()
            ),
            sellerRepository: MockSellerListingRepository(),
            uploader: MockListingUploadService()
        )
        for index in 0..<7 {
            store.addPreparedJPEG(Data([UInt8(index)]))
        }
        XCTAssertEqual(store.photos.count, 6)
        XCTAssertEqual(store.fieldErrors["photos"], "You can add up to 6 photos.")

        let first = store.photos[0].id
        store.movePhoto(id: first, by: 1)
        XCTAssertEqual(store.photos[1].id, first)
        store.removePhoto(id: first)
        XCTAssertEqual(store.photos.count, 5)
    }

    private func makeStore(
        authStore: AuthStore,
        sellerRepository: MockSellerListingRepository,
        uploader: MockListingUploadService
    ) -> CreateListingStore {
        CreateListingStore(
            listingRepository: MockListingRepository(),
            sellerRepository: sellerRepository,
            uploadService: uploader,
            geocoder: MockListingGeocoder(),
            authStore: authStore
        )
    }

    private func fillValidDraft(_ store: CreateListingStore) {
        store.draft.title = "2019 Ford F-150 XLT SuperCrew 4x4"
        store.draft.categoryId = Category.seeded[0].id
        store.draft.priceText = "28995"
        store.draft.condition = .usedGood
        store.draft.yearText = "2019"
        store.draft.make = "Ford"
        store.draft.model = "F-150 XLT"
        store.draft.usageText = "61400"
        store.draft.usageUnit = .miles
        store.draft.description = "One-owner work truck with tow package and clean service history."
        store.draft.city = "Charlotte"
        store.draft.region = "NC"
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
