import Foundation

/// Aggregated activity for a verse, from the `verse_activity` view.
struct VerseActivity: Decodable, Identifiable {
    let verse_id: String
    let reaction_count: Int
    let comment_count: Int
    let activity: Int
    let last_comment_at: Date?
    let last_reaction_at: Date?
    var id: String { verse_id }
}

/// The trending feed. v1 ranks *public* community activity (group/private trending can follow the
/// lens later). Sorts map to a PostgREST ordering on the aggregated view.
enum TrendingService {

    enum Sort: String, CaseIterable, Identifiable {
        case popular, reactions, comments, latestComment, latestReaction
        var id: String { rawValue }
        var label: String {
            switch self {
            case .popular: return "Most popular"
            case .reactions: return "Most reactions"
            case .comments: return "Most comments"
            case .latestComment: return "Latest comment"
            case .latestReaction: return "Latest reaction"
            }
        }
        /// PostgREST `order` clause.
        var order: String {
            switch self {
            case .popular: return "activity.desc,last_comment_at.desc.nullslast"
            case .reactions: return "reaction_count.desc"
            case .comments: return "comment_count.desc"
            case .latestComment: return "last_comment_at.desc.nullslast"
            case .latestReaction: return "last_reaction_at.desc.nullslast"
            }
        }
    }

    static func feed(sort: Sort, limit: Int = 50) async -> [VerseActivity] {
        guard SupabaseConfig.isConfigured else { return [] }
        let path = "verse_activity?audience=eq.public&order=\(sort.order)&limit=\(limit)&select=verse_id,reaction_count,comment_count,activity,last_comment_at,last_reaction_at"
        return (try? await SupabaseREST.get(path)) ?? []
    }
}
