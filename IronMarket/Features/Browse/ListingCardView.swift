import SwiftUI

struct ListingCardView: View {
    let listing: Listing
    var showsDistance: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ListingPhotoView(url: listing.imageURLs.first, categorySlug: listing.categorySlug)
                .frame(height: 118)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(PriceFormatter.usd(fromCents: listing.priceCents))
                .font(.headline)
                .foregroundStyle(Theme.ink)

            Text(listing.title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            Text(listing.yearUsageLabel)
                .font(.caption)
                .foregroundStyle(Theme.secondaryInk)

            HStack(spacing: 4) {
                Text(listing.locationLabel)
                if showsDistance, let miles = listing.distanceMiles {
                    Text("·")
                    Text(DistanceFormatter.miles(miles))
                }
            }
            .font(.caption)
            .foregroundStyle(Theme.secondaryInk)
            .lineLimit(1)
        }
        .padding(10)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }
}

struct ListingPhotoView: View {
    let url: URL?
    let categorySlug: String

    var body: some View {
        ZStack {
            placeholder(showsProgress: url != nil)
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        placeholder(showsProgress: false)
                    case .empty:
                        placeholder(showsProgress: true)
                    @unknown default:
                        placeholder(showsProgress: false)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private func placeholder(showsProgress: Bool) -> some View {
        LinearGradient(
            colors: [Theme.gunmetal, Theme.gunmetalRaised],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay {
            if showsProgress {
                ProgressView()
                    .tint(Theme.onGunmetal)
            } else {
                Image(systemName: symbolName)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Theme.onGunmetal.opacity(0.9))
            }
        }
        .accessibilityHidden(true)
    }

    private var symbolName: String {
        switch categorySlug {
        case "vehicles": "car.fill"
        case "machinery": "gearshape.2.fill"
        case "heavy-equipment": "truck.box.fill"
        case "power-sports": "bolt.car.fill"
        default: "shippingbox.fill"
        }
    }
}
