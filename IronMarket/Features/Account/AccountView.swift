import SwiftUI

struct AccountView: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("IronMarket")
                            .font(.title2.weight(.semibold))
                        Text("Marketplace for vehicles, machinery, heavy equipment, and power sports.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }

                Section("Data") {
                    LabeledContent("Catalog", value: container.usesMockData ? "Sample listings" : "Live catalog")
                }

                Section("Coming next") {
                    Text("Sign in, saved listings, and seller messaging.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Account")
            .scrollContentBackground(.hidden)
            .ironScreenBackground()
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
}
