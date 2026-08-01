import Foundation

/// Reads/writes the `profiles` table (Apple user id → chosen username).
enum ProfileService {
    struct Profile: Decodable { let id: String; let username: String; let avatar_url: String? }
    private struct Row: Decodable { let id: String; let username: String }

    /// The full profile for this account, if it exists. Uses `select=*` (not a fixed column list) so
    /// a schema difference — e.g. a database that predates the `avatar_url` column — can't make the
    /// whole lookup error out and wrongly send a returning user back to the username screen.
    static func profile(for appleUserID: String) async -> Profile? {
        guard SupabaseConfig.isConfigured else { return nil }
        let path = "profiles?id=eq.\(appleUserID)&select=*"
        let rows: [Profile]? = try? await SupabaseREST.get(path)
        return rows?.first
    }

    /// The username already chosen by this account, if any.
    static func username(for appleUserID: String) async -> String? {
        await profile(for: appleUserID)?.username
    }

    /// Change the username. `taken` on a unique conflict, `failed` on any other error.
    static func updateUsername(appleUserID: String, to username: String) async -> ClaimOutcome {
        guard SupabaseConfig.isConfigured else { return .failed }
        do {
            try await SupabaseREST.patch("profiles?id=eq.\(appleUserID)", body: ["username": username])
            return .created
        } catch let error as SupabaseREST.HTTPError where error.status == 409 {
            return .taken
        } catch {
            return .failed
        }
    }

    /// Upload a new avatar image and save its URL on the profile. Returns the URL on success.
    static func updateAvatar(appleUserID: String, jpeg: Data) async -> String? {
        guard let url = await SupabaseREST.uploadPublicImage(
            bucket: "avatars", path: "\(appleUserID).jpg", jpeg: jpeg) else { return nil }
        // Cache-bust so the new image shows immediately.
        let versioned = url + "?v=\(Int(Date().timeIntervalSince1970))"
        try? await SupabaseREST.patch("profiles?id=eq.\(appleUserID)", body: ["avatar_url": versioned])
        return versioned
    }

    /// Whether a username is free (case-insensitive; the column is citext).
    static func isAvailable(_ username: String) async -> Bool {
        guard SupabaseConfig.isConfigured else { return true }
        let encoded = username.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? username
        let path = "profiles?username=eq.\(encoded)&select=id"
        let rows: [Row]? = try? await SupabaseREST.get(path)
        return (rows?.isEmpty ?? true)
    }

    enum ClaimOutcome { case created, taken, failed }

    /// Claim a username for this account. `taken` = unique conflict (409); `failed` = any other
    /// backend error (e.g. missing table, no connection) so the UI can say the right thing.
    static func create(appleUserID: String, username: String) async -> ClaimOutcome {
        guard SupabaseConfig.isConfigured else { return .failed }
        do {
            try await SupabaseREST.post("profiles", body: ["id": appleUserID, "username": username])
            return .created
        } catch let error as SupabaseREST.HTTPError where error.status == 409 {
            return .taken
        } catch {
            return .failed
        }
    }
}
