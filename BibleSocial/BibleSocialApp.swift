import SwiftUI

@main
struct BibleSocialApp: App {
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                BookListView()
            }
            .tint(Brand.gold)
            .preferredColorScheme(.dark)
        }
    }
}
