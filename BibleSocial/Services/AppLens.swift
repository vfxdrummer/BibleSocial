import Foundation
import Observation

/// The active "lens" — whose reactions/comments you see, and (crucially) the audience you post to.
/// The lens you're viewing in is the audience your new content is scoped to.
@Observable
@MainActor
final class AppLens {
    static let shared = AppLens()

    enum Selection: Equatable {
        case publicAll
        case justMe
        case group(id: String, name: String)

        var audience: String {
            switch self {
            case .publicAll: return "public"
            case .justMe: return "private"
            case .group(let id, _): return "group:\(id)"
            }
        }
        var title: String {
            switch self {
            case .publicAll: return "Public"
            case .justMe: return "Just me"
            case .group(_, let name): return name
            }
        }
        var icon: String {
            switch self {
            case .publicAll: return "globe"
            case .justMe: return "lock.fill"
            case .group: return "person.2.fill"
            }
        }
        var isGroup: Bool {
            if case .group = self { return true }
            return false
        }
    }

    private(set) var selection: Selection

    private init() {
        let audience = UserDefaults.standard.string(forKey: Keys.audience) ?? "public"
        let title = UserDefaults.standard.string(forKey: Keys.title) ?? "Public"
        selection = Self.selection(fromAudience: audience, title: title)
    }

    func set(_ selection: Selection) {
        self.selection = selection
        UserDefaults.standard.set(selection.audience, forKey: Keys.audience)
        UserDefaults.standard.set(selection.title, forKey: Keys.title)
    }

    /// If the selected group is no longer available (left/deleted), fall back to Public.
    func resetIfMissing(from groups: [BibleGroup]) {
        if case .group(let id, _) = selection, !groups.contains(where: { $0.id == id }) {
            set(.publicAll)
        }
    }

    private static func selection(fromAudience audience: String, title: String) -> Selection {
        if audience == "private" { return .justMe }
        if audience.hasPrefix("group:") { return .group(id: String(audience.dropFirst(6)), name: title) }
        return .publicAll
    }

    /// Thread-safe snapshot for background services (matches Session's pattern).
    nonisolated static var currentAudience: String {
        UserDefaults.standard.string(forKey: Keys.audience) ?? "public"
    }

    /// Where a saved verse goes: group collections in a group lens, otherwise your private ones
    /// (Public and Just-Me both save privately, per the collections design).
    nonisolated static var currentCollectionAudience: String {
        let audience = currentAudience
        return audience.hasPrefix("group:") ? audience : "private"
    }

    private enum Keys {
        static let audience = "bs_lens_audience"
        static let title = "bs_lens_title"
    }
}
