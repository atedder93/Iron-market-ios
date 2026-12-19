import Foundation

protocol MessagingRepository: Sendable {
    func fetchConversations(for userId: UUID) async throws -> [Conversation]
    func findConversation(listingId: UUID, buyerId: UUID, sellerId: UUID) async throws -> Conversation?
    func createConversation(listingId: UUID, buyerId: UUID, sellerId: UUID) async throws -> Conversation
    func fetchMessages(conversationId: UUID) async throws -> [ChatMessage]
    func sendMessage(conversationId: UUID, senderId: UUID, body: String) async throws -> ChatMessage
    func fetchListing(id: UUID) async throws -> Listing?
    func fetchProfiles(ids: [UUID]) async throws -> [UserProfile]
}

struct SupabaseMessagingRepository: MessagingRepository {
    let client: SupabaseAPIClient
    let tokens: any AuthTokenProviding
    let listingRepository: any ListingRepository
    let profileRepository: any ProfileRepository

    func fetchConversations(for userId: UUID) async throws -> [Conversation] {
        let token = try await tokens.validAccessToken()
        let uid = userId.uuidString.lowercased()
        let url = client.restURL("rest/v1/conversations", queryItems: [
            URLQueryItem(name: "select", value: "id,listing_id,buyer_id,seller_id,created_at"),
            URLQueryItem(name: "or", value: "(buyer_id.eq.\(uid),seller_id.eq.\(uid))"),
            URLQueryItem(name: "order", value: "created_at.desc")
        ])
        let request = client.authenticatedRequest(url: url, method: "GET", accessToken: token)
        return try await client.send(request)
    }

    func findConversation(listingId: UUID, buyerId: UUID, sellerId: UUID) async throws -> Conversation? {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/conversations", queryItems: [
            URLQueryItem(name: "select", value: "id,listing_id,buyer_id,seller_id,created_at"),
            URLQueryItem(name: "listing_id", value: "eq.\(listingId.uuidString.lowercased())"),
            URLQueryItem(name: "buyer_id", value: "eq.\(buyerId.uuidString.lowercased())"),
            URLQueryItem(name: "seller_id", value: "eq.\(sellerId.uuidString.lowercased())")
        ])
        let request = client.authenticatedRequest(url: url, method: "GET", accessToken: token)
        let conversations: [Conversation] = try await client.send(request)
        return conversations.first
    }

    func createConversation(listingId: UUID, buyerId: UUID, sellerId: UUID) async throws -> Conversation {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/conversations", queryItems: [
            URLQueryItem(name: "select", value: "id,listing_id,buyer_id,seller_id,created_at")
        ])
        var request = client.authenticatedRequest(url: url, method: "POST", accessToken: token)
        request.httpBody = try SupabaseJSON.encoder.encode(
            ConversationInsert(listingId: listingId, buyerId: buyerId, sellerId: sellerId)
        )
        let conversations: [Conversation] = try await client.send(request)
        guard let conversation = conversations.first else {
            throw APIError.message("Could not start the conversation.")
        }
        return conversation
    }

    func fetchMessages(conversationId: UUID) async throws -> [ChatMessage] {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/messages", queryItems: [
            URLQueryItem(name: "select", value: "id,conversation_id,sender_id,body,created_at"),
            URLQueryItem(name: "conversation_id", value: "eq.\(conversationId.uuidString.lowercased())"),
            URLQueryItem(name: "order", value: "created_at.asc")
        ])
        let request = client.authenticatedRequest(url: url, method: "GET", accessToken: token)
        return try await client.send(request)
    }

    func sendMessage(conversationId: UUID, senderId: UUID, body: String) async throws -> ChatMessage {
        let token = try await tokens.validAccessToken()
        let url = client.restURL("rest/v1/messages", queryItems: [
            URLQueryItem(name: "select", value: "id,conversation_id,sender_id,body,created_at")
        ])
        var request = client.authenticatedRequest(url: url, method: "POST", accessToken: token)
        request.httpBody = try SupabaseJSON.encoder.encode(
            MessageInsert(conversationId: conversationId, senderId: senderId, body: body)
        )
        let messages: [ChatMessage] = try await client.send(request)
        guard let message = messages.first else {
            throw APIError.message("Could not send the message.")
        }
        return message
    }

    func fetchListing(id: UUID) async throws -> Listing? {
        try await listingRepository.fetchListing(id: id)
    }

    func fetchProfiles(ids: [UUID]) async throws -> [UserProfile] {
        try await profileRepository.fetchProfiles(ids: ids)
    }
}

final class MockMessagingRepository: MessagingRepository, @unchecked Sendable {
    var conversations: [Conversation]
    var messages: [ChatMessage]
    var listings: [UUID: Listing]
    var profiles: [UUID: UserProfile]
    var createError: Error?
    var sendError: Error?

    init(
        conversations: [Conversation] = [],
        messages: [ChatMessage] = [],
        listings: [Listing] = MockListingRepository.seededListings,
        profiles: [UserProfile] = []
    ) {
        self.conversations = conversations
        self.messages = messages
        self.listings = Dictionary(uniqueKeysWithValues: listings.map { ($0.id, $0) })
        self.profiles = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
    }

    func fetchConversations(for userId: UUID) async throws -> [Conversation] {
        conversations
            .filter { $0.buyerId == userId || $0.sellerId == userId }
            .sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
    }

    func findConversation(listingId: UUID, buyerId: UUID, sellerId: UUID) async throws -> Conversation? {
        conversations.first {
            $0.listingId == listingId && $0.buyerId == buyerId && $0.sellerId == sellerId
        }
    }

    func createConversation(listingId: UUID, buyerId: UUID, sellerId: UUID) async throws -> Conversation {
        if let createError { throw createError }
        if buyerId == sellerId {
            throw APIError.message("You cannot message yourself.")
        }
        if let existing = conversations.first(where: {
            $0.listingId == listingId && $0.buyerId == buyerId && $0.sellerId == sellerId
        }) {
            return existing
        }
        let conversation = Conversation(
            id: UUID(),
            listingId: listingId,
            buyerId: buyerId,
            sellerId: sellerId,
            createdAt: .now
        )
        conversations.append(conversation)
        return conversation
    }

    func fetchMessages(conversationId: UUID) async throws -> [ChatMessage] {
        messages
            .filter { $0.conversationId == conversationId }
            .sorted { ($0.createdAt ?? .distantPast) < ($1.createdAt ?? .distantPast) }
    }

    func sendMessage(conversationId: UUID, senderId: UUID, body: String) async throws -> ChatMessage {
        if let sendError { throw sendError }
        let message = ChatMessage(
            id: UUID(),
            conversationId: conversationId,
            senderId: senderId,
            body: body,
            createdAt: .now
        )
        messages.append(message)
        return message
    }

    func fetchListing(id: UUID) async throws -> Listing? {
        listings[id]
    }

    func fetchProfiles(ids: [UUID]) async throws -> [UserProfile] {
        ids.compactMap { profiles[$0] }
    }
}
