import Foundation

/// Reads/writes the `profiles` table (Apple user id → chosen username).
enum ProfileService {
    private struct Row: Decodable { let id: String; let username: String }

    /// The username already chosen by this account, if any.
    static func username(for appleUserID: String) async -> String? {
        guard SupabaseConfig.isConfigured else { return nil }
        let path = "profiles?id=eq.\(appleUserID)&select=id,username"
        let rows: [Row]? = try? await SupabaseREST.get(path)
        return rows?.first?.username
    }

    /// Whether a username is free (case-insensitive; the column is citext).
    static func isAvailable(_ username: String) async -> Bool {
        guard SupabaseConfig.isConfigured else { return true }
        let encoded = username.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? username
        let path = "profiles?username=eq.\(encoded)&select=id"
        let rows: [Row]? = try? await SupabaseREST.get(path)
        return (rows?.isEmpty ?? true)
    }

    /// Claim a username for this account. Returns false if it was taken in a race (unique violation).
    static func create(appleUserID: String, username: String) async -> Bool {
        guard SupabaseConfig.isConfigured else { return false }
        do {
            try await SupabaseREST.post("profiles", body: ["id": appleUserID, "username": username])
            return true
        } catch {
            return false
        }
    }
}
