import Foundation

/// The curated reaction set — reverent and devotional by design (no "dislike"). These are emoji for
/// the MVP; the plan is to replace them with custom gold/cream brand glyphs (halo, dove, flame, cross,
/// praying hands) so reacting feels unmistakably Bible Social.
enum Reaction: String, CaseIterable, Identifiable {
    case amen, spirit, blessed, fire, love
    var id: String { rawValue }
    var emoji: String {
        switch self {
        case .amen: return "🙏"
        case .spirit: return "🕊️"
        case .blessed: return "😇"
        case .fire: return "🔥"
        case .love: return "❤️"
        }
    }
    var label: String {
        switch self {
        case .amen: return "Amen"
        case .spirit: return "Spirit"
        case .blessed: return "Blessed"
        case .fire: return "Stirred"
        case .love: return "Love"
        }
    }
}

/// A comment on a verse, as returned by the backend. `score` is the Reddit-style net vote total
/// (upvotes − downvotes); comments are surfaced highest-score first.
struct Comment: Identifiable, Decodable {
    let id: String
    let verse_id: String
    let author: String
    let body: String
    let score: Int
    let created_at: Date
}

/// Aggregated reaction counts for one verse (kind → count).
typealias ReactionCounts = [String: Int]

/// An anonymous, per-install identity for the MVP — enough to react/comment and have a stable handle,
/// upgradeable to Sign in with Apple later. No account, no PII.
enum AnonIdentity {
    static var userID: String {
        let key = "bs_user_id"
        if let existing = UserDefaults.standard.string(forKey: key) { return existing }
        let id = UUID().uuidString
        UserDefaults.standard.set(id, forKey: key)
        return id
    }

    static var handle: String {
        get {
            let key = "bs_handle"
            if let existing = UserDefaults.standard.string(forKey: key) { return existing }
            let generated = "Reader \(Int.random(in: 1000...9999))"
            UserDefaults.standard.set(generated, forKey: key)
            return generated
        }
        set { UserDefaults.standard.set(newValue, forKey: "bs_handle") }
    }
}
