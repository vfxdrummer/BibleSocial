import Foundation

/// A named list of verses, scoped private (yours) or to a group.
struct Collection: Identifiable, Decodable, Hashable {
    let id: String
    let owner_id: String
    let name: String
    let audience: String
}

enum CollectionService {
    private static var userID: String { Session.currentUserID }

    /// Collections available in the current lens: your private ones, or the current group's.
    static func collections() async -> [Collection] {
        guard SupabaseConfig.isConfigured else { return [] }
        let audience = AppLens.currentCollectionAudience
        let filter = audience == "private"
            ? "owner_id=eq.\(userID)&audience=eq.private"
            : "audience=eq.\(audience)"
        let path = "collections?\(filter)&select=id,owner_id,name,audience&order=created_at.desc"
        return (try? await SupabaseREST.get(path)) ?? []
    }

    @discardableResult
    static func create(name: String) async -> Collection? {
        guard SupabaseConfig.isConfigured else { return nil }
        let id = UUID().uuidString.lowercased()
        let audience = AppLens.currentCollectionAudience
        do {
            try await SupabaseREST.post("collections", body: [
                "id": id, "owner_id": userID, "name": name, "audience": audience,
            ])
            return Collection(id: id, owner_id: userID, name: name, audience: audience)
        } catch {
            return nil
        }
    }

    private struct ItemRow: Decodable { let verse_id: String }

    /// Verse ids in a collection (newest added first).
    static func verseIDs(in collectionID: String) async -> [String] {
        guard SupabaseConfig.isConfigured else { return [] }
        let path = "collection_items?collection_id=eq.\(collectionID)&select=verse_id&order=created_at.desc"
        let rows: [ItemRow]? = try? await SupabaseREST.get(path)
        return rows?.map(\.verse_id) ?? []
    }

    static func add(verseID: String, to collectionID: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.post("collection_items", body: [
            "collection_id": collectionID, "verse_id": verseID, "added_by": userID,
        ], upsertOnConflict: "collection_id,verse_id")
    }

    static func remove(verseID: String, from collectionID: String) async {
        guard SupabaseConfig.isConfigured else { return }
        try? await SupabaseREST.delete("collection_items?collection_id=eq.\(collectionID)&verse_id=eq.\(verseID)")
    }
}
