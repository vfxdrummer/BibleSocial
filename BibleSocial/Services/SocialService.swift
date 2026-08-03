import Foundation

/// Reactions, comments, and votes for a verse. Identity comes from the signed-in `Session`
/// (Apple user id + chosen username). No-ops gracefully until `SupabaseConfig` is filled in.
enum SocialService {

    private static var userID: String { Session.currentUserID }
    private static var author: String { Session.currentUsername }
    private static var audience: String { AppLens.currentAudience }

    /// Private content is scoped to the current user (client-enforced in the MVP; see audience.sql).
    private static var scopeSuffix: String {
        audience == "private" ? "&user_id=eq.\(userID)" : ""
    }

    // MARK: - Reactions

    private struct ReactionRow: Decodable { let user_id: String; let kind: String }

    static func reactions(for verseID: String) async -> (counts: ReactionCounts, mine: Set<String>) {
        guard SupabaseConfig.isConfigured else { return ([:], []) }
        let path = "reactions?verse_id=eq.\(verseID)&audience=eq.\(audience)\(scopeSuffix)&select=user_id,kind"
        guard let rows: [ReactionRow] = try? await SupabaseREST.get(path) else { return ([:], []) }
        var counts: ReactionCounts = [:]
        var mine: Set<String> = []
        for row in rows {
            counts[row.kind, default: 0] += 1
            if row.user_id == userID { mine.insert(row.kind) }
        }
        return (counts, mine)
    }

    static func toggleReaction(_ kind: Reaction, on verseID: String, isOn: Bool) async {
        guard SupabaseConfig.isConfigured else { return }
        if isOn {
            try? await SupabaseREST.post("reactions", body: [
                "verse_id": verseID, "user_id": userID, "kind": kind.rawValue, "audience": audience,
            ])
        } else {
            try? await SupabaseREST.delete(
                "reactions?verse_id=eq.\(verseID)&user_id=eq.\(userID)&kind=eq.\(kind.rawValue)&audience=eq.\(audience)")
        }
    }

    // MARK: - Comments

    static func comments(for verseID: String) async -> [Comment] {
        guard SupabaseConfig.isConfigured else { return [] }
        let path = "comments?verse_id=eq.\(verseID)&audience=eq.\(audience)\(scopeSuffix)&select=id,verse_id,user_id,author,body,score,created_at&order=score.desc,created_at.desc"
        return (try? await SupabaseREST.get(path)) ?? []
    }

    static func postComment(_ body: String, on verseID: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.post("comments", body: [
            "verse_id": verseID, "user_id": userID, "author": author, "body": body, "audience": audience,
        ])
    }

    // MARK: - Comment votes

    private struct VoteRow: Decodable { let comment_id: String; let value: Int }

    static func myVotes(commentIDs: [String]) async -> [String: Int] {
        guard SupabaseConfig.isConfigured, !commentIDs.isEmpty else { return [:] }
        let list = commentIDs.joined(separator: ",")
        let path = "comment_votes?user_id=eq.\(userID)&comment_id=in.(\(list))&select=comment_id,value"
        guard let rows: [VoteRow] = try? await SupabaseREST.get(path) else { return [:] }
        return Dictionary(rows.map { ($0.comment_id, $0.value) }, uniquingKeysWith: { a, _ in a })
    }

    static func vote(_ value: Int, on commentID: String) async {
        guard SupabaseConfig.isConfigured else { return }
        if value == 0 {
            try? await SupabaseREST.delete("comment_votes?comment_id=eq.\(commentID)&user_id=eq.\(userID)")
        } else {
            try? await SupabaseREST.post("comment_votes", body: [
                "comment_id": commentID, "user_id": userID, "value": value,
            ], upsertOnConflict: "comment_id,user_id")
        }
    }
}
