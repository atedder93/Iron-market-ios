import SwiftUI

struct FavoritesView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Favorites",
                systemImage: "heart",
                description: Text("Saved listings will appear here after sign-in is added.")
            )
            .ironScreenBackground()
            .navigationTitle("Favorites")
        }
    }
}
