import SwiftUI

struct EditProfileSheet: View {
    @Environment(AppContainer.self) private var container
    @Environment(\.dismiss) private var dismiss

    @State private var displayName = ""
    @State private var phone = ""
    @State private var city = ""
    @State private var region = ""
    @State private var errorMessage: String?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    TextField("Display name", text: $displayName)
                    TextField("Phone", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("City", text: $city)
                    TextField("Region", text: $region)
                        .textInputAutocapitalization(.characters)
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(Theme.accent)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .ironScreenBackground()
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await save() }
                    }
                    .disabled(isSaving)
                }
            }
            .onAppear {
                let profile = container.authStore.profile
                displayName = profile?.displayName ?? ""
                phone = profile?.phone ?? ""
                city = profile?.city ?? ""
                region = profile?.region ?? ""
            }
        }
    }

    private func save() async {
        if let nameError = AuthValidation.displayNameError(displayName) {
            errorMessage = nameError
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            _ = try await container.authStore.saveProfile(
                ProfileUpdate(
                    displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines),
                    phone: phone,
                    city: city,
                    region: region
                )
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
