import SwiftUI

@main
struct IronMarketApp: App {
    @State private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(container)
                .tint(Theme.accent)
        }
    }
}
