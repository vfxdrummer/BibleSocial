import SwiftUI

/// The social surface for a single verse: the text, devotional reactions, and a Reddit-style
/// (highest-score-first) comment thread.
struct VerseDetailView: View {
    let verse: Verse

    @State private var counts: ReactionCounts = [:]
    @State private var mine: Set<String> = []
    @State private var comments: [Comment] = []
    @State private var myVotes: [String: Int] = [:]
    @State private var draft = ""
    @State private var loading = true
    @State private var lens = AppLens.shared
    @State private var showingAddToCollection = false
    @FocusState private var composing: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                verseCard
                reactionsBar
                if !SupabaseConfig.isConfigured {
                    offlineNote
                }
                commentsSection
            }
            .padding()
        }
        .background(Brand.navy)
        .safeAreaInset(edge: .bottom) { composer }
        .task { await reload() }
        .onChange(of: lens.selection) { _, _ in
            loading = true
            Task { await reload() }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text(verse.reference)
                .font(.headline)
                .foregroundStyle(Brand.cream)
            Label(lens.selection.title, systemImage: lens.selection.icon)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Brand.gold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Brand.gold.opacity(0.15), in: Capsule())
            Spacer()
            Button { showingAddToCollection = true } label: {
                Image(systemName: "bookmark")
                    .font(.title3)
                    .foregroundStyle(Brand.gold)
            }
            .accessibilityLabel("Add to collection")
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Brand.creamDim)
            }
            .accessibilityLabel("Close")
        }
        .sheet(isPresented: $showingAddToCollection) {
            AddToCollectionSheet(verse: verse)
                .presentationDetents([.medium, .large])
                .presentationBackground(Brand.navy)
        }
    }

    // MARK: Verse

    private var verseCard: some View {
        Text(verse.text)
            .font(.system(.title3, design: .serif))
            .foregroundStyle(Brand.cream)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Brand.navyElevated, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: Reactions

    private var reactionsBar: some View {
        HStack(spacing: 10) {
            ForEach(Reaction.allCases) { reaction in
                let isOn = mine.contains(reaction.rawValue)
                let count = counts[reaction.rawValue] ?? 0
                Button {
                    Task { await toggle(reaction, to: !isOn) }
                } label: {
                    HStack(spacing: 4) {
                        Text(reaction.emoji)
                        if count > 0 {
                            Text("\(count)").font(.caption.weight(.semibold).monospacedDigit())
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(isOn ? Brand.gold.opacity(0.22) : Brand.navyElevated,
                                in: Capsule())
                    .overlay(Capsule().stroke(isOn ? Brand.gold : .clear, lineWidth: 1))
                    .foregroundStyle(Brand.cream)
                }
                .buttonStyle(.plain)
                .disabled(!SupabaseConfig.isConfigured)
            }
            Spacer()
        }
    }

    private var offlineNote: some View {
        Text("Connect the backend (SupabaseConfig) to react and discuss. Reading works offline.")
            .font(.caption)
            .foregroundStyle(Brand.creamDim)
            .padding(.vertical, 4)
    }

    // MARK: Comments

    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Discussion")
                .font(.headline)
                .foregroundStyle(Brand.cream)

            if loading {
                ProgressView().tint(Brand.gold)
            } else if comments.isEmpty {
                Text(SupabaseConfig.isConfigured ? "Be the first to share what this verse means to you."
                                                  : "Discussion appears once the backend is connected.")
                    .font(.subheadline)
                    .foregroundStyle(Brand.creamDim)
            } else {
                ForEach(comments) { comment in
                    commentRow(comment)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func commentRow(_ comment: Comment) -> some View {
        let vote = myVotes[comment.id] ?? 0
        return HStack(alignment: .top, spacing: 12) {
            // Reddit-style vote stack.
            VStack(spacing: 2) {
                voteButton(system: "arrowtriangle.up.fill", active: vote == 1) {
                    Task { await castVote(vote == 1 ? 0 : 1, on: comment.id) }
                }
                Text("\(comment.score)")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(vote == 0 ? Brand.creamDim : Brand.gold)
                voteButton(system: "arrowtriangle.down.fill", active: vote == -1) {
                    Task { await castVote(vote == -1 ? 0 : -1, on: comment.id) }
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(comment.author).font(.caption.weight(.semibold)).foregroundStyle(Brand.gold)
                    Text(comment.created_at, style: .relative).font(.caption2).foregroundStyle(Brand.creamDim)
                    Spacer()
                    if comment.user_id != Session.currentUserID {
                        Menu {
                            Button(role: .destructive) { Task { await report(comment) } } label: {
                                Label("Report comment", systemImage: "flag")
                            }
                            Button(role: .destructive) { Task { await block(comment) } } label: {
                                Label("Block \(comment.author)", systemImage: "hand.raised")
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.caption)
                                .foregroundStyle(Brand.creamDim)
                                .padding(.leading, 6)
                        }
                    }
                }
                Text(comment.body).font(.subheadline).foregroundStyle(Brand.cream)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .background(Brand.navyElevated, in: RoundedRectangle(cornerRadius: 12))
    }

    private func voteButton(system: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.caption)
                .foregroundStyle(active ? Brand.gold : Brand.creamDim)
        }
        .buttonStyle(.plain)
        .disabled(!SupabaseConfig.isConfigured)
    }

    // MARK: Composer

    private var composer: some View {
        HStack(spacing: 10) {
            TextField(lens.selection == .justMe ? "Write a private note…" : "Share a reflection…",
                      text: $draft, axis: .vertical)
                .textFieldStyle(.plain)
                .foregroundStyle(Brand.cream)
                .focused($composing)
                .lineLimit(1...4)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Brand.navyElevated, in: Capsule())
            Button {
                Task { await post() }
            } label: {
                Image(systemName: "paperplane.fill").foregroundStyle(Brand.navy)
                    .padding(10)
                    .background(Brand.gold, in: Circle())
            }
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !SupabaseConfig.isConfigured)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: Actions

    private func reload() async {
        let (c, m) = await SocialService.reactions(for: verse.id)
        let list = await SocialService.comments(for: verse.id)
        async let blockedTask = ModerationService.blockedUserIDs()
        async let reportedTask = ModerationService.reportedCommentIDs()
        let (blocked, reported) = await (blockedTask, reportedTask)
        // Hide blocked users' comments and anything the user has reported.
        let visible = list.filter { !blocked.contains($0.user_id) && !reported.contains($0.id) }
        let votes = await SocialService.myVotes(commentIDs: visible.map(\.id))
        counts = c; mine = m; comments = visible; myVotes = votes
        loading = false
    }

    private func report(_ comment: Comment) async {
        await ModerationService.report(comment: comment)
        await reload()
    }

    private func block(_ comment: Comment) async {
        await ModerationService.block(userID: comment.user_id)
        await reload()
    }

    private func toggle(_ reaction: Reaction, to isOn: Bool) async {
        await SocialService.toggleReaction(reaction, on: verse.id, isOn: isOn)
        if isOn { RatingPrompt.recordContribution() }   // engagement signal (adding, not removing)
        let (c, m) = await SocialService.reactions(for: verse.id)
        counts = c; mine = m
    }

    private func castVote(_ value: Int, on commentID: String) async {
        await SocialService.vote(value, on: commentID)
        let list = await SocialService.comments(for: verse.id)
        comments = list
        myVotes = await SocialService.myVotes(commentIDs: list.map(\.id))
    }

    private func post() async {
        let body = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { return }
        draft = ""; composing = false
        await SocialService.postComment(body, on: verse.id)
        RatingPrompt.recordContribution()
        await reload()
        // A posted comment is a strong "invested, happy user" moment. Ask after it settles — engaged
        // users only (≥3 contributions), once per version. (Only shows on App Store builds.)
        try? await Task.sleep(nanoseconds: 800_000_000)
        RatingPrompt.maybePrompt()
    }
}
