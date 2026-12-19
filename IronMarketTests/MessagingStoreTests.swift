import XCTest
@testable import IronMarket

final class MessagingDecodingTests: XCTestCase {
    func testDecodesConversationAndMessageJSON() throws {
        let conversationJSON = """
        [
          {
            "id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa",
            "listing_id": "73426cc4-f31f-476c-bd4b-4d0550553d0d",
            "buyer_id": "11111111-1111-1111-1111-111111111111",
            "seller_id": "22222222-2222-2222-2222-222222222222",
            "created_at": "2026-12-19T20:00:00.123456+00:00"
          }
        ]
        """.data(using: .utf8)!
        let conversations = try SupabaseJSON.decoder.decode([Conversation].self, from: conversationJSON)
        XCTAssertEqual(conversations.count, 1)
        XCTAssertEqual(conversations[0].listingId.uuidString.lowercased(), "73426cc4-f31f-476c-bd4b-4d0550553d0d")
        XCTAssertNotNil(conversations[0].createdAt)

        let messageJSON = """
        [
          {
            "id": "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb",
            "conversation_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa",
            "sender_id": "11111111-1111-1111-1111-111111111111",
            "body": "Is this still available?",
            "created_at": "2026-12-19T20:01:00+00:00"
          }
        ]
        """.data(using: .utf8)!
        let messages = try SupabaseJSON.decoder.decode([ChatMessage].self, from: messageJSON)
        XCTAssertEqual(messages[0].body, "Is this still available?")
        XCTAssertEqual(messages[0].conversationId, conversations[0].id)
    }

    func testDecodesProfileJSON() throws {
        let json = """
        [
          {
            "id": "11111111-1111-1111-1111-111111111111",
            "display_name": "Alex Buyer",
            "avatar_url": null,
            "phone": "555-0100",
            "city": "Charlotte",
            "region": "NC",
            "created_at": "2026-12-19T20:00:00+00:00"
          }
        ]
        """.data(using: .utf8)!
        let profiles = try SupabaseJSON.decoder.decode([UserProfile].self, from: json)
        XCTAssertEqual(profiles[0].displayName, "Alex Buyer")
        XCTAssertEqual(profiles[0].locationLabel, "Charlotte, NC")
    }
}

@MainActor
final class MessagingStoreTests: XCTestCase {
    func testStartConversationReusesExistingThread() async {
        let buyerId = UUID()
        let sellerId = UUID()
        var listing = MockListingRepository.seededListings[0]
        listing = listingWithSeller(listing, sellerId: sellerId)
        let existing = Conversation(
            id: UUID(),
            listingId: listing.id,
            buyerId: buyerId,
            sellerId: sellerId,
            createdAt: .now
        )
        let authStore = await signedInStore(userId: buyerId)
        let repository = MockMessagingRepository(conversations: [existing], listings: [listing])
        let store = MessagingStore(repository: repository, authStore: authStore)

        let result = await store.startConversation(for: listing)
        XCTAssertEqual(result, .opened(existing))
        XCTAssertEqual(repository.conversations.count, 1)
    }

    func testStartConversationCreatesThreadWhenMissing() async {
        let buyerId = UUID()
        let sellerId = UUID()
        let listing = listingWithSeller(MockListingRepository.seededListings[0], sellerId: sellerId)
        let authStore = await signedInStore(userId: buyerId)
        let repository = MockMessagingRepository(listings: [listing])
        let store = MessagingStore(repository: repository, authStore: authStore)

        let result = await store.startConversation(for: listing)
        guard case .opened(let conversation) = result else {
            return XCTFail("Expected a new conversation")
        }
        XCTAssertEqual(conversation.buyerId, buyerId)
        XCTAssertEqual(conversation.sellerId, sellerId)
        XCTAssertEqual(repository.conversations.count, 1)
    }

