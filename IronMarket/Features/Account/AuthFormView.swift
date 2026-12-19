import SwiftUI
import UIKit

struct AuthFormView: View {
    @Environment(AppContainer.self) private var container
    var initialMode: AuthFormMode = .signIn
    var showsDismiss: Bool = false
    var onAuthenticated: (() -> Void)?

    @State private var mode: AuthFormMode = .signIn
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                modePicker
                fields
                notices
                submitButton
            }
            .padding(20)
        }
        .ironScreenBackground()
        .onAppear {
            mode = initialMode
        }
        .onChange(of: container.authStore.isSignedIn) { _, signedIn in
            if signedIn {
                onAuthenticated?()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("IronMarket")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.ink)
            Text("Sign in to save listings and message sellers about vehicles, machinery, and equipment.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryInk)
        }
        .padding(.top, 8)
    }

    private var modePicker: some View {
        Picker("Account", selection: $mode) {
            ForEach(AuthFormMode.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .pickerStyle(.segmented)
        .onChange(of: mode) { _, _ in
            container.authStore.errorMessage = nil
            container.authStore.confirmationNotice = nil
        }
    }

    private var fields: some View {
        VStack(spacing: 12) {
            if mode == .createAccount {
                themedField("Display name", text: $displayName, contentType: .name)
            }
            themedField("Email", text: $email, contentType: .emailAddress, keyboard: .emailAddress)
            SecureField("Password", text: $password)
                .textContentType(mode == .createAccount ? .newPassword : .password)
                .padding(14)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )
        }
    }

    private var notices: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let confirmation = container.authStore.confirmationNotice {
                Text(confirmation)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.accent.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            if let error = container.authStore.errorMessage {
                Text(error)
                    .font(.subheadline)
                    .foregroundStyle(Theme.accent)
            }
        }
    }

    private var submitButton: some View {
        Button {
            Task { await submit() }
        } label: {
            HStack {
                if container.authStore.isBusy {
                    ProgressView()
                        .tint(Theme.onAccent)
                }
                Text(mode == .signIn ? "Sign In" : "Create Account")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(Theme.onAccent)
            .background(Theme.accent)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .disabled(container.authStore.isBusy)
    }

    private func themedField(
        _ title: String,
        text: Binding<String>,
        contentType: UITextContentType,
        keyboard: UIKeyboardType = .default
    ) -> some View {
        TextField(title, text: text)
            .textContentType(contentType)
            .keyboardType(keyboard)
            .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
            .autocorrectionDisabled(keyboard == .emailAddress)
            .padding(14)
            .background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )
    }

    private func submit() async {
        let success: Bool
        if mode == .signIn {
            success = await container.authStore.signIn(email: email, password: password)
        } else {
            success = await container.authStore.signUp(
                email: email,
                password: password,
                displayName: displayName
            )
        }
        if success {
            await container.refreshAuthenticatedData()
            onAuthenticated?()
        }
    }
}
