import SwiftUI

struct MessagesView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Messages",
                systemImage: "bubble.left.and.bubble.right",
                description: Text("Conversations with sellers will appear here after messaging is added.")
            )
            .ironScreenBackground()
            .navigationTitle("Messages")
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
}
