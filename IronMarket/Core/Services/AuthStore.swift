import Foundation
import Observation

@MainActor
@Observable
final class AuthStore: AuthTokenProviding {
    private let authService: any AuthService
    private let sessionStore: any SessionStore
    private let profileRepository: any ProfileRepository

    var session: AuthSession?
    var profile: UserProfile?
    var isRestoring = false
    var isBusy = false
    var errorMessage: String?
    var confirmationNotice: String?
    var isAuthSheetPresented = false
    var authSheetMode: AuthFormMode = .signIn

    init(
        authService: any AuthService,
        sessionStore: any SessionStore,
        profileRepository: any ProfileRepository
    ) {
        self.authService = authService
        self.sessionStore = sessionStore
        self.profileRepository = profileRepository
    }

    var isSignedIn: Bool { session != nil }
    var userId: UUID? { session?.userId }
    var email: String? { session?.user.email }

    nonisolated var currentUserId: UUID? {
        get async { await userId }
    }

    func restoreSession() async {
        isRestoring = true
        defer { isRestoring = false }
        do {
            guard let stored = try sessionStore.load() else {
                session = nil
                profile = nil
                return
            }
            session = stored
            if stored.isExpired() {
                try await refreshSession()
            } else {
                try? await refreshUserIfNeeded()
            }
            await loadProfile()
        } catch {
            try? sessionStore.clear()
            session = nil
            profile = nil
        }
    }

    func presentAuthSheet(mode: AuthFormMode = .signIn) {
        authSheetMode = mode
        errorMessage = nil
        confirmationNotice = nil
        isAuthSheetPresented = true
    }

    @discardableResult
    func requireSignIn() -> Bool {
        if isSignedIn { return true }
        presentAuthSheet()
        return false
    }

    func signIn(email: String, password: String) async -> Bool {
        errorMessage = nil
        confirmationNotice = nil
        if let emailError = AuthValidation.emailError(email) {
            errorMessage = emailError
            return false
        }
        if let passwordError = AuthValidation.passwordError(password) {
            errorMessage = passwordError
            return false
        }

        isBusy = true
        defer { isBusy = false }
        do {
            let session = try await authService.signIn(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )
            try persist(session)
            await loadProfile()
            isAuthSheetPresented = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func signUp(email: String, password: String, displayName: String) async -> Bool {
        errorMessage = nil
        confirmationNotice = nil
        if let nameError = AuthValidation.displayNameError(displayName) {
            errorMessage = nameError
            return false
        }
        if let emailError = AuthValidation.emailError(email) {
            errorMessage = emailError
            return false
        }
        if let passwordError = AuthValidation.passwordError(password) {
            errorMessage = passwordError
            return false
        }

        isBusy = true
        defer { isBusy = false }
        do {
            let outcome = try await authService.signUp(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password,
                displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            switch outcome {
            case .signedIn(let session):
                try persist(session)
                await loadProfile()
                if profile?.displayName != displayName.trimmingCharacters(in: .whitespacesAndNewlines) {
                    _ = try? await saveProfile(
                        ProfileUpdate(
                            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines),
                            phone: profile?.phone,
                            city: profile?.city,
                            region: profile?.region
                        )
                    )
                }
                isAuthSheetPresented = false
                return true
            case .confirmationRequired(let email):
                confirmationNotice = "Check \(email) for a confirmation link, then sign in."
                return false
            }
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func signOut() async {
        isBusy = true
        defer { isBusy = false }
        if let token = session?.accessToken {
            try? await authService.signOut(accessToken: token)
        }
        try? sessionStore.clear()
        session = nil
        profile = nil
        errorMessage = nil
        confirmationNotice = nil
    }

    func saveProfile(_ update: ProfileUpdate) async throws -> UserProfile {
        guard let userId = session?.userId else {
            throw APIError.unauthenticated
        }
        let saved = try await profileRepository.updateProfile(id: userId, update: update)
        profile = saved
        return saved
    }

    func loadProfile() async {
        guard let userId = session?.userId else {
            profile = nil
            return
        }
        do {
            profile = try await profileRepository.fetchProfile(id: userId)
        } catch {
            if profile == nil {
                profile = UserProfile(
                    id: userId,
                    displayName: email?.split(separator: "@").first.map(String.init) ?? "User",
                    avatarURL: nil,
                    phone: nil,
                    city: nil,
                    region: nil,
                    createdAt: nil
                )
            }
        }
    }

    func validAccessToken() async throws -> String {
        guard var current = session else {
            throw APIError.unauthenticated
        }
        if current.isExpired() {
            try await refreshSession()
            guard let refreshed = session else {
                throw APIError.unauthenticated
            }
            current = refreshed
        }
        return current.accessToken
    }

    private func persist(_ session: AuthSession) throws {
        try sessionStore.save(session)
        self.session = session
    }

    private func refreshSession() async throws {
        guard let refreshToken = session?.refreshToken else {
            throw APIError.unauthenticated
        }
        do {
            let refreshed = try await authService.refresh(refreshToken: refreshToken)
            try persist(refreshed)
        } catch {
            try? sessionStore.clear()
            session = nil
            profile = nil
            throw error
        }
    }

    private func refreshUserIfNeeded() async throws {
        guard let token = session?.accessToken else { return }
        let user = try await authService.fetchUser(accessToken: token)
        session?.user = user
        if let session {
            try sessionStore.save(session)
        }
    }
}
