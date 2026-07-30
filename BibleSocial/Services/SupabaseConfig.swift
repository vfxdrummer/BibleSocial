import Foundation

/// Backend configuration. Fill these in from your Supabase project's API settings:
///   Project URL  → Settings → API → Project URL
///   Anon key     → Settings → API → Project API keys → `anon` / publishable (safe to ship in-app).
/// Until then the app runs read-only: the reader works and the social UI shows an "offline" state.
enum SupabaseConfig {
    static let projectURL = URL(string: "https://wmpukeurbocvaehdxfgr.supabase.co")!
    static let anonKey = "sb_publishable_7wMCTjcO0y6PQ9NZo9b26A_n0TckOOB"

    static var isConfigured: Bool {
        anonKey != "REPLACE_ME_ANON_KEY" && projectURL.host?.hasPrefix("REPLACE_ME") == false
    }
}
