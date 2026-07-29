import Foundation

/// Thin PostgREST client for the social layer (reactions, comments, votes). All calls no-op gracefully
/// until `SupabaseConfig` is filled in, so the reader works before the backend exists.
enum SocialService {

    struct NotConfigured: Error {}

    // MARK: - Reactions

    private struct ReactionRow: Decodable { let user_id: String; let kind: String }

    /// All reactions on a verse, reduced to per-kind counts plus the set the current user has made.
    static func reactions(for verseID: String) async -> (counts: ReactionCounts, mine: Set<String>) {
        guard SupabaseConfig.isConfigured else { return ([:], []) }
        let path = "reactions?verse_id=eq.\(verseID)&select=user_id,kind"
        guard let rows: [ReactionRow] = try? await get(path) else { return ([:], []) }
        var counts: ReactionCounts = [:]
        var mine: Set<String> = []
        for row in rows {
            counts[row.kind, default: 0] += 1
            if row.user_id == AnonIdentity.userID { mine.insert(row.kind) }
        }
        return (counts, mine)
    }

    /// Toggle one reaction kind on/off for the current user.
    static func toggleReaction(_ kind: Reaction, on verseID: String, isOn: Bool) async {
        guard SupabaseConfig.isConfigured else { return }
        if isOn {
            _ = try? await post("reactions", body: [
                "verse_id": verseID, "user_id": AnonIdentity.userID, "kind": kind.rawValue,
            ])
        } else {
            let path = "reactions?verse_id=eq.\(verseID)&user_id=eq.\(AnonIdentity.userID)&kind=eq.\(kind.rawValue)"
            _ = try? await delete(path)
        }
    }

    // MARK: - Comments

    /// Comments for a verse, highest-score first (ties broken by newest).
    static func comments(for verseID: String) async -> [Comment] {
        guard SupabaseConfig.isConfigured else { return [] }
        let path = "comments?verse_id=eq.\(verseID)&select=id,verse_id,author,body,score,created_at&order=score.desc,created_at.desc"
        return (try? await get(path)) ?? []
    }

    static func postComment(_ body: String, on verseID: String) async {
        guard SupabaseConfig.isConfigured else { return }
        _ = try? await post("comments", body: [
            "verse_id": verseID,
            "user_id": AnonIdentity.userID,
            "author": AnonIdentity.handle,
            "body": body,
        ])
    }

    // MARK: - Comment votes

    private struct VoteRow: Decodable { let comment_id: String; let value: Int }

    /// The current user's votes on the given comments (comment id → −1/+1).
    static func myVotes(commentIDs: [String]) async -> [String: Int] {
        guard SupabaseConfig.isConfigured, !commentIDs.isEmpty else { return [:] }
        let list = commentIDs.joined(separator: ",")
        let path = "comment_votes?user_id=eq.\(AnonIdentity.userID)&comment_id=in.(\(list))&select=comment_id,value"
        guard let rows: [VoteRow] = try? await get(path) else { return [:] }
        return Dictionary(rows.map { ($0.comment_id, $0.value) }, uniquingKeysWith: { a, _ in a })
    }

    /// Set the user's vote on a comment: +1, −1, or 0 to clear. Upserts, so re-voting replaces.
    static func vote(_ value: Int, on commentID: String) async {
        guard SupabaseConfig.isConfigured else { return }
        if value == 0 {
            let path = "comment_votes?comment_id=eq.\(commentID)&user_id=eq.\(AnonIdentity.userID)"
            _ = try? await delete(path)
        } else {
            _ = try? await post("comment_votes", body: [
                "comment_id": commentID, "user_id": AnonIdentity.userID, "value": value,
            ], upsertOnConflict: "comment_id,user_id")
        }
    }

    // MARK: - REST plumbing

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601WithFractionalSeconds
        return d
    }()

    private static func request(_ path: String) -> URLRequest {
        var req = URLRequest(url: SupabaseConfig.projectURL.appendingPathComponent("rest/v1/\(path)"))
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return req
    }

    private static func get<T: Decodable>(_ path: String) async throws -> T {
        var req = request(path)
        req.httpMethod = "GET"
        let (data, _) = try await URLSession.shared.data(for: req)
        return try decoder.decode(T.self, from: data)
    }

    private static func post(_ table: String, body: [String: Any], upsertOnConflict: String? = nil) async throws {
        var path = table
        if let conflict = upsertOnConflict { path += "?on_conflict=\(conflict)" }
        var req = request(path)
        req.httpMethod = "POST"
        var prefer = "return=minimal"
        if upsertOnConflict != nil { prefer += ",resolution=merge-duplicates" }
        req.setValue(prefer, forHTTPHeaderField: "Prefer")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        _ = try await URLSession.shared.data(for: req)
    }

    private static func delete(_ path: String) async throws {
        var req = request(path)
        req.httpMethod = "DELETE"
        _ = try await URLSession.shared.data(for: req)
    }
}

private extension JSONDecoder.DateDecodingStrategy {
    /// Supabase timestamps come back as ISO8601 with fractional seconds.
    static var iso8601WithFractionalSeconds: JSONDecoder.DateDecodingStrategy {
        .custom { decoder in
            let string = try decoder.singleValueContainer().decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: string) { return date }
            formatter.formatOptions = [.withInternetDateTime]
            return formatter.date(from: string) ?? Date()
        }
    }
}
