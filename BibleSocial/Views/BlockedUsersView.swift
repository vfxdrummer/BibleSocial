import SwiftUI

/// Lists the people you've blocked, with a one-tap unblock.
struct BlockedUsersView: View {
    @State private var blocked: [ModerationService.BlockedUser] = []
    @State private var loading = true

    var body: some View {
        List {
            if loading {
                ProgressView().tint(Brand.gold)
                    .frame(maxWidth: .infinity).listRowBackground(Brand.navy)
            } else if blocked.isEmpty {
                Text("You haven't blocked anyone.")
                    .font(.subheadline).foregroundStyle(Brand.creamDim)
                    .listRowBackground(Brand.navy)
            } else {
                ForEach(blocked) { user in
                    HStack {
                        Label(user.username ?? "A reader", systemImage: "person.slash")
                            .foregroundStyle(Brand.cream)
                        Spacer()
                        Button("Unblock") { Task { await unblock(user) } }
                            .buttonStyle(.bordered)
                            .tint(Brand.gold)
                    }
                    .listRowBackground(Brand.navy)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationTitle("Blocked users")
        .navigationBarTitleDisplayMode(.inline)
        .brandBackground()
        .task { await load() }
    }

    private func load() async {
        blocked = await ModerationService.blockedUsers()
        loading = false
    }

    private func unblock(_ user: ModerationService.BlockedUser) async {
        await ModerationService.unblock(userID: user.id)
        await load()
    }
}
