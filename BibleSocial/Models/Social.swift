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
    let user_id: String
    let author: String
    let body: String
    let score: Int
    let created_at: Date
}

/// Aggregated reaction counts for one verse (kind → count).
typealias ReactionCounts = [String: Int]
