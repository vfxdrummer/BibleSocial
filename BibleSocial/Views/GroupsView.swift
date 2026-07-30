import SwiftUI
import UIKit

/// Create groups, join by invite code, approve requests, and manage membership.
struct GroupsView: View {
    var onChange: () -> Void   // let the caller refresh its lens list on dismiss
    @Environment(\.dismiss) private var dismiss

    @State private var groups: [BibleGroup] = []
    @State private var pending: [String: [GroupMember]] = [:]
    @State private var newName = ""
    @State private var joinCode = ""
    @State private var notice: String?
    @State private var loading = true

    var body: some View {
        NavigationStack {
            List {
                createSection
                joinSection
                if let notice {
                    Section { Text(notice).font(.footnote).foregroundStyle(Brand.creamDim) }
                }
                groupsSection
            }
            .scrollContentBackground(.hidden)
            .background(Brand.navy.ignoresSafeArea())
            .navigationTitle("Groups")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.tint(Brand.gold)
                }
            }
            .task { await load() }
        }
    }

    // MARK: Sections

    private var createSection: some View {
        Section("Create a group") {
            TextField("Group name (e.g. Tuesday Study)", text: $newName)
                .foregroundStyle(Brand.cream)
            Button("Create") { Task { await create() } }
                .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                .tint(Brand.gold)
        }
        .listRowBackground(Brand.navyElevated)
    }

    private var joinSection: some View {
        Section("Join with a code") {
            TextField("Invite code", text: $joinCode)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .foregroundStyle(Brand.cream)
            Button("Request to join") { Task { await join() } }
                .disabled(joinCode.trimmingCharacters(in: .whitespaces).isEmpty)
                .tint(Brand.gold)
        }
        .listRowBackground(Brand.navyElevated)
    }

    @ViewBuilder
    private var groupsSection: some View {
        Section("Your groups") {
            if loading {
                ProgressView().tint(Brand.gold)
            } else if groups.isEmpty {
                Text("None yet — create one or join with a code.")
                    .font(.subheadline).foregroundStyle(Brand.creamDim)
            } else {
                ForEach(groups) { group in groupRow(group) }
            }
        }
        .listRowBackground(Brand.navyElevated)
    }

    private func groupRow(_ group: BibleGroup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(group.name, systemImage: "person.2.fill").foregroundStyle(Brand.cream)
                Spacer()
                if group.isOwnedByMe {
                    Text("Owner").font(.caption2).foregroundStyle(Brand.gold)
                }
            }

            if group.isOwnedByMe {
                Button {
                    UIPasteboard.general.string = group.invite_code
                    notice = "Invite code \(group.invite_code) copied."
                } label: {
                    Label("Code: \(group.invite_code)  (tap to copy)", systemImage: "doc.on.doc")
                        .font(.caption).foregroundStyle(Brand.gold)
                }

                let requests = pending[group.id] ?? []
                if !requests.isEmpty {
                    Text("Requests").font(.caption.weight(.semibold)).foregroundStyle(Brand.creamDim)
                    ForEach(requests) { member in
                        HStack {
                            Text(member.displayName).font(.subheadline).foregroundStyle(Brand.cream)
                            Spacer()
                            Button("Approve") { Task { await approve(group, member) } }
                                .buttonStyle(.borderedProminent).tint(Brand.gold).controlSize(.small)
                            Button("Deny") { Task { await deny(group, member) } }
                                .buttonStyle(.bordered).tint(.red).controlSize(.small)
                        }
                    }
                }
            }

            Button(group.isOwnedByMe ? "Delete / leave" : "Leave group", role: .destructive) {
                Task { await leave(group) }
            }
            .font(.caption)
        }
        .padding(.vertical, 4)
    }

    // MARK: Actions

    private func load() async {
        groups = await GroupService.myGroups()
        for group in groups where group.isOwnedByMe {
            pending[group.id] = await GroupService.pendingRequests(groupID: group.id)
        }
        loading = false
        onChange()
    }

    private func create() async {
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard let group = await GroupService.create(name: name) else {
            notice = "Couldn't create the group — try again."; return
        }
        newName = ""
        notice = "Created “\(group.name)”. Share code \(group.invite_code) to invite others."
        await load()
    }

    private func join() async {
        switch await GroupService.join(code: joinCode) {
        case .requested:     notice = "Request sent — the group owner will approve it."
        case .notFound:      notice = "No group found for that code."
        case .alreadyMember: notice = "You've already joined or requested that group."
        case .failed:        notice = "Couldn't send the request — try again."
        }
        joinCode = ""
        await load()
    }

    private func approve(_ group: BibleGroup, _ member: GroupMember) async {
        await GroupService.approve(groupID: group.id, userID: member.user_id)
        pending[group.id] = await GroupService.pendingRequests(groupID: group.id)
    }

    private func deny(_ group: BibleGroup, _ member: GroupMember) async {
        await GroupService.remove(groupID: group.id, userID: member.user_id)
        pending[group.id] = await GroupService.pendingRequests(groupID: group.id)
    }

    private func leave(_ group: BibleGroup) async {
        await GroupService.leave(groupID: group.id)
        await load()
    }
}
