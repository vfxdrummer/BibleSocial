import Foundation
import Observation

/// The signed-in account. Identity is the stable Apple user id (per-app, cross-device); the username
/// is chosen once and stored in the `profiles` table. Persisted in UserDefaults for the MVP.
@Observable
@MainActor
final class Session {
    static let shared = Session()

    enum Phase { case signedOut, needsUsername, ready }

    private(set) var appleUserID: String?
    private(set) var username: String?
    private(set) var avatarURL: String?
    private(set) var isModerator: Bool

    var phase: Phase {
        if appleUserID == nil { return .signedOut }
        if username == nil { return .needsUsername }
        return .ready
    }

    /// The identity written on reactions/comments. Falls back to a placeholder pre-sign-in.
    var userID: String { appleUserID ?? "anon" }

    private init() {
        appleUserID = UserDefaults.standard.string(forKey: Keys.appleUID)
        username = UserDefaults.standard.string(forKey: Keys.username)
        avatarURL = UserDefaults.standard.string(forKey: Keys.avatarURL)
        isModerator = UserDefaults.standard.bool(forKey: Keys.moderator)
    }

    /// Called after a successful Sign in with Apple. Pulls an existing profile if this account has one.
    func signedIn(appleUserID id: String) async {
        appleUserID = id
        UserDefaults.standard.set(id, forKey: Keys.appleUID)
        if let profile = await ProfileService.profile(for: id) {
            setUsername(profile.username)
            setAvatarURL(profile.avatar_url)
        }
        await refreshModeratorStatus()
    }

    /// Re-check moderator status (call on sign-in and when opening Settings/Profile).
    func refreshModeratorStatus() async {
        guard let id = appleUserID else { return }
        let mod = await ModerationAdminService.isModerator(userID: id)
        isModerator = mod
        UserDefaults.standard.set(mod, forKey: Keys.moderator)
    }

    func setUsername(_ name: String) {
        username = name
        UserDefaults.standard.set(name, forKey: Keys.username)
    }

    func setAvatarURL(_ url: String?) {
        avatarURL = url
        if let url { UserDefaults.standard.set(url, forKey: Keys.avatarURL) }
        else { UserDefaults.standard.removeObject(forKey: Keys.avatarURL) }
    }

    func signOut() {
        appleUserID = nil
        username = nil
        avatarURL = nil
        isModerator = false
        [Keys.appleUID, Keys.username, Keys.avatarURL, Keys.moderator].forEach {
            UserDefaults.standard.removeObject(forKey: $0)
        }
    }

    // Thread-safe snapshots (read from UserDefaults) so background services can read identity without
    // hopping to the main actor.
    nonisolated static var currentUserID: String {
        UserDefaults.standard.string(forKey: Keys.appleUID) ?? "anon"
    }
    nonisolated static var currentUsername: String {
        UserDefaults.standard.string(forKey: Keys.username) ?? "Reader"
    }

    private enum Keys {
        static let appleUID = "bs_apple_uid"
        static let username = "bs_username"
        static let avatarURL = "bs_avatar_url"
        static let moderator = "bs_is_moderator"
    }
}
