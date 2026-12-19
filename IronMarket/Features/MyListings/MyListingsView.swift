import SwiftUI

struct MyListingsView: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        Group {
            if !container.authStore.isSignedIn {
                ContentUnavailableView(
                    "Sign in to manage listings",
                    systemImage: "tag",
                    description: Text("Your vehicles, machinery, and equipment listings stay with your account.")
                )
            } else if container.myListingsStore.isLoading && container.myListingsStore.listings.isEmpty {
                ProgressView("Loading your listings…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = container.myListingsStore.errorMessage, container.myListingsStore.listings.isEmpty {
                ContentUnavailableView(
                    "Could not load your listings",
                    systemImage: "exclamationmark.triangle",
                    description: Text(error)
                )
            } else if container.myListingsStore.listings.isEmpty {
                ContentUnavailableView(
                    "No listings yet",
                    systemImage: "plus.rectangle.on.folder",
                    description: Text("Post a listing to sell a vehicle, machine, or piece of equipment.")
                )
            } else {
                listingsList
            }
        }
        .ironScreenBackground()
        .navigationTitle("My Listings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.surface, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .navigationDestination(for: Listing.self) { listing in
            ListingDetailView(listing: listing)
        }
        .refreshable {
            await container.myListingsStore.refresh()
        }
        .task(id: container.authStore.userId) {
            await container.myListingsStore.refresh()
        }
        .confirmationDialog(
            "Delete this listing?",
            isPresented: Binding(
                get: { container.myListingsStore.listingPendingDeletion != nil },
                set: { if !$0 { container.myListingsStore.cancelDelete() } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete Listing", role: .destructive) {
                guard let listing = container.myListingsStore.listingPendingDeletion else { return }
                Task {
                    let deleted = await container.myListingsStore.delete(listing)
                    if deleted {
                        container.noteCatalogChanged()
                    }
                }
            }
            Button("Cancel", role: .cancel) {
                container.myListingsStore.cancelDelete()
            }
        } message: {
            Text(container.myListingsStore.listingPendingDeletion?.title ?? "This listing will be removed from IronMarket.")
        }
        .alert("Could not update listing", isPresented: Binding(
            get: { container.myListingsStore.actionError != nil },
            set: { if !$0 { container.myListingsStore.actionError = nil } }
        )) {
            Button("OK", role: .cancel) { container.myListingsStore.actionError = nil }
        } message: {
            Text(container.myListingsStore.actionError ?? "")
        }
    }

    private var listingsList: some View {
        List {
            ForEach(container.myListingsStore.listings) { listing in
                NavigationLink(value: listing) {
                    MyListingRow(listing: listing)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        container.myListingsStore.confirmDelete(listing)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    Button {
                        Task { await toggleStatus(listing) }
                    } label: {
                        Label(
                            listing.isSold ? "Relist" : "Mark Sold",
                            systemImage: listing.isSold ? "arrow.uturn.backward" : "checkmark.circle"
                        )
                    }
                    .tint(listing.isSold ? Theme.gunmetal : Theme.accent)
                }
                .contextMenu {
                    Button(listing.isSold ? "Relist as Active" : "Mark as Sold") {
                        Task { await toggleStatus(listing) }
                    }
                    Button("Delete Listing", role: .destructive) {
                        container.myListingsStore.confirmDelete(listing)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .listStyle(.plain)
    }

    private func toggleStatus(_ listing: Listing) async {
        let updated = await container.myListingsStore.toggleSoldStatus(for: listing)
        if updated {
            container.noteCatalogChanged()
        }
    }
}

private struct MyListingRow: View {
    let listing: Listing
    @Environment(AppContainer.self) private var container

    var body: some View {
        HStack(spacing: 12) {
            ListingPhotoView(url: listing.imageURLs.first, categorySlug: listing.categorySlug)
                .frame(width: 84, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(listing.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2)
                    Spacer(minLength: 0)
                    statusBadge
                }
                Text(PriceFormatter.usd(fromCents: listing.priceCents))
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text(listing.locationLabel)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryInk)
            }
        }
        .padding(.vertical, 4)
        .opacity(container.myListingsStore.mutatingListingID == listing.id ? 0.55 : 1)
    }

    private var statusBadge: some View {
        Text(listing.listingStatus.badgeTitle)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(listing.isSold ? Theme.onGunmetal : Theme.onAccent)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(listing.isSold ? Theme.gunmetal : Theme.accent)
            .clipShape(Capsule())
    }
}
