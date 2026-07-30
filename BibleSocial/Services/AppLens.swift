import Foundation
import Observation

/// The active "lens" — whose reactions/comments you see, and (crucially) the audience you post to.
/// The lens you're viewing in is the audience your new content is scoped to. Phase 2 adds groups.
@Observable
@MainActor
final class AppLens {
    static let shared = AppLens()

    enum Selection: Equatable {
        case publicAll
        case justMe
        // case group(id: String, name: String)   // Phase 2

        var audience: String { self == .justMe ? "private" : "public" }
        var title: String { self == .justMe ? "Just me" : "Public" }
        var icon: String { self == .justMe ? "lock.fill" : "globe" }
    }

    private(set) var selection: Selection

    private init() {
        selection = UserDefaults.standard.string(forKey: Keys.lens) == "me" ? .justMe : .publicAll
    }

    func set(_ selection: Selection) {
        self.selection = selection
        UserDefaults.standard.set(selection == .justMe ? "me" : "public", forKey: Keys.lens)
    }

    /// Thread-safe snapshot for background services (matches Session's pattern).
    nonisolated static var currentAudience: String {
        UserDefaults.standard.string(forKey: Keys.lens) == "me" ? "private" : "public"
    }

    private enum Keys { static let lens = "bs_lens" }
}
