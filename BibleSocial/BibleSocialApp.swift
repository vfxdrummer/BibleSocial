import SwiftUI

@main
struct BibleSocialApp: App {
    @State private var session = Session.shared

    var body: some Scene {
        WindowGroup {
            Group {
                switch session.phase {
                case .signedOut:
                    SignInView(session: session)
                case .needsUsername:
                    UsernameView(session: session)
                case .ready:
                    NavigationStack { BookListView() }
                }
            }
            .tint(Brand.gold)
            .preferredColorScheme(.dark)
            .animation(.default, value: session.phase)
        }
    }
}
