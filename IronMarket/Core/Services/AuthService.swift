import Foundation

protocol AuthService: Sendable {
    func signUp(email: String, password: String, displayName: String) async throws -> SignUpOutcome
    func signIn(email: String, password: String) async throws -> AuthSession
    func refresh(refreshToken: String) async throws -> AuthSession
    func signOut(accessToken: String) async throws
    func fetchUser(accessToken: String) async throws -> AuthUser
}

struct SupabaseAuthService: AuthService {
    let client: SupabaseAPIClient

    func signUp(email: String, password: String, displayName: String) async throws -> SignUpOutcome {
        var request = client.publicRequest(
            url: client.authURL("auth/v1/signup"),
            method: "POST"
        )
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "email": email,
            "password": password,
            "data": ["display_name": displayName]
        ])
        let data = try await client.sendData(request)
        return try Self.decodeSignUp(data, fallbackEmail: email)
    }

    func signIn(email: String, password: String) async throws -> AuthSession {
        var request = client.publicRequest(
            url: client.authURL("auth/v1/token", queryItems: [
                URLQueryItem(name: "grant_type", value: "password")
            ]),
            method: "POST"
        )
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "email": email,
            "password": password
        ])
        let payload: TokenResponse = try await client.send(request)
        return try payload.session()
    }

    func refresh(refreshToken: String) async throws -> AuthSession {
        var request = client.publicRequest(
            url: client.authURL("auth/v1/token", queryItems: [
                URLQueryItem(name: "grant_type", value: "refresh_token")
            ]),
            method: "POST"
        )
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "refresh_token": refreshToken
        ])
        let payload: TokenResponse = try await client.send(request)
        return try payload.session()
    }

    func signOut(accessToken: String) async throws {
        let request = client.authenticatedRequest(
            url: client.authURL("auth/v1/logout"),
            method: "POST",
            accessToken: accessToken
        )
        _ = try await client.sendData(request)
    }

    func fetchUser(accessToken: String) async throws -> AuthUser {
        let request = client.authenticatedRequest(
            url: client.authURL("auth/v1/user"),
            method: "GET",
            accessToken: accessToken
        )
        let user: AuthUserDTO = try await client.send(request)
        return AuthUser(id: user.id, email: user.email)
    }

    static func decodeSignUp(_ data: Data, fallbackEmail: String) throws -> SignUpOutcome {
        if let token = try? SupabaseJSON.decoder.decode(TokenResponse.self, from: data),
           let session = try? token.session() {
            return .signedIn(session)
        }

        if let wrapped = try? SupabaseJSON.decoder.decode(SignUpEnvelope.self, from: data) {
            if let session = wrapped.session, let resolved = try? session.session() {
                return .signedIn(resolved)
            }
            let email = wrapped.user?.email ?? wrapped.email ?? fallbackEmail
            return .confirmationRequired(email: email)
        }

        if let user = try? SupabaseJSON.decoder.decode(AuthUserDTO.self, from: data) {
            return .confirmationRequired(email: user.email ?? fallbackEmail)
        }

        throw APIError.decoding
    }
}

struct MockAuthService: AuthService {
    var signInResult: Result<AuthSession, Error> = .failure(APIError.message("Mock sign-in is not configured."))
    var signUpResult: Result<SignUpOutcome, Error> = .failure(APIError.message("Mock sign-up is not configured."))
    var refreshResult: Result<AuthSession, Error> = .failure(APIError.message("Mock refresh is not configured."))
    var userResult: Result<AuthUser, Error>?

    func signUp(email: String, password: String, displayName: String) async throws -> SignUpOutcome {
        try signUpResult.get()
    }

    func signIn(email: String, password: String) async throws -> AuthSession {
        try signInResult.get()
    }

    func refresh(refreshToken: String) async throws -> AuthSession {
        try refreshResult.get()
    }

    func signOut(accessToken: String) async throws {}

    func fetchUser(accessToken: String) async throws -> AuthUser {
        if let userResult {
            return try userResult.get()
        }
        throw APIError.message("Mock user fetch is not configured.")
    }
}

private struct TokenResponse: Decodable {
    var accessToken: String?
    var refreshToken: String?
    var expiresIn: Int?
    var expiresAt: TimeInterval?
    var user: AuthUserDTO?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case expiresAt = "expires_at"
        case user
    }

    func session(now: Date = .now) throws -> AuthSession {
        guard
            let accessToken, !accessToken.isEmpty,
            let refreshToken, !refreshToken.isEmpty,
            let user
        else {
            throw APIError.decoding
        }
        let expiry: Date
        if let expiresAt {
            expiry = Date(timeIntervalSince1970: expiresAt)
        } else {
            expiry = now.addingTimeInterval(TimeInterval(expiresIn ?? 3600))
        }
        return AuthSession(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: expiry,
            user: AuthUser(id: user.id, email: user.email)
        )
    }
}

private struct SignUpEnvelope: Decodable {
    var user: AuthUserDTO?
    var session: TokenResponse?
    var email: String?
    var id: UUID?
}

struct AuthUserDTO: Decodable, Sendable {
    let id: UUID
    let email: String?
}
