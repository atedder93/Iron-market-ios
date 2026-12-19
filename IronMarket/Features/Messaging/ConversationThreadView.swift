import SwiftUI

struct ConversationThreadView: View {
    let conversation: Conversation
    var listing: Listing?

    @Environment(AppContainer.self) private var container
    @State private var draft = ""
    @State private var resolvedListing: Listing?
    @State private var showListing = false

    var body: some View {
        VStack(spacing: 0) {
            listingHeader
            Divider().overlay(Theme.line)
            messageList
            composer
        }
        .ironScreenBackground()
        .navigationTitle(headerTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.surface, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(isPresented: $showListing) {
            if let resolvedListing {
                ListingDetailView(listing: resolvedListing)
            }
        }
        .task {
            resolvedListing = listing
            if resolvedListing == nil {
                resolvedListing = await container.messagingStore.listing(for: conversation)
            }
            await container.messagingStore.loadThread(conversationId: conversation.id)
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(4))
                guard !Task.isCancelled else { break }
                await container.messagingStore.loadThread(conversationId: conversation.id)
            }
        }
    }

    private var headerTitle: String {
        resolvedListing?.title ?? "Conversation"
    }

    private var listingHeader: some View {
        Button {
            if resolvedListing != nil {
                showListing = true
            }
        } label: {
            HStack(spacing: 12) {
                ListingPhotoView(
                    url: resolvedListing?.imageURLs.first,
                    categorySlug: resolvedListing?.categorySlug ?? ""
                )
                .frame(width: 56, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(resolvedListing?.title ?? "Listing")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    if let resolvedListing {
                        Text(PriceFormatter.usd(fromCents: resolvedListing.priceCents))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.secondaryInk)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondaryInk)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Theme.surface)
        }
        .buttonStyle(.plain)
        .disabled(resolvedListing == nil)
    }

    private var messageList: some View {
        let messages = container.messagingStore.threadMessages[conversation.id] ?? []
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if let error = container.messagingStore.threadError, messages.isEmpty {
                        Text(error)
                            .font(.subheadline)
                            .foregroundStyle(Theme.accent)
                            .padding()
                    } else if messages.isEmpty {
                        Text("Send a message to start the conversation.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 32)
                    }

                    ForEach(messages) { message in
                        MessageBubble(
                            message: message,
                            isMine: message.senderId == container.authStore.userId
                        )
                        .id(message.id)
                    }
                }
                .padding(16)
            }
            .onChange(of: messages.last?.id) { _, lastId in
                if let lastId {
                    withAnimation {
                        proxy.scrollTo(lastId, anchor: .bottom)
                    }
                }
            }
            .onAppear {
                if let lastId = messages.last?.id {
                    proxy.scrollTo(lastId, anchor: .bottom)
                }
            }
        }
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Message", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .padding(12)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )

            Button {
                Task { await send() }
            } label: {
                Text("Send")
                    .font(.headline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .foregroundStyle(Theme.onAccent)
                    .background(canSend ? Theme.accent : Theme.gunmetal)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .disabled(!canSend)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !container.messagingStore.isSending
    }

    private func send() async {
        let text = draft
        let sent = await container.messagingStore.send(conversationId: conversation.id, body: text)
        if sent {
            draft = ""
        }
    }
}

private struct MessageBubble: View {
    let message: ChatMessage
    let isMine: Bool

    var body: some View {
        HStack {
            if isMine { Spacer(minLength: 48) }
            VStack(alignment: isMine ? .trailing : .leading, spacing: 4) {
                Text(message.body)
                    .font(.body)
                    .foregroundStyle(isMine ? Theme.onAccent : Theme.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(isMine ? Theme.accent : Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isMine ? Color.clear : Theme.line, lineWidth: 1)
                    )
                Text(RelativeTimestampFormatter.messageTime(from: message.createdAt))
                    .font(.caption2)
                    .foregroundStyle(Theme.secondaryInk)
            }
            if !isMine { Spacer(minLength: 48) }
        }
    }
}
