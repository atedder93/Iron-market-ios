import SwiftUI

struct FavoriteButton: View {
    let listing: Listing
    var compact: Bool = false
    @Environment(AppContainer.self) private var container

    var body: some View {
        let isFavorite = container.favoritesStore.isFavorite(listing.id)
        Button {
            Task { await toggle() }
        } label: {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(compact ? .subheadline.weight(.semibold) : .title3)
                .foregroundStyle(isFavorite ? Theme.accent : (compact ? Theme.onGunmetal : Theme.ink))
                .frame(width: compact ? 32 : 48, height: compact ? 32 : 48)
                .background(compact ? Theme.gunmetal.opacity(0.72) : Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: compact ? 16 : 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: compact ? 16 : 12, style: .continuous)
                        .stroke(isFavorite ? Theme.accent : (compact ? Color.clear : Theme.line), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isFavorite ? "Remove from saved listings" : "Save listing")
    }

    private func toggle() async {
        guard container.authStore.requireSignIn() else { return }
        await container.favoritesStore.toggle(listing)
    }
}
