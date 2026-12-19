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
    private let tokenBox: AuthTokenBox

    init(
        listingRepository: (any ListingRepository)? = nil,
        locationManager: LocationManager? = nil,
        authStore: AuthStore? = nil,
        favoritesRepository: (any FavoritesRepository)? = nil,
        messagingRepository: (any MessagingRepository)? = nil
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

        if let authStore {
            resolvedAuthStore = authStore
            favorites = favoritesRepository ?? MockFavoritesRepository()
            messaging = messagingRepository ?? MockMessagingRepository()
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
        } else {
            let profiles = MockProfileRepository()
            resolvedAuthStore = AuthStore(
                authService: MockAuthService(),
                sessionStore: InMemorySessionStore(),
                profileRepository: profiles
            )
            favorites = favoritesRepository ?? MockFavoritesRepository()
            messaging = messagingRepository ?? MockMessagingRepository()
        }

        tokenBox.store = resolvedAuthStore
        self.authStore = resolvedAuthStore
        self.favoritesStore = FavoritesStore(repository: favorites, authStore: resolvedAuthStore)
        self.messagingStore = MessagingStore(repository: messaging, authStore: resolvedAuthStore)
    }

    func bootstrap() async {
        await authStore.restoreSession()
        await favoritesStore.refresh()
        await messagingStore.refreshInbox()
    }

    func refreshAuthenticatedData() async {
        await favoritesStore.refresh()
        await messagingStore.refreshInbox()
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
