import XCTest
@testable import IronMarket

final class AuthSessionTests: XCTestCase {
    func testSessionIsExpiredWhenWithinLeeway() {
        let session = AuthSession(
            accessToken: "access",
            refreshToken: "refresh",
            expiresAt: Date().addingTimeInterval(30),
            user: AuthUser(id: UUID(), email: "buyer@example.com")
        )
        XCTAssertTrue(session.isExpired(leeway: 60))
    }

    func testSessionIsValidWhenFarFromExpiry() {
        let session = AuthSession(
            accessToken: "access",
            refreshToken: "refresh",
            expiresAt: Date().addingTimeInterval(3_600),
            user: AuthUser(id: UUID(), email: "buyer@example.com")
        )
        XCTAssertFalse(session.isExpired(leeway: 60))
    }

    func testDecodesPasswordGrantSession() throws {
        let json = """
        {
          "access_token": "access-token",
          "token_type": "bearer",
          "expires_in": 3600,
          "expires_at": 1893456000,
          "refresh_token": "refresh-token",
          "user": {
            "id": "11111111-1111-1111-1111-111111111111",
            "email": "buyer@example.com"
          }
        }
        """.data(using: .utf8)!

        let outcome = try SupabaseAuthService.decodeSignUp(json, fallbackEmail: "buyer@example.com")
        guard case .signedIn(let session) = outcome else {
            return XCTFail("Expected an immediate session")
        }
        XCTAssertEqual(session.accessToken, "access-token")
        XCTAssertEqual(session.refreshToken, "refresh-token")
        XCTAssertEqual(session.user.email, "buyer@example.com")
        XCTAssertEqual(session.user.id.uuidString.lowercased(), "11111111-1111-1111-1111-111111111111")
        XCTAssertEqual(session.expiresAt.timeIntervalSince1970, 1_893_456_000)
    }

    func testDecodesConfirmationRequiredSignupUser() throws {
        let json = """
        {
          "id": "22222222-2222-2222-2222-222222222222",
          "email": "new@example.com",
          "confirmation_sent_at": "2026-12-19T20:00:00Z"
        }
        """.data(using: .utf8)!

        let outcome = try SupabaseAuthService.decodeSignUp(json, fallbackEmail: "new@example.com")
        XCTAssertEqual(outcome, .confirmationRequired(email: "new@example.com"))
    }

    func testDecodesWrappedSignupWithoutSession() throws {
        let json = """
        {
          "user": {
            "id": "33333333-3333-3333-3333-333333333333",
            "email": "pending@example.com"
          },
          "session": null
        }
        """.data(using: .utf8)!

        let outcome = try SupabaseAuthService.decodeSignUp(json, fallbackEmail: "pending@example.com")
        XCTAssertEqual(outcome, .confirmationRequired(email: "pending@example.com"))
    }

    func testAuthValidationRejectsInvalidInput() {
        XCTAssertNotNil(AuthValidation.emailError("not-an-email"))
        XCTAssertNil(AuthValidation.emailError("buyer@example.com"))
        XCTAssertNotNil(AuthValidation.passwordError("123"))
        XCTAssertNil(AuthValidation.passwordError("secret1"))
        XCTAssertNotNil(AuthValidation.displayNameError(" "))
        XCTAssertNil(AuthValidation.displayNameError("Alex"))
    }
}

@MainActor
final class AuthStoreTests: XCTestCase {
    func testSignInPersistsSessionAndLoadsProfile() async throws {
        let userId = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        let session = AuthSession(
            accessToken: "access",
            refreshToken: "refresh",
            expiresAt: Date().addingTimeInterval(3_600),
            user: AuthUser(id: userId, email: "buyer@example.com")
        )
        var auth = MockAuthService()
        auth.signInResult = .success(session)
        let store = InMemorySessionStore()
        let profiles = MockProfileRepository(profiles: [
            UserProfile(
                id: userId,
                displayName: "Alex Buyer",
                avatarURL: nil,
                phone: "555-0100",
                city: "Charlotte",
                region: "NC",
                createdAt: nil
            )
        ])
        let authStore = AuthStore(authService: auth, sessionStore: store, profileRepository: profiles)

        let signedIn = await authStore.signIn(email: "buyer@example.com", password: "secret1")
        XCTAssertTrue(signedIn)
        XCTAssertEqual(authStore.userId, userId)
        XCTAssertEqual(authStore.profile?.displayName, "Alex Buyer")
        XCTAssertEqual(try store.load()?.accessToken, "access")
    }

    func testSignUpWithoutSessionShowsConfirmationNotice() async {
        var auth = MockAuthService()
        auth.signUpResult = .success(.confirmationRequired(email: "new@example.com"))
        let authStore = AuthStore(
            authService: auth,
            sessionStore: InMemorySessionStore(),
            profileRepository: MockProfileRepository()
        )

        let signedIn = await authStore.signUp(
            email: "new@example.com",
            password: "secret1",
            displayName: "New Buyer"
        )
        XCTAssertFalse(signedIn)
        XCTAssertFalse(authStore.isSignedIn)
        XCTAssertEqual(
            authStore.confirmationNotice,
            "Check new@example.com for a confirmation link, then sign in."
        )
    }

    func testRestoreRefreshesExpiredSession() async throws {
        let userId = UUID()
        let expired = AuthSession(
            accessToken: "old",
            refreshToken: "refresh",
            expiresAt: Date().addingTimeInterval(-10),
            user: AuthUser(id: userId, email: "buyer@example.com")
        )
        let refreshed = AuthSession(
            accessToken: "new",
            refreshToken: "refresh-2",
            expiresAt: Date().addingTimeInterval(3_600),
            user: AuthUser(id: userId, email: "buyer@example.com")
        )
        var auth = MockAuthService()
        auth.refreshResult = .success(refreshed)
        let store = InMemorySessionStore(session: expired)
        let authStore = AuthStore(
            authService: auth,
            sessionStore: store,
            profileRepository: MockProfileRepository()
        )

        await authStore.restoreSession()
        XCTAssertEqual(authStore.session?.accessToken, "new")
        XCTAssertEqual(try store.load()?.refreshToken, "refresh-2")
        let token = try await authStore.validAccessToken()
        XCTAssertEqual(token, "new")
    }

    func testSignOutClearsSessionStore() async throws {
        let session = AuthSession(
            accessToken: "access",
            refreshToken: "refresh",
            expiresAt: Date().addingTimeInterval(3_600),
            user: AuthUser(id: UUID(), email: "buyer@example.com")
        )
        let store = InMemorySessionStore(session: session)
        let authStore = AuthStore(
            authService: MockAuthService(),
            sessionStore: store,
            profileRepository: MockProfileRepository()
        )
        authStore.session = session

        await authStore.signOut()
        XCTAssertNil(authStore.session)
        XCTAssertNil(try store.load())
    }

    func testKeychainSessionStoreRoundTrip() throws {
        let store = KeychainSessionStore(
            service: "com.ironmarket.IronMarket.tests.\(UUID().uuidString)",
            account: "supabase"
        )
        let session = AuthSession(
            accessToken: "access",
            refreshToken: "refresh",
            expiresAt: Date(timeIntervalSince1970: 1_893_456_000),
            user: AuthUser(id: UUID(), email: "buyer@example.com")
        )
        try store.save(session)
        XCTAssertEqual(try store.load(), session)
        try store.clear()
        XCTAssertNil(try store.load())
    }
}
