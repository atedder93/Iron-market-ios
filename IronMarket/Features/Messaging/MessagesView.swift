import SwiftUI

struct MessagesView: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        NavigationStack {
            Group {
                if !container.authStore.isSignedIn {
                    signedOutState
                } else if container.messagingStore.isLoadingInbox && container.messagingStore.inbox.isEmpty {
                    ProgressView("Loading conversations…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = container.messagingStore.inboxError, container.messagingStore.inbox.isEmpty {
                    ContentUnavailableView(
                        "Could not load messages",
                        systemImage: "exclamationmark.triangle",
                        description: Text(error)
                    )
                } else if container.messagingStore.inbox.isEmpty {
                    ContentUnavailableView(
                        "No messages yet",
                        systemImage: "bubble.left.and.bubble.right",
                        description: Text("Message a seller from a listing to start a conversation.")
                    )
                } else {
                    inboxList
                }
            }
            .ironScreenBackground()
            .navigationTitle("Messages")
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationDestination(for: Conversation.self) { conversation in
                ConversationThreadView(
                    conversation: conversation,
                    listing: container.messagingStore.inbox.first { $0.id == conversation.id }?.listing
                )
            }
            .refreshable {
                await container.messagingStore.refreshInbox()
            }
            .task(id: container.authStore.userId) {
                await container.messagingStore.refreshInbox()
            }
        }
    }

    private var signedOutState: some View {
        VStack(spacing: 16) {
            ContentUnavailableView(
                "Sign in to message sellers",
                systemImage: "bubble.left.and.bubble.right",
                description: Text("Conversations about listings stay between you and the other party.")
            )
            Button("Sign In") {
                container.authStore.presentAuthSheet()
            }
            .font(.headline)
            .foregroundStyle(Theme.onAccent)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Theme.accent)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var inboxList: some View {
        List(container.messagingStore.inbox) { summary in
            NavigationLink(value: summary.conversation) {
                InboxRow(summary: summary)
            }
        }
        .scrollContentBackground(.hidden)
        .listStyle(.plain)
    }
}

private struct InboxRow: View {
    let summary: ConversationSummary

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ListingPhotoView(
                url: summary.listing?.imageURLs.first,
                categorySlug: summary.listing?.categorySlug ?? ""
            )
            .frame(width: 72, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(summary.listing?.title ?? "Listing")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    Spacer()
                    Text(RelativeTimestampFormatter.string(from: summary.timestamp))
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryInk)
                }
                if let listing = summary.listing {
                    Text(PriceFormatter.usd(fromCents: listing.priceCents))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                }
                Text(summary.otherParticipantName)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryInk)
                Text(summary.previewText)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryInk)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
    }
}
