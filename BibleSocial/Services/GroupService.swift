import Foundation

/// Create/join/manage groups. Anon-keyed PostgREST (permissive MVP RLS — see groups.sql).
enum GroupService {

    enum JoinResult { case requested, notFound, alreadyMember, failed }

    private static var userID: String { Session.currentUserID }
    private static var username: String { Session.currentUsername }

    // MARK: - Read

    private struct MembershipGroup: Decodable { let groups: BibleGroup }

    /// Groups I'm an accepted member of (owner is auto-accepted on creation).
    static func myGroups() async -> [BibleGroup] {
        guard SupabaseConfig.isConfigured else { return [] }
        let path = "group_members?user_id=eq.\(userID)&status=eq.accepted&select=groups(id,owner_id,name,invite_code)"
        let rows: [MembershipGroup]? = try? await SupabaseREST.get(path)
        return rows?.map(\.groups) ?? []
    }

    /// Pending join requests for a group (owner-facing).
    static func pendingRequests(groupID: String) async -> [GroupMember] {
        guard SupabaseConfig.isConfigured else { return [] }
        let path = "group_members?group_id=eq.\(groupID)&status=eq.pending&select=user_id,username"
        return (try? await SupabaseREST.get(path)) ?? []
    }

    // MARK: - Create / join

    /// Create a group; the creator is auto-accepted. Returns the new group (nil on failure).
    static func create(name: String) async -> BibleGroup? {
        guard SupabaseConfig.isConfigured else { return nil }
        let id = UUID().uuidString.lowercased()
        let code = inviteCode()
        do {
            try await SupabaseREST.post("groups", body: [
                "id": id, "owner_id": userID, "name": name, "invite_code": code,
            ])
            try await SupabaseREST.post("group_members", body: [
                "group_id": id, "user_id": userID, "username": username, "status": "accepted",
            ])
            return BibleGroup(id: id, owner_id: userID, name: name, invite_code: code)
        } catch {
            return nil
        }
    }

    /// Request to join a group by its invite code. Owner must approve (status starts 'pending').
    static func join(code: String) async -> JoinResult {
        guard SupabaseConfig.isConfigured else { return .failed }
        let clean = code.trimmingCharacters(in: .whitespaces).uppercased()
        let lookup = "groups?invite_code=eq.\(clean)&select=id,owner_id,name,invite_code"
        guard let groups: [BibleGroup] = try? await SupabaseREST.get(lookup), let group = groups.first else {
            return .notFound
        }
        do {
            try await SupabaseREST.post("group_members", body: [
                "group_id": group.id, "user_id": userID, "username": username, "status": "pending",
            ])
            return .requested
        } catch let error as SupabaseREST.HTTPError where error.status == 409 {
            return .alreadyMember   // primary-key conflict = already requested/joined
        } catch {
            return .failed
        }
    }

    // MARK: - Owner actions

    static func approve(groupID: String, userID memberID: String) async {
        try? await SupabaseREST.patch(
            "group_members?group_id=eq.\(groupID)&user_id=eq.\(memberID)", body: ["status": "accepted"])
    }

    static func remove(groupID: String, userID memberID: String) async {
        try? await SupabaseREST.delete("group_members?group_id=eq.\(groupID)&user_id=eq.\(memberID)")
    }

    /// Leave a group (or, for the owner, this just removes their membership).
    static func leave(groupID: String) async {
        await remove(groupID: groupID, userID: userID)
    }

    // MARK: - Helpers

    /// A short, human-friendly code (no ambiguous chars).
    private static func inviteCode(length: Int = 6) -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<length).map { _ in alphabet.randomElement()! })
    }
}
