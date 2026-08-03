import Foundation

/// Moderator-facing tools: review reports, remove comments, manage moderators, and handle requests.
/// The console is shown in-app only to accounts in the `moderators` table (plus DEBUG builds).
enum ModerationAdminService {

    struct Report: Identifiable, Decodable {
        let id: String
        let comment_id: String?
        let reported_user: String?
        let reporter_id: String
        let reason: String?
        let created_at: Date
    }
    struct CommentRow: Decodable { let id: String; let body: String; let author: String }
    struct Moderator: Identifiable { let id: String; let username: String? }
    struct ModRequest: Identifiable, Decodable {
        let user_id: String
        let username: String?
        let note: String?
        var id: String { user_id }
    }

    private struct IDRow: Decodable { let user_id: String }
    private struct ProfileRow: Decodable { let id: String; let username: String }

    // MARK: - Status

    static func isModerator(userID: String) async -> Bool {
        guard SupabaseConfig.isConfigured else { return false }
        let rows: [IDRow]? = try? await SupabaseREST.get("moderators?user_id=eq.\(userID)&select=user_id")
        return !(rows?.isEmpty ?? true)
    }

    // MARK: - Reports

    static func reports() async -> [Report] {
        guard SupabaseConfig.isConfigured else { return [] }
        return (try? await SupabaseREST.get("reports?select=*&order=created_at.desc&limit=100")) ?? []
    }

    static func comments(ids: [String]) async -> [String: CommentRow] {
        guard SupabaseConfig.isConfigured, !ids.isEmpty else { return [:] }
        let list = ids.joined(separator: ",")
        let rows: [CommentRow]? = try? await SupabaseREST.get("comments?id=in.(\(list))&select=id,body,author")
        return Dictionary(uniqueKeysWithValues: (rows ?? []).map { ($0.id, $0) })
    }

    static func deleteComment(id: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.delete("comments?id=eq.\(id)")
    }

    static func dismissReport(id: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.delete("reports?id=eq.\(id)")
    }

    // MARK: - Moderators

    static func moderators() async -> [Moderator] {
        guard SupabaseConfig.isConfigured else { return [] }
        let ids: [IDRow] = (try? await SupabaseREST.get("moderators?select=user_id&order=created_at.asc")) ?? []
        guard !ids.isEmpty else { return [] }
        let list = ids.map(\.user_id).joined(separator: ",")
        let profs: [ProfileRow] = (try? await SupabaseREST.get("profiles?id=in.(\(list))&select=id,username")) ?? []
        let byID = Dictionary(uniqueKeysWithValues: profs.map { ($0.id, $0.username) })
        return ids.map { Moderator(id: $0.user_id, username: byID[$0.user_id]) }
    }

    /// Promote a user (by exact username) to moderator. Returns false if the username isn't found.
    static func addModerator(username: String) async -> Bool {
        guard SupabaseConfig.isConfigured else { return false }
        guard let id = await userID(forUsername: username) else { return false }
        return await promote(userID: id)
    }

    static func removeModerator(userID: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.delete("moderators?user_id=eq.\(userID)")
    }

    // MARK: - Requests

    /// A user asks to become a moderator (self-serve).
    static func requestToModerate(note: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.post("moderator_requests", body: [
            "user_id": Session.currentUserID, "username": Session.currentUsername, "note": note,
        ], upsertOnConflict: "user_id")
    }

    static func hasRequested(userID: String) async -> Bool {
        guard SupabaseConfig.isConfigured else { return false }
        let rows: [IDRow]? = try? await SupabaseREST.get("moderator_requests?user_id=eq.\(userID)&select=user_id")
        return !(rows?.isEmpty ?? true)
    }

    static func requests() async -> [ModRequest] {
        guard SupabaseConfig.isConfigured else { return [] }
        return (try? await SupabaseREST.get("moderator_requests?select=user_id,username,note&order=created_at.asc")) ?? []
    }

    static func approveRequest(userID: String) async {
        _ = await promote(userID: userID)
        await denyRequest(userID: userID)   // clear the request once approved
    }

    static func denyRequest(userID: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.delete("moderator_requests?user_id=eq.\(userID)")
    }

    // MARK: - Helpers

    private static func promote(userID id: String) async -> Bool {
        do {
            try await SupabaseREST.post("moderators", body: ["user_id": id], upsertOnConflict: "user_id")
            return true
        } catch { return false }
    }

    private static func userID(forUsername username: String) async -> String? {
        let encoded = username.trimmingCharacters(in: .whitespaces)
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? username
        let rows: [ProfileRow]? = try? await SupabaseREST.get("profiles?username=eq.\(encoded)&select=id,username")
        return rows?.first?.id
    }
}
