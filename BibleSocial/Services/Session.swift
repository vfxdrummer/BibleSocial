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
    }

    /// Called after a successful Sign in with Apple. Pulls an existing username if this account has one.
    func signedIn(appleUserID id: String) async {
        appleUserID = id
        UserDefaults.standard.set(id, forKey: Keys.appleUID)
        if let existing = await ProfileService.username(for: id) {
            setUsername(existing)
        }
    }

    func setUsername(_ name: String) {
        username = name
        UserDefaults.standard.set(name, forKey: Keys.username)
    }

    func signOut() {
        appleUserID = nil
        username = nil
        UserDefaults.standard.removeObject(forKey: Keys.appleUID)
        UserDefaults.standard.removeObject(forKey: Keys.username)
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
    }
}
