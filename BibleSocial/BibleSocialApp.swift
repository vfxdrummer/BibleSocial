import SwiftUI

@main
struct BibleSocialApp: App {
    @State private var session = Session.shared
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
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

                if showSplash {
                    SplashScreen().transition(.opacity)
                }
            }
            .task {
                try? await Task.sleep(nanoseconds: 1_300_000_000)
                withAnimation(.easeOut(duration: 0.45)) { showSplash = false }
            }
        }
    }
}

/// Brief branded launch splash shown over the app on cold start.
private struct SplashScreen: View {
    var body: some View {
        Brand.navy
            .ignoresSafeArea()
            .overlay(
                Image("BibleSocialSplashScreen")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
            )
    }
}
