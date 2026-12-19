import SwiftUI

struct RootTabView: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        @Bindable var authStore = container.authStore
        TabView {
            BrowseView()
                .tabItem {
                    Label("Browse", systemImage: "square.grid.2x2")
                }

            FavoritesView()
                .tabItem {
                    Label("Saved", systemImage: "heart")
                }

            MessagesView()
                .tabItem {
                    Label("Messages", systemImage: "bubble.left.and.bubble.right")
                }

            AccountView()
                .tabItem {
                    Label("Account", systemImage: "person")
                }
        }
        .tint(Theme.accent)
        .toolbarBackground(Theme.surface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .sheet(isPresented: $authStore.isAuthSheetPresented) {
            SignInSheet()
        }
        .task {
            await container.bootstrap()
        }
        .onChange(of: container.authStore.userId) { _, _ in
            Task { await container.refreshAuthenticatedData() }
        }
    }
}
