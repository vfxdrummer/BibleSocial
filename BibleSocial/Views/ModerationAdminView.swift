import SwiftUI

/// The moderation console — shown to moderators (and in DEBUG builds). Review reports, remove
/// comments, approve/deny moderator requests, and add or revoke moderators.
struct ModerationAdminView: View {
    @State private var reports: [ModerationAdminService.Report] = []
    @State private var commentByID: [String: ModerationAdminService.CommentRow] = [:]
    @State private var requests: [ModerationAdminService.ModRequest] = []
    @State private var moderators: [ModerationAdminService.Moderator] = []
    @State private var newModerator = ""
    @State private var loading = true
    @State private var note: String?

    /// Managing the moderator roster (approve requests, add/remove moderators) is owner-only — the
    /// debug build. Production moderators only get the reports queue.
    #if DEBUG
    private let canManageModerators = true
    #else
    private let canManageModerators = false
    #endif

    var body: some View {
        List {
            if loading {
                ProgressView().tint(Brand.gold).frame(maxWidth: .infinity).listRowBackground(Brand.navy)
            } else {
                if canManageModerators, !requests.isEmpty { requestsSection }
                reportsSection
                if canManageModerators { moderatorsSection }
                if let note {
                    Section { Text(note).font(.footnote).foregroundStyle(Brand.gold).listRowBackground(Brand.navy) }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationTitle("Moderation")
        .navigationBarTitleDisplayMode(.inline)
        .brandBackground()
        .task { await load() }
    }

    // MARK: Requests

    private var requestsSection: some View {
        Section("Moderator requests") {
            ForEach(requests) { req in
                VStack(alignment: .leading, spacing: 6) {
                    Text(req.username ?? "A reader").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.cream)
                    if let n = req.note, !n.isEmpty {
                        Text(n).font(.caption).foregroundStyle(Brand.creamDim)
                    }
                    HStack {
                        Button("Approve") { Task { await approve(req) } }
                            .buttonStyle(.borderedProminent).tint(Brand.gold).controlSize(.small)
                        Button("Deny") { Task { await deny(req) } }
                            .buttonStyle(.bordered).tint(.red).controlSize(.small)
                    }
                }
                .listRowBackground(Brand.navyElevated)
            }
        }
    }

    // MARK: Reports

    private var reportsSection: some View {
        Section("Reports") {
            if reports.isEmpty {
                Text("No reports. 🙌").font(.subheadline).foregroundStyle(Brand.creamDim).listRowBackground(Brand.navy)
            } else {
                ForEach(reports) { report in reportRow(report) }
            }
        }
    }

    private func reportRow(_ report: ModerationAdminService.Report) -> some View {
        let comment = report.comment_id.flatMap { commentByID[$0] }
        return VStack(alignment: .leading, spacing: 6) {
            if let comment {
                Text(comment.author).font(.caption.weight(.semibold)).foregroundStyle(Brand.gold)
                Text(comment.body).font(.subheadline).foregroundStyle(Brand.cream)
            } else {
                Text("[comment removed]").font(.subheadline).italic().foregroundStyle(Brand.creamDim)
            }
            if let reason = report.reason, !reason.isEmpty {
                Text("Reason: \(reason)").font(.caption2).foregroundStyle(Brand.creamDim)
            }
            Text(report.created_at, style: .relative).font(.caption2).foregroundStyle(Brand.creamDim)
            HStack {
                if comment != nil {
                    Button("Delete comment", role: .destructive) { Task { await deleteComment(report) } }
                        .buttonStyle(.borderedProminent).tint(.red).controlSize(.small)
                }
                Button("Dismiss") { Task { await dismiss(report) } }
                    .buttonStyle(.bordered).tint(Brand.gold).controlSize(.small)
            }
        }
        .listRowBackground(Brand.navyElevated)
    }

    // MARK: Moderators

    private var moderatorsSection: some View {
        Section("Moderators") {
            HStack {
                TextField("Add by username", text: $newModerator)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .foregroundStyle(Brand.cream)
                Button("Add") { Task { await addModerator() } }
                    .disabled(newModerator.trimmingCharacters(in: .whitespaces).isEmpty)
                    .tint(Brand.gold)
            }
            .listRowBackground(Brand.navyElevated)

            ForEach(moderators) { mod in
                HStack {
                    Label(mod.username ?? "A reader", systemImage: "shield.fill").foregroundStyle(Brand.cream)
                    Spacer()
                    Button("Remove", role: .destructive) { Task { await removeModerator(mod) } }
                        .buttonStyle(.bordered).tint(.red).controlSize(.small)
                }
                .listRowBackground(Brand.navyElevated)
            }
        }
    }

    // MARK: Actions

    private func load() async {
        reports = await ModerationAdminService.reports()
        commentByID = await ModerationAdminService.comments(ids: reports.compactMap(\.comment_id))
        if canManageModerators {
            requests = await ModerationAdminService.requests()
            moderators = await ModerationAdminService.moderators()
        }
        loading = false
    }

    private func deleteComment(_ report: ModerationAdminService.Report) async {
        if let id = report.comment_id { await ModerationAdminService.deleteComment(id: id) }
        await ModerationAdminService.dismissReport(id: report.id)
        await load()
    }

    private func dismiss(_ report: ModerationAdminService.Report) async {
        await ModerationAdminService.dismissReport(id: report.id); await load()
    }

    private func approve(_ req: ModerationAdminService.ModRequest) async {
        await ModerationAdminService.approveRequest(userID: req.user_id)
        note = "\(req.username ?? "User") is now a moderator."
        await load()
    }

    private func deny(_ req: ModerationAdminService.ModRequest) async {
        await ModerationAdminService.denyRequest(userID: req.user_id); await load()
    }

    private func addModerator() async {
        let name = newModerator.trimmingCharacters(in: .whitespaces)
        note = await ModerationAdminService.addModerator(username: name)
            ? "Added \(name) as a moderator." : "No user found with that username."
        newModerator = ""
        await load()
    }

    private func removeModerator(_ mod: ModerationAdminService.Moderator) async {
        await ModerationAdminService.removeModerator(userID: mod.id); await load()
    }
}
