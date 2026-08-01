import SwiftUI

/// Shown once, right after first sign-in: pick a unique public username.
struct UsernameView: View {
    var session: Session

    @State private var name = ""
    @State private var status: Status = .idle
    @State private var checking = false

    enum Status: Equatable {
        case idle, available, taken, invalid, saving, error(String)
    }

    /// 3–20 chars, letters/numbers/underscore.
    private var normalized: String { name.trimmingCharacters(in: .whitespaces) }
    private var isValidFormat: Bool {
        let ok = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")
        return (3...20).contains(normalized.count) && normalized.unicodeScalars.allSatisfy(ok.contains)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Choose a username")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Brand.cream)
            Text("This is how you'll appear on reactions and in discussion.")
                .font(.subheadline)
                .foregroundStyle(Brand.creamDim)

            HStack {
                Text("@").foregroundStyle(Brand.creamDim)
                TextField("username", text: $name)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(Brand.cream)
                    .onChange(of: name) { _, _ in status = .idle }
            }
            .padding()
            .background(Brand.navyElevated, in: RoundedRectangle(cornerRadius: 12))

            statusLine

            Spacer()

            Button {
                Task { await claim() }
            } label: {
                Text(status == .saving ? "Saving…" : "Continue")
                    .font(.headline)
                    .foregroundStyle(Brand.navy)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isValidFormat ? Brand.gold : Brand.gold.opacity(0.4),
                                in: RoundedRectangle(cornerRadius: 12))
            }
            .disabled(!isValidFormat || status == .saving)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Brand.navy.ignoresSafeArea())
    }

    @ViewBuilder
    private var statusLine: some View {
        switch status {
        case .idle:
            Text("3–20 letters, numbers, or underscores.")
                .font(.caption).foregroundStyle(Brand.creamDim)
        case .available:
            Label("Available", systemImage: "checkmark.circle.fill")
                .font(.caption).foregroundStyle(.green)
        case .taken:
            Label("That username is taken", systemImage: "xmark.circle.fill")
                .font(.caption).foregroundStyle(.red)
        case .invalid:
            Text("Use 3–20 letters, numbers, or underscores.")
                .font(.caption).foregroundStyle(.red)
        case .saving:
            ProgressView().tint(Brand.gold)
        case .error(let message):
            Text(message).font(.caption).foregroundStyle(.red)
        }
    }

    private func claim() async {
        guard isValidFormat else { status = .invalid; return }
        guard let uid = session.appleUserID else { return }
        status = .saving
        guard await ProfileService.isAvailable(normalized) else {
            status = .taken; return
        }
        switch await ProfileService.create(appleUserID: uid, username: normalized) {
        case .created:
            session.setUsername(normalized)
        case .taken:
            // A 409 can mean the *name* is taken — or that this account already has a profile (its id
            // is the primary key). If it's the latter, adopt the existing profile instead of trapping
            // the user on this screen.
            if let existing = await ProfileService.profile(for: uid) {
                session.setAvatarURL(existing.avatar_url)
                session.setUsername(existing.username)
            } else {
                status = .taken
            }
        case .failed:
            status = .error("Couldn't save — check your connection and that the profiles table exists, then try again.")
        }
    }
}
