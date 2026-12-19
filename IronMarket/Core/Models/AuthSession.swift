import Foundation

struct AuthUser: Equatable, Hashable, Codable, Sendable {
    let id: UUID
    var email: String?
}

struct AuthSession: Equatable, Codable, Sendable {
    var accessToken: String
    var refreshToken: String
    var expiresAt: Date
    var user: AuthUser

    var userId: UUID { user.id }

    func isExpired(at date: Date = .now, leeway: TimeInterval = 60) -> Bool {
        expiresAt.timeIntervalSince(date) <= leeway
    }
}

enum SignUpOutcome: Equatable, Sendable {
    case signedIn(AuthSession)
    case confirmationRequired(email: String)
}

enum AuthFormMode: String, CaseIterable, Identifiable, Sendable {
    case signIn
    case createAccount

    var id: String { rawValue }

    var title: String {
        switch self {
        case .signIn: "Sign In"
        case .createAccount: "Create Account"
        }
    }
}

enum AuthValidation {
    static func emailError(_ email: String) -> String? {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "Enter your email address." }
        if !trimmed.contains("@") || !trimmed.contains(".") {
            return "Enter a valid email address."
        }
        return nil
    }

    static func passwordError(_ password: String) -> String? {
        if password.isEmpty { return "Enter your password." }
        if password.count < 6 { return "Password must be at least 6 characters." }
        return nil
    }

    static func displayNameError(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "Enter a display name." }
        if trimmed.count < 2 { return "Display name must be at least 2 characters." }
        return nil
    }
}
