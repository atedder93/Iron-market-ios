import SwiftUI

struct ListingDetailView: View {
    let listing: Listing
    @State private var isFavorite = false
    @State private var comingSoon: ComingSoonAction?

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
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom) {
            actionBar
        }
        .sheet(item: $comingSoon) { action in
            ComingSoonSheet(action: action)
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
        .background(Theme.steel)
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
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.chipFill)
                    .clipShape(Capsule())

                Text(listing.condition)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryInk)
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
                    .foregroundStyle(Theme.steel)
                    .frame(width: 44, height: 44)
                    .background(Theme.chipFill)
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
            Button {
                isFavorite.toggle()
                comingSoon = .favorite
            } label: {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.title3)
                    .frame(width: 48, height: 48)
                    .background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )
            }
            .accessibilityLabel("Favorite")

            Button {
                comingSoon = .message
            } label: {
                Text("Message Seller")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .foregroundStyle(.white)
                    .background(Theme.steel)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private func specCell(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.secondaryInk)
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Theme.surface)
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

enum ComingSoonAction: String, Identifiable {
    case favorite
    case message

    var id: String { rawValue }

    var title: String {
        switch self {
        case .favorite: "Favorites are coming soon"
        case .message: "Messaging is coming soon"
        }
    }

    var message: String {
        switch self {
        case .favorite:
            return "Sign in will be available in the next release so you can save listings to Favorites."
        case .message:
            return "Sign in will be available in the next release so you can message sellers about a listing."
        }
    }
}

struct ComingSoonSheet: View {
    let action: ComingSoonAction
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: action == .favorite ? "heart" : "bubble.left.and.bubble.right")
                    .font(.system(size: 36))
                    .foregroundStyle(Theme.steel)
                Text(action.title)
                    .font(.title3.weight(.semibold))
                Text(action.message)
                    .font(.body)
                    .foregroundStyle(Theme.secondaryInk)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .padding(24)
            .navigationTitle("Sign in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
