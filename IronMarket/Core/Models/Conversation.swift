import Foundation

struct Conversation: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let listingId: UUID
    let buyerId: UUID
    let sellerId: UUID
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case buyerId = "buyer_id"
        case sellerId = "seller_id"
        case createdAt = "created_at"
    }

    func otherParticipantId(for userId: UUID) -> UUID {
        userId == buyerId ? sellerId : buyerId
    }
}

struct ChatMessage: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let conversationId: UUID
    let senderId: UUID
    let body: String
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case conversationId = "conversation_id"
        case senderId = "sender_id"
        case body
        case createdAt = "created_at"
    }
}

struct ConversationSummary: Identifiable, Hashable, Sendable {
    let conversation: Conversation
    var listing: Listing?
    var otherParticipantName: String
    var latestMessage: ChatMessage?

    var id: UUID { conversation.id }

    var previewText: String {
        latestMessage?.body.nilIfBlank ?? "No messages yet"
    }

    var timestamp: Date? {
        latestMessage?.createdAt ?? conversation.createdAt
    }
}

struct ConversationInsert: Encodable, Sendable {
    let listingId: UUID
    let buyerId: UUID
    let sellerId: UUID

    enum CodingKeys: String, CodingKey {
        case listingId = "listing_id"
        case buyerId = "buyer_id"
        case sellerId = "seller_id"
    }
}

struct MessageInsert: Encodable, Sendable {
    let conversationId: UUID
    let senderId: UUID
    let body: String

    enum CodingKeys: String, CodingKey {
        case conversationId = "conversation_id"
        case senderId = "sender_id"
        case body
    }
}

enum RelativeTimestampFormatter {
    static func string(from date: Date?, now: Date = .now) -> String {
        guard let date else { return "" }
        let interval = now.timeIntervalSince(date)
        if interval < 60 { return "Just now" }
        if interval < 3_600 { return "\(Int(interval / 60))m" }
        if interval < 86_400 { return "\(Int(interval / 3_600))h" }
        if interval < 604_800 { return "\(Int(interval / 86_400))d" }
        return date.formatted(date: .abbreviated, time: .omitted)
    }

    static func messageTime(from date: Date?) -> String {
        guard let date else { return "" }
        return date.formatted(date: .omitted, time: .shortened)
    }
}
