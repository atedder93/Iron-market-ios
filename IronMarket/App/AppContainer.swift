import Foundation
import Observation

@MainActor
@Observable
final class AppContainer {
    let listingRepository: any ListingRepository
    let locationManager: LocationManager
    let usesMockData: Bool
    let authStore: AuthStore
    let favoritesStore: FavoritesStore
    let messagingStore: MessagingStore
    let myListingsStore: MyListingsStore
    var catalogRevision = 0
    private let tokenBox: AuthTokenBox
    private let sellerListingRepository: any SellerListingRepository
    private let listingUploadService: any ListingUploadService
    private let listingGeocoder: any ListingGeocoding

    init(
        listingRepository: (any ListingRepository)? = nil,
        locationManager: LocationManager? = nil,
        authStore: AuthStore? = nil,
        favoritesRepository: (any FavoritesRepository)? = nil,
        messagingRepository: (any MessagingRepository)? = nil,
        sellerListingRepository: (any SellerListingRepository)? = nil,
        listingUploadService: (any ListingUploadService)? = nil,
        listingGeocoder: (any ListingGeocoding)? = nil
    ) {
        self.locationManager = locationManager ?? LocationManager()

        let resolvedListingRepository: any ListingRepository
        if let listingRepository {
            resolvedListingRepository = listingRepository
            self.usesMockData = listingRepository is MockListingRepository
        } else if let config = SupabaseConfig.load() {
            resolvedListingRepository = SupabaseListingRepository(config: config)
            self.usesMockData = false
        } else {
            resolvedListingRepository = MockListingRepository()
            self.usesMockData = true
        }
        self.listingRepository = resolvedListingRepository

        let tokenBox = AuthTokenBox()
        self.tokenBox = tokenBox

        let resolvedAuthStore: AuthStore
        let favorites: any FavoritesRepository
        let messaging: any MessagingRepository
        let sellerListings: any SellerListingRepository
        let uploads: any ListingUploadService

        if let authStore {
            resolvedAuthStore = authStore
            favorites = favoritesRepository ?? MockFavoritesRepository()
            messaging = messagingRepository ?? MockMessagingRepository()
            sellerListings = sellerListingRepository ?? MockSellerListingRepository()
            uploads = listingUploadService ?? MockListingUploadService()
        } else if let config = SupabaseConfig.load() {
            let client = SupabaseAPIClient(config: config)
            let profiles = SupabaseProfileRepository(client: client, tokens: tokenBox)
            resolvedAuthStore = AuthStore(
                authService: SupabaseAuthService(client: client),
                sessionStore: KeychainSessionStore(),
                profileRepository: profiles
            )
            favorites = favoritesRepository ?? SupabaseFavoritesRepository(client: client, tokens: tokenBox)
            messaging = messagingRepository ?? SupabaseMessagingRepository(
                client: client,
                tokens: tokenBox,
                listingRepository: resolvedListingRepository,
                profileRepository: profiles
            )
            sellerListings = sellerListingRepository ?? SupabaseSellerListingRepository(client: client, tokens: tokenBox)
            uploads = listingUploadService ?? SupabaseListingUploadService(client: client, tokens: tokenBox)
        } else {
            let profiles = MockProfileRepository()
            resolvedAuthStore = AuthStore(
                authService: MockAuthService(),
                sessionStore: InMemorySessionStore(),
                profileRepository: profiles
            )
            favorites = favoritesRepository ?? MockFavoritesRepository()
            messaging = messagingRepository ?? MockMessagingRepository()
            sellerListings = sellerListingRepository ?? MockSellerListingRepository()
            uploads = listingUploadService ?? MockListingUploadService()
        }

        tokenBox.store = resolvedAuthStore
        self.authStore = resolvedAuthStore
        self.favoritesStore = FavoritesStore(repository: favorites, authStore: resolvedAuthStore)
        self.messagingStore = MessagingStore(repository: messaging, authStore: resolvedAuthStore)
        self.sellerListingRepository = sellerListings
        self.listingUploadService = uploads
        self.listingGeocoder = listingGeocoder ?? ListingGeocoder()
        self.myListingsStore = MyListingsStore(
            repository: sellerListings,
            uploadService: uploads,
            authStore: resolvedAuthStore
        )
    }

    func bootstrap() async {
        await authStore.restoreSession()
        await favoritesStore.refresh()
        await messagingStore.refreshInbox()
        await myListingsStore.refresh()
    }

    func refreshAuthenticatedData() async {
        await favoritesStore.refresh()
        await messagingStore.refreshInbox()
        await myListingsStore.refresh()
    }

    func noteCatalogChanged() {
        catalogRevision += 1
    }

    func makeCreateListingStore() -> CreateListingStore {
        CreateListingStore(
            listingRepository: listingRepository,
            sellerRepository: sellerListingRepository,
            uploadService: listingUploadService,
            geocoder: listingGeocoder,
            authStore: authStore
        )
    }
}

final class AuthTokenBox: AuthTokenProviding, @unchecked Sendable {
    weak var store: AuthStore?

    var currentUserId: UUID? {
        get async { await store?.userId }
    }

    func validAccessToken() async throws -> String {
        guard let store else { throw APIError.unauthenticated }
        return try await store.validAccessToken()
    }
}
