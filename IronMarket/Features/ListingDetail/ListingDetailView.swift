import SwiftUI

struct ListingDetailView: View {
    let listing: Listing
    @Environment(AppContainer.self) private var container
    @State private var openedConversation: Conversation?
    @State private var threadListing: Listing?
    @State private var actionError: String?
    @State private var isOpeningConversation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                gallery
                header
                specs
                description
                seller
            }
            .padding(.bottom, 24)
        }
        .ironScreenBackground()
        .navigationTitle("Listing")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.surface, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom) {
            actionBar
        }
        .navigationDestination(item: $openedConversation) { conversation in
            ConversationThreadView(
                conversation: conversation,
                listing: threadListing ?? listing
            )
        }
        .alert("Could not continue", isPresented: Binding(
            get: { actionError != nil },
            set: { if !$0 { actionError = nil } }
        )) {
            Button("OK", role: .cancel) { actionError = nil }
        } message: {
            Text(actionError ?? "")
        }
    }

    private var gallery: some View {
        TabView {
            if listing.imageURLs.isEmpty {
                ListingPhotoView(url: nil, categorySlug: listing.categorySlug)
            } else {
                ForEach(Array(listing.imageURLs.enumerated()), id: \.offset) { _, url in
                    ListingPhotoView(url: url, categorySlug: listing.categorySlug)
                }
            }
        }
        .tabViewStyle(.page(indexDisplayMode: listing.imageURLs.count > 1 ? .automatic : .never))
        .frame(height: 280)
        .background(Theme.gunmetal)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(PriceFormatter.usd(fromCents: listing.priceCents))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.ink)

            Text(listing.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.ink)

            HStack(spacing: 8) {
                Text(categoryName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.onGunmetal)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.gunmetal)
                    .clipShape(Capsule())

                Text(listing.condition)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.chipFill)
                    .clipShape(Capsule())

                if listing.isSold {
                    Text("Sold")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.onGunmetal)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.gunmetal)
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "mappin")
                Text(listing.locationLabel)
                if let miles = listing.distanceMiles {
                    Text("·")
                    Text(miles < 0.1 ? "Nearby" : "\(DistanceFormatter.miles(miles)) away")
                }
            }
            .font(.subheadline)
            .foregroundStyle(Theme.secondaryInk)
        }
        .padding(.horizontal, 16)
    }

    private var specs: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Specs")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                specCell("Year", listing.year.map(String.init) ?? "—")
                specCell("Make", listing.make ?? "—")
                specCell("Model", listing.model ?? "—")
                specCell("Condition", listing.condition)
                specCell(usageTitle, listing.usageLabel ?? "—")
                specCell("Category", categoryName)
            }
        }
        .padding(.horizontal, 16)
    }

    private var description: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Description")
                .font(.headline)
            Text(listing.description)
                .font(.body)
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 16)
    }

    private var seller: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Seller")
                .font(.headline)
            HStack(spacing: 12) {
                Image(systemName: "building.2.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.onGunmetal)
                    .frame(width: 44, height: 44)
                    .background(Theme.gunmetal)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(listing.sellerDisplayName)
                        .font(.subheadline.weight(.semibold))
                    Text(listing.locationLabel)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryInk)
                }
                Spacer()
            }
            .padding(12)
            .background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )
        }
        .padding(.horizontal, 16)
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            FavoriteButton(listing: listing)

            Button {
                Task { await messageSeller() }
            } label: {
                HStack {
                    if isOpeningConversation {
                        ProgressView()
                            .tint(Theme.onAccent)
                    }
                    Text(messageButtonTitle)
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(Theme.onAccent)
                .background(messageButtonEnabled ? Theme.accent : Theme.gunmetal)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .disabled(!messageButtonEnabled || isOpeningConversation)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var isOwnListing: Bool {
        guard let userId = container.authStore.userId, let sellerId = listing.sellerId else {
            return false
        }
        return userId == sellerId
    }

    private var messageButtonTitle: String {
        if isOwnListing { return "Your Listing" }
        if listing.sellerId == nil { return "Seller Unavailable" }
        return "Message Seller"
    }

    private var messageButtonEnabled: Bool {
        !isOwnListing && listing.sellerId != nil
    }

    private func messageSeller() async {
        guard container.authStore.requireSignIn() else { return }
        isOpeningConversation = true
        defer { isOpeningConversation = false }
        switch await container.messagingStore.startConversation(for: listing) {
        case .needsSignIn:
            break
        case .ownListing:
            actionError = "You cannot message yourself about your own listing."
        case .sellerUnavailable:
            actionError = "This listing is not linked to a seller account yet."
        case .opened(let conversation):
            threadListing = listing
            openedConversation = conversation
        case .failed(let message):
            actionError = message
        }
    }

    private func specCell(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.onGunmetal.opacity(0.72))
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.onGunmetal)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Theme.gunmetalRaised)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var categoryName: String {
        Category.seeded.first { $0.slug == listing.categorySlug }?.name
            ?? listing.categorySlug.replacingOccurrences(of: "-", with: " ").capitalized
    }

    private var usageTitle: String {
        (listing.hoursOrMilesUnit ?? "").lowercased() == "hours" ? "Hours" : "Miles"
    }
}
