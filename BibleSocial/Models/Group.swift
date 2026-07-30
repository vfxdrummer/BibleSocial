import Foundation

/// A user-created circle (small group, family, study cohort) with a shareable invite code.
struct BibleGroup: Identifiable, Decodable, Hashable {
    let id: String
    let owner_id: String
    let name: String
    let invite_code: String

    var isOwnedByMe: Bool { owner_id == Session.currentUserID }
}

/// A membership row — used to show pending join requests to an owner.
struct GroupMember: Identifiable, Decodable {
    let user_id: String
    let username: String?
    var id: String { user_id }
    var displayName: String { username ?? "A reader" }
}
