import Foundation

/// Minimal shared PostgREST client used by the social + profile services. All calls are anon-keyed
/// (permissive RLS for the MVP); identity is carried in row fields (user_id / author), not auth
/// tokens yet — tighten with real auth-scoped RLS before launch.
enum SupabaseREST {

    /// A non-2xx response, carrying the status so callers can distinguish (e.g. 409 = unique conflict).
    struct HTTPError: Error { let status: Int }

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let s = try decoder.singleValueContainer().decode(String.self)
            let f = ISO8601DateFormatter()
            f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = f.date(from: s) { return date }
            f.formatOptions = [.withInternetDateTime]
            return f.date(from: s) ?? Date()
        }
        return d
    }()

    private static func request(_ path: String) -> URLRequest {
        // String concatenation (not appendingPathComponent, which would percent-encode "?" / "&").
        let url = URL(string: SupabaseConfig.projectURL.absoluteString + "/rest/v1/" + path)!
        var req = URLRequest(url: url)
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return req
    }

    static func get<T: Decodable>(_ path: String) async throws -> T {
        var req = request(path)
        req.httpMethod = "GET"
        let (data, _) = try await URLSession.shared.data(for: req)
        return try decoder.decode(T.self, from: data)
    }

    static func post(_ table: String, body: [String: Any], upsertOnConflict: String? = nil) async throws {
        var path = table
        if let conflict = upsertOnConflict { path += "?on_conflict=\(conflict)" }
        var req = request(path)
        req.httpMethod = "POST"
        var prefer = "return=minimal"
        if upsertOnConflict != nil { prefer += ",resolution=merge-duplicates" }
        req.setValue(prefer, forHTTPHeaderField: "Prefer")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (_, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw HTTPError(status: http.statusCode)   // e.g. 409 unique violation, 404 missing table
        }
    }

    static func patch(_ path: String, body: [String: Any]) async throws {
        var req = request(path)
        req.httpMethod = "PATCH"
        req.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (_, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw HTTPError(status: http.statusCode)
        }
    }

    static func delete(_ path: String) async throws {
        var req = request(path)
        req.httpMethod = "DELETE"
        _ = try await URLSession.shared.data(for: req)
    }

    /// Upload JPEG bytes to a public Storage bucket (upsert), returning the public URL.
    static func uploadPublicImage(bucket: String, path: String, jpeg: Data) async -> String? {
        guard SupabaseConfig.isConfigured else { return nil }
        let base = SupabaseConfig.projectURL.absoluteString
        guard let url = URL(string: base + "/storage/v1/object/\(bucket)/\(path)") else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        req.setValue("true", forHTTPHeaderField: "x-upsert")   // replace an existing avatar
        req.httpBody = jpeg
        guard let (_, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            return nil
        }
        return base + "/storage/v1/object/public/\(bucket)/\(path)"
    }
}
