import Foundation
import Observation

enum MessageSellerResult: Equatable {
    case needsSignIn
    case ownListing
    case sellerUnavailable
    case opened(Conversation)
    case failed(String)
}

@MainActor
@Observable
final class MessagingStore {
    private let repository: any MessagingRepository
    private let authStore: AuthStore

    var inbox: [ConversationSummary] = []
    var isLoadingInbox = false
    var inboxError: String?
    var threadMessages: [UUID: [ChatMessage]] = [:]
    var threadError: String?
    var isSending = false

    init(repository: any MessagingRepository, authStore: AuthStore) {
        self.repository = repository
        self.authStore = authStore
    }

    func refreshInbox() async {
        guard let userId = authStore.userId else {
            inbox = []
            inboxError = nil
            return
        }
        isLoadingInbox = true
        inboxError = nil
        do {
            let conversations = try await repository.fetchConversations(for: userId)
            inbox = try await summaries(for: conversations, userId: userId)
        } catch {
            inboxError = error.localizedDescription
        }
        isLoadingInbox = false
    }

    func startConversation(for listing: Listing) async -> MessageSellerResult {
        guard let userId = authStore.userId else {
            authStore.presentAuthSheet()
            return .needsSignIn
        }
        guard let sellerId = listing.sellerId else {
            return .sellerUnavailable
        }
        if sellerId == userId {
            return .ownListing
        }

        do {
            if let existing = try await repository.findConversation(
                listingId: listing.id,
                buyerId: userId,
                sellerId: sellerId
            ) {
                return .opened(existing)
            }
            let created = try await repository.createConversation(
                listingId: listing.id,
                buyerId: userId,
                sellerId: sellerId
            )
            await refreshInbox()
            return .opened(created)
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    func loadThread(conversationId: UUID) async {
        threadError = nil
        do {
            threadMessages[conversationId] = try await repository.fetchMessages(conversationId: conversationId)
        } catch {
            threadError = error.localizedDescription
        }
    }

    func send(conversationId: UUID, body: String) async -> Bool {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let senderId = authStore.userId else { return false }
        isSending = true
        defer { isSending = false }
        do {
            let message = try await repository.sendMessage(
                conversationId: conversationId,
                senderId: senderId,
                body: trimmed
            )
            var current = threadMessages[conversationId] ?? []
            if !current.contains(where: { $0.id == message.id }) {
                current.append(message)
            }
            threadMessages[conversationId] = current
            await refreshInbox()
            return true
        } catch {
            threadError = error.localizedDescription
            return false
        }
    }

    func listing(for conversation: Conversation) async -> Listing? {
        try? await repository.fetchListing(id: conversation.listingId)
    }

    private func summaries(for conversations: [Conversation], userId: UUID) async throws -> [ConversationSummary] {
        let otherIDs = conversations.map { $0.otherParticipantId(for: userId) }
        let profiles = try await repository.fetchProfiles(ids: otherIDs)
        let names = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0.displayName) })

        var summaries: [ConversationSummary] = []
        for conversation in conversations {
            let listing = try await repository.fetchListing(id: conversation.listingId)
            let messages = try await repository.fetchMessages(conversationId: conversation.id)
            let otherId = conversation.otherParticipantId(for: userId)
            summaries.append(
                ConversationSummary(
                    conversation: conversation,
                    listing: listing,
                    otherParticipantName: names[otherId] ?? listing?.sellerDisplayName ?? "IronMarket user",
                    latestMessage: messages.last
                )
            )
        }
        return summaries.sorted { ($0.timestamp ?? .distantPast) > ($1.timestamp ?? .distantPast) }
    }
}
