import SwiftUI

struct AccountView: View {
    @Environment(AppContainer.self) private var container
    @State private var isEditingProfile = false
    @State private var isCreateListingPresented = false

    var body: some View {
        NavigationStack {
            Group {
                if container.authStore.isRestoring {
                    ProgressView("Checking your session…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if container.authStore.isSignedIn {
                    signedInContent
                } else {
                    AuthFormView(initialMode: .signIn)
                }
            }
            .ironScreenBackground()
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .sheet(isPresented: $isEditingProfile) {
                EditProfileSheet()
            }
            .sheet(isPresented: $isCreateListingPresented) {
                CreateListingView()
            }
            .navigationDestination(for: String.self) { route in
                if route == "my-listings" {
                    MyListingsView()
                } else {
                    EmptyView()
                }
            }
        }
    }

    private var signedInContent: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(container.authStore.profile?.displayName ?? "IronMarket user")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    if let email = container.authStore.email {
                        Text(email)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryInk)
                    }
                }
                .padding(.vertical, 6)
            }

            Section("Profile") {
                LabeledContent("Display name", value: container.authStore.profile?.displayName ?? "—")
                LabeledContent("Email", value: container.authStore.email ?? "—")
                LabeledContent("City", value: container.authStore.profile?.city?.nilIfBlank ?? "—")
                LabeledContent("Region", value: container.authStore.profile?.region?.nilIfBlank ?? "—")
                LabeledContent("Phone", value: container.authStore.profile?.phone?.nilIfBlank ?? "—")
            }

            Section("Selling") {
                Button("Post a Listing") {
                    isCreateListingPresented = true
                }
                NavigationLink(value: "my-listings") {
                    Text("My Listings")
                }
            }

            Section("Data") {
                LabeledContent("Catalog", value: container.usesMockData ? "Sample listings" : "Live catalog")
            }

            Section {
                Button("Edit Profile") {
                    isEditingProfile = true
                }
                Button("Sign Out", role: .destructive) {
                    Task {
                        await container.authStore.signOut()
                        await container.refreshAuthenticatedData()
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .refreshable {
            await container.authStore.loadProfile()
        }
    }
}