    func testCannotMessageOwnListing() async {
        let sellerId = UUID()
        let listing = listingWithSeller(MockListingRepository.seededListings[0], sellerId: sellerId)
        let authStore = await signedInStore(userId: sellerId)
        let store = MessagingStore(
            repository: MockMessagingRepository(listings: [listing]),
            authStore: authStore
        )

        let result = await store.startConversation(for: listing)
        XCTAssertEqual(result, .ownListing)
    }

    func testSendMessageAppendsToThread() async {
        let buyerId = UUID()
        let conversation = Conversation(
            id: UUID(),
            listingId: MockListingRepository.seededListings[0].id,
            buyerId: buyerId,
            sellerId: UUID(),
            createdAt: .now
        )
        let authStore = await signedInStore(userId: buyerId)
        let repository = MockMessagingRepository(conversations: [conversation])
        let store = MessagingStore(repository: repository, authStore: authStore)

        let sent = await store.send(conversationId: conversation.id, body: "  Still available?  ")
        XCTAssertTrue(sent)
        XCTAssertEqual(store.threadMessages[conversation.id]?.map(\.body), ["Still available?"])
    }

    func testInboxIncludesLatestPreviewAndParticipantName() async {
        let buyerId = UUID()
        let sellerId = UUID()
        let listing = listingWithSeller(MockListingRepository.seededListings[0], sellerId: sellerId)
        let conversation = Conversation(
            id: UUID(),
            listingId: listing.id,
            buyerId: buyerId,
            sellerId: sellerId,
            createdAt: Date().addingTimeInterval(-120)
        )
        let message = ChatMessage(
            id: UUID(),
            conversationId: conversation.id,
            senderId: sellerId,
            body: "Yes, it is available.",
            createdAt: .now
        )
        let authStore = await signedInStore(userId: buyerId)
        let repository = MockMessagingRepository(
            conversations: [conversation],
            messages: [message],
            listings: [listing],
            profiles: [
                UserProfile(
                    id: sellerId,
                    displayName: "Fleet Seller",
                    avatarURL: nil,
                    phone: nil,
                    city: nil,
                    region: nil,
                    createdAt: nil
                )
            ]
        )
        let store = MessagingStore(repository: repository, authStore: authStore)

        await store.refreshInbox()
        XCTAssertEqual(store.inbox.count, 1)
        XCTAssertEqual(store.inbox[0].otherParticipantName, "Fleet Seller")
        XCTAssertEqual(store.inbox[0].previewText, "Yes, it is available.")
        XCTAssertEqual(store.inbox[0].listing?.id, listing.id)
    }

    private func signedInStore(userId: UUID) async -> AuthStore {
        let session = AuthSession(
            accessToken: "access",
            refreshToken: "refresh",
            expiresAt: Date().addingTimeInterval(3_600),
            user: AuthUser(id: userId, email: "buyer@example.com")
        )
        var auth = MockAuthService()
        auth.signInResult = .success(session)
        let authStore = AuthStore(
            authService: auth,
            sessionStore: InMemorySessionStore(),
            profileRepository: MockProfileRepository()
        )
        _ = await authStore.signIn(email: "buyer@example.com", password: "secret1")
        return authStore
    }

    private func listingWithSeller(_ listing: Listing, sellerId: UUID) -> Listing {
        Listing(
            id: listing.id,
            sellerId: sellerId,
            sellerDisplayName: listing.sellerDisplayName,
            categoryId: listing.categoryId,
            categorySlug: listing.categorySlug,
            title: listing.title,
            description: listing.description,
            priceCents: listing.priceCents,
            currency: listing.currency,
            condition: listing.condition,
            year: listing.year,
            make: listing.make,
            model: listing.model,
            hoursOrMiles: listing.hoursOrMiles,
            hoursOrMilesUnit: listing.hoursOrMilesUnit,
            city: listing.city,
            region: listing.region,
            country: listing.country,
            latitude: listing.latitude,
            longitude: listing.longitude,
            status: listing.status,
            createdAt: listing.createdAt,
            updatedAt: listing.updatedAt,
            distanceMiles: listing.distanceMiles,
            imageURLs: listing.imageURLs
        )
    }
}
