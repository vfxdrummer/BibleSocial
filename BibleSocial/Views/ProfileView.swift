import SwiftUI
import PhotosUI

/// The account's profile: avatar (add/change), username (change), and sign out.
struct ProfileView: View {
    var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var pickerItem: PhotosPickerItem?
    @State private var uploading = false
    @State private var editingUsername = false
    @State private var newName = ""
    @State private var usernameStatus: String?
    @State private var requestedModerator = false

    /// The moderation console is visible to moderators — and to you in the debug (owner) build.
    private var canModerate: Bool {
        #if DEBUG
        return true
        #else
        return session.isModerator
        #endif
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    avatar
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(session.avatarURL == nil ? "Add photo" : "Change photo",
                              systemImage: "camera")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Brand.gold)
                    }

                    usernameSection

                    Divider().overlay(Brand.cream.opacity(0.1))

                    NavigationLink {
                        BlockedUsersView()
                    } label: {
                        Label("Blocked users", systemImage: "person.slash")
                            .foregroundStyle(Brand.cream)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 6)
                    }

                    moderationRow

                    Spacer(minLength: 20)

                    Button(role: .destructive) { session.signOut() } label: {
                        Text("Sign out").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }
                .padding()
            }
            .background(Brand.navy.ignoresSafeArea())
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.tint(Brand.gold)
                }
            }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task { await uploadAvatar(item) }
            }
            .task {
                await session.refreshModeratorStatus()
                if let id = session.appleUserID {
                    requestedModerator = await ModerationAdminService.hasRequested(userID: id)
                }
            }
        }
    }

    @ViewBuilder
    private var moderationRow: some View {
        if canModerate {
            NavigationLink {
                ModerationAdminView()
            } label: {
                Label("Moderation", systemImage: "shield.lefthalf.filled")
                    .foregroundStyle(Brand.gold)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
            }
        } else {
            Button {
                Task {
                    await ModerationAdminService.requestToModerate(note: "")
                    requestedModerator = true
                }
            } label: {
                Label(requestedModerator ? "Moderator request sent" : "Want to be a moderator? Request here",
                      systemImage: "shield")
                    .foregroundStyle(requestedModerator ? Brand.creamDim : Brand.gold)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
            }
            .disabled(requestedModerator)
        }
    }

    // MARK: Avatar

    private var avatar: some View {
        ZStack {
            if let urlString = session.avatarURL, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    initialsCircle
                }
            } else {
                initialsCircle
            }
        }
        .frame(width: 110, height: 110)
        .clipShape(Circle())
        .overlay(Circle().stroke(Brand.gold, lineWidth: 2))
        .overlay(alignment: .bottomTrailing) {
            if uploading { ProgressView().tint(Brand.gold) }
        }
    }

    private var initialsCircle: some View {
        Circle()
            .fill(Brand.navyElevated)
            .overlay(
                Text(String(session.username?.prefix(1) ?? "?").uppercased())
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Brand.gold)
            )
    }

    private func uploadAvatar(_ item: PhotosPickerItem) async {
        uploading = true
        defer { uploading = false }
        guard let uid = session.appleUserID,
              let data = try? await item.loadTransferable(type: Data.self),
              let jpeg = UIImage(data: data)?.jpegData(compressionQuality: 0.8) else { return }
        if let url = await ProfileService.updateAvatar(appleUserID: uid, jpeg: jpeg) {
            session.setAvatarURL(url)
        }
    }

    // MARK: Username

    private var usernameSection: some View {
        VStack(spacing: 10) {
            if editingUsername {
                HStack {
                    Text("@").foregroundStyle(Brand.creamDim)
                    TextField("username", text: $newName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .foregroundStyle(Brand.cream)
                }
                .padding()
                .background(Brand.navyElevated, in: RoundedRectangle(cornerRadius: 12))

                if let usernameStatus {
                    Text(usernameStatus).font(.caption).foregroundStyle(.red)
                }
                HStack {
                    Button("Cancel") { editingUsername = false; usernameStatus = nil }
                        .buttonStyle(.bordered).tint(Brand.creamDim)
                    Button("Save") { Task { await saveUsername() } }
                        .buttonStyle(.borderedProminent).tint(Brand.gold)
                }
            } else {
                Text("@\(session.username ?? "")")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Brand.cream)
                Button("Change username") {
                    newName = session.username ?? ""
                    editingUsername = true
                }
                .font(.subheadline)
                .tint(Brand.gold)
            }
        }
    }

    private func saveUsername() async {
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard let uid = session.appleUserID else { return }
        guard name != session.username else { editingUsername = false; return }
        usernameStatus = nil
        switch await ProfileService.updateUsername(appleUserID: uid, to: name) {
        case .created:
            session.setUsername(name)
            editingUsername = false
        case .taken:
            usernameStatus = "That username is taken."
        case .failed:
            usernameStatus = "Couldn't save — try again."
        }
    }
}
