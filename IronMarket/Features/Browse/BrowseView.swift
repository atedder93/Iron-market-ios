import SwiftUI

struct BrowseView: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        BrowseScreen(
            repository: container.listingRepository,
            locationManager: container.locationManager
        )
    }
}

private struct BrowseScreen: View {
    @Environment(AppContainer.self) private var container
    @State private var viewModel: BrowseViewModel
    @State private var isCreateListingPresented = false
    @State private var pendingSellAfterAuth = false

    init(repository: any ListingRepository, locationManager: LocationManager) {
        _viewModel = State(
            initialValue: BrowseViewModel(repository: repository, locationManager: locationManager)
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            VStack(spacing: 0) {
                filterBar
                listingGrid
            }
            .ironScreenBackground()
            .navigationTitle("IronMarket")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        startSelling()
                    } label: {
                        Text("+ Sell")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.onAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Theme.accent)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Sell")
                }
            }
            .searchable(text: $viewModel.searchQuery, prompt: "Search make, model, or city")
            .onSubmit(of: .search) {
                Task { await viewModel.applySearch() }
            }
            .onChange(of: viewModel.searchQuery) { _, newValue in
                if newValue.isEmpty {
                    Task { await viewModel.applySearch() }
                }
            }
            .sheet(isPresented: $viewModel.isLocationSheetPresented) {
                LocationFilterSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $isCreateListingPresented) {
                CreateListingView()
            }
            .onChange(of: container.authStore.isSignedIn) { _, signedIn in
                if signedIn && pendingSellAfterAuth {
                    pendingSellAfterAuth = false
                    isCreateListingPresented = true
                }
            }
            .navigationDestination(for: Listing.self) { listing in
                ListingDetailView(listing: listing)
            }
            .refreshable {
                await viewModel.load()
            }
            .task(id: container.catalogRevision) {
                await viewModel.load()
            }
        }
    }

    private func startSelling() {
        if container.authStore.requireSignIn() {
            isCreateListingPresented = true
        } else {
            pendingSellAfterAuth = true
        }
    }

    private var filterBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip(title: "All", slug: nil)
                    ForEach(viewModel.categories) { category in
                        categoryChip(title: category.name, slug: category.slug)
                    }
                }
                .padding(.horizontal, 16)
            }

            Button {
                viewModel.isLocationSheetPresented = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "mappin.and.ellipse")
                    Text(viewModel.filter.locationSummary)
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.semibold))
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(viewModel.filter.isLocationActive ? Theme.accent : Theme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(viewModel.filter.isLocationActive ? Theme.accent.opacity(0.12) : Theme.surface)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(
                        viewModel.filter.isLocationActive ? Theme.accent : Theme.line,
                        lineWidth: 1
                    )
                )
            }
            .padding(.horizontal, 16)
            .accessibilityLabel("Location filter, \(viewModel.filter.locationSummary)")
        }
        .padding(.vertical, 10)
        .background(Theme.background)
    }

    private func categoryChip(title: String, slug: String?) -> some View {
        let selected = viewModel.filter.selectedCategorySlug == slug
        return Button {
            Task { await viewModel.selectCategory(slug) }
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .foregroundStyle(selected ? Theme.onAccent : Theme.ink)
                .background(selected ? Theme.accent : Theme.chipFill)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var listingGrid: some View {
        if viewModel.isLoading && viewModel.listings.isEmpty {
            ProgressView("Loading listings…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage = viewModel.errorMessage, viewModel.listings.isEmpty {
            ContentUnavailableView(
                "Could not load listings",
                systemImage: "exclamationmark.triangle",
                description: Text(errorMessage)
            )
        } else if viewModel.listings.isEmpty {
            ContentUnavailableView(
                "No listings match",
                systemImage: "magnifyingglass",
                description: Text("Try another category, a wider radius, or a different search.")
            )
        } else {
            ScrollView {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: Theme.gridSpacing),
                        GridItem(.flexible(), spacing: Theme.gridSpacing)
                    ],
                    spacing: Theme.gridSpacing
                ) {
                    ForEach(viewModel.listings) { listing in
                        ZStack(alignment: .topTrailing) {
                            NavigationLink(value: listing) {
                                ListingCardView(
                                    listing: listing,
                                    showsDistance: viewModel.filter.isLocationActive
                                )
                            }
                            .buttonStyle(.plain)

                            FavoriteButton(listing: listing, compact: true)
                                .padding(16)
                        }
                    }
                }
                .padding(16)
            }
        }
    }
}
