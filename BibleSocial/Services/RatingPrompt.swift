import StoreKit
import UIKit

/// Asks for an App Store rating after a positive, invested action (posting a comment) — but only once
/// the user is clearly engaged (has contributed a few reactions/comments), never on their first, and
/// at most once per marketing version. The system ultimately decides whether to show it and
/// rate-limits it (≈3×/year); this just picks a good moment to ask.
///
/// Note: the prompt only actually appears in **App Store** builds — TestFlight does nothing and dev is
/// inconsistent — so it can't be verified before release, only the trigger logic.
enum RatingPrompt {
    private static let versionKey = "bs_ratingPromptVersion"
    private static let contributionsKey = "bs_contributions"
    private static let minimumContributions = 3

    /// Count a reaction or comment toward "this user is engaged."
    static func recordContribution() {
        let count = UserDefaults.standard.integer(forKey: contributionsKey)
        UserDefaults.standard.set(count + 1, forKey: contributionsKey)
    }

    @MainActor
    static func maybePrompt() {
        guard UserDefaults.standard.integer(forKey: contributionsKey) >= minimumContributions else { return }
        guard UserDefaults.standard.string(forKey: versionKey) != appVersion else { return }
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
        else { return }

        UserDefaults.standard.set(appVersion, forKey: versionKey)
        AppStore.requestReview(in: scene)
    }

    private static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }
}
