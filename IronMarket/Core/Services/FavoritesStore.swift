import Foundation
import Observation

@MainActor
@Observable
final class FavoritesStore {
    private let repository: any FavoritesRepository
    private let authStore: AuthStore

    var favoriteIDs: Set<UUID> = []
    var savedListings: [Listing] = []
    var isLoading = false
    var errorMessage: String?
    var lastToggleError: String?

    init(repository: any FavoritesRepository, authStore: AuthStore) {
        self.repository = repository
        self.authStore = authStore
    }

    func isFavorite(_ listingId: UUID) -> Bool {
        favoriteIDs.contains(listingId)
    }

    func refresh() async {
        guard authStore.isSignedIn else {
            favoriteIDs = []
            savedListings = []
            errorMessage = nil
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            async let idsTask = repository.fetchFavoriteIDs()
            async let listingsTask = repository.fetchSavedListings()
            favoriteIDs = try await idsTask
            savedListings = try await listingsTask
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    @discardableResult
    func toggle(_ listing: Listing) async -> Bool {
        guard let userId = authStore.userId else {
            authStore.presentAuthSheet()
            return false
        }

        let listingId = listing.id
        let wasFavorite = favoriteIDs.contains(listingId)
        applyOptimistic(listing: listing, isFavorite: !wasFavorite)
        lastToggleError = nil

        do {
            if wasFavorite {
                try await repository.removeFavorite(listingId: listingId, userId: userId)
            } else {
                try await repository.addFavorite(listingId: listingId, userId: userId)
            }
            return true
        } catch {
            applyOptimistic(listing: listing, isFavorite: wasFavorite)
            lastToggleError = error.localizedDescription
            return false
        }
    }

    func unfavorite(_ listing: Listing) async {
        guard favoriteIDs.contains(listing.id) else { return }
        _ = await toggle(listing)
    }

    private func applyOptimistic(listing: Listing, isFavorite: Bool) {
        if isFavorite {
            favoriteIDs.insert(listing.id)
            if !savedListings.contains(where: { $0.id == listing.id }) {
                savedListings.insert(listing, at: 0)
            }
        } else {
            favoriteIDs.remove(listing.id)
            savedListings.removeAll { $0.id == listing.id }
        }
    }
}
