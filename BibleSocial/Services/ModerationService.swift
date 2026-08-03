import Foundation

/// Report objectionable comments and block abusive users. The app filters both out of view; reports
/// land in a table for the developer to review. (App Store requirement for user-generated content.)
enum ModerationService {
    private static var userID: String { Session.currentUserID }

    // MARK: - Blocks

    private struct BlockRow: Decodable { let blocked_id: String }

    /// User ids the current user has blocked (their content is hidden).
    static func blockedUserIDs() async -> Set<String> {
        guard SupabaseConfig.isConfigured else { return [] }
        let rows: [BlockRow]? = try? await SupabaseREST.get(
            "blocks?blocker_id=eq.\(userID)&select=blocked_id")
        return Set(rows?.map(\.blocked_id) ?? [])
    }

    static func block(userID blocked: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.post("blocks", body: [
            "blocker_id": userID, "blocked_id": blocked,
        ], upsertOnConflict: "blocker_id,blocked_id")
    }

    static func unblock(userID blocked: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.delete("blocks?blocker_id=eq.\(userID)&blocked_id=eq.\(blocked)")
    }

    /// Blocked users with their usernames resolved (for the unblock list).
    struct BlockedUser: Identifiable {
        let id: String        // blocked user's account id
        let username: String?
    }

    private struct ProfileRow: Decodable { let id: String; let username: String }

    static func blockedUsers() async -> [BlockedUser] {
        let ids = await blockedUserIDs()
        guard !ids.isEmpty else { return [] }
        let list = ids.joined(separator: ",")
        let profiles: [ProfileRow]? = try? await SupabaseREST.get("profiles?id=in.(\(list))&select=id,username")
        let byID = Dictionary(uniqueKeysWithValues: (profiles ?? []).map { ($0.id, $0.username) })
        return ids.map { BlockedUser(id: $0, username: byID[$0]) }
    }

    // MARK: - Reports

    private struct ReportRow: Decodable { let comment_id: String? }

    /// Comment ids the current user has reported (hidden from their view).
    static func reportedCommentIDs() async -> Set<String> {
        guard SupabaseConfig.isConfigured else { return [] }
        let rows: [ReportRow]? = try? await SupabaseREST.get(
            "reports?reporter_id=eq.\(userID)&select=comment_id")
        return Set(rows?.compactMap(\.comment_id) ?? [])
    }

    static func report(comment: Comment, reason: String = "") async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.post("reports", body: [
            "comment_id": comment.id,
            "reported_user": comment.user_id,
            "reporter_id": userID,
            "reason": reason,
        ])
    }
}
