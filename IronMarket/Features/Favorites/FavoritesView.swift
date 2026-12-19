import SwiftUI

struct FavoritesView: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        NavigationStack {
            Group {
                if !container.authStore.isSignedIn {
                    signedOutState
                } else if container.favoritesStore.isLoading && container.favoritesStore.savedListings.isEmpty {
                    ProgressView("Loading saved listings…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = container.favoritesStore.errorMessage, container.favoritesStore.savedListings.isEmpty {
                    ContentUnavailableView(
                        "Could not load saved listings",
                        systemImage: "exclamationmark.triangle",
                        description: Text(error)
                    )
                } else if container.favoritesStore.savedListings.isEmpty {
                    ContentUnavailableView(
                        "No saved listings",
                        systemImage: "heart",
                        description: Text("Tap the heart on a listing to save it here.")
                    )
                } else {
                    savedList
                }
            }
            .ironScreenBackground()
            .navigationTitle("Saved")
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationDestination(for: Listing.self) { listing in
                ListingDetailView(listing: listing)
            }
            .refreshable {
                await container.favoritesStore.refresh()
            }
            .task(id: container.authStore.userId) {
                await container.favoritesStore.refresh()
            }
        }
    }

    private var signedOutState: some View {
        VStack(spacing: 16) {
            ContentUnavailableView(
                "Sign in to save listings",
                systemImage: "heart",
                description: Text("Saved vehicles, machinery, and equipment stay with your account.")
            )
            Button("Sign In") {
                container.authStore.presentAuthSheet()
            }
            .font(.headline)
            .foregroundStyle(Theme.onAccent)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Theme.accent)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var savedList: some View {
        List {
            ForEach(container.favoritesStore.savedListings) { listing in
                NavigationLink(value: listing) {
                    SavedListingRow(listing: listing)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        Task { await container.favoritesStore.unfavorite(listing) }
                    } label: {
                        Label("Remove", systemImage: "heart.slash")
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .listStyle(.plain)
    }
}

private struct SavedListingRow: View {
    let listing: Listing

    var body: some View {
        HStack(spacing: 12) {
            ListingPhotoView(url: listing.imageURLs.first, categorySlug: listing.categorySlug)
                .frame(width: 84, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(listing.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                Text(PriceFormatter.usd(fromCents: listing.priceCents))
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text(listing.locationLabel)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryInk)
            }
        }
        .padding(.vertical, 4)
    }
}
