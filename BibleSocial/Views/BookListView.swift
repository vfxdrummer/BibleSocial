import SwiftUI

/// Root screen: the 66 books, split into Old and New Testament.
struct BookListView: View {
    private let books = BibleStore.shared.books
    @State private var session = Session.shared
    @State private var lens = AppLens.shared
    @State private var showingProfile = false
    @State private var showingGroups = false
    @State private var myGroups: [BibleGroup] = []

    var body: some View {
        List {
            Section {
                NavigationLink {
                    DiscoverView()
                } label: {
                    Label("Discover", systemImage: "sparkles")
                        .font(.headline)
                        .foregroundStyle(Brand.gold)
                }
                .listRowBackground(Brand.navy)
            }
            section("Old Testament", books.filter { !$0.isNewTestament })
            section("New Testament", books.filter { $0.isNewTestament })
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationTitle("Bible Social")
        .navigationBarTitleDisplayMode(.inline)
        .brandBackground()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    lensButton(.publicAll)
                    lensButton(.justMe)
                    if !myGroups.isEmpty {
                        Divider()
                        ForEach(myGroups) { group in
                            lensButton(.group(id: group.id, name: group.name))
                        }
                    }
                    Divider()
                    Button {
                        showingGroups = true
                    } label: {
                        Label("Manage groups…", systemImage: "person.2.badge.gearshape")
                    }
                } label: {
                    Label(lens.selection.title, systemImage: lens.selection.icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Brand.gold)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingProfile = true } label: {
                    profileIcon
                }
                .accessibilityLabel("Profile")
            }
        }
        .sheet(isPresented: $showingProfile) {
            ProfileView(session: session)
        }
        .sheet(isPresented: $showingGroups) {
            GroupsView { Task { await loadGroups() } }
        }
        .task { await loadGroups() }
    }

    private func lensButton(_ selection: AppLens.Selection) -> some View {
        Button {
            lens.set(selection)
        } label: {
            Label(selection.title, systemImage: lens.selection == selection ? "checkmark" : selection.icon)
        }
    }

    private func loadGroups() async {
        myGroups = await GroupService.myGroups()
        lens.resetIfMissing(from: myGroups)
    }

    @ViewBuilder
    private var profileIcon: some View {
        if let urlString = session.avatarURL, let url = URL(string: urlString) {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Image(systemName: "person.crop.circle").foregroundStyle(Brand.gold)
            }
            .frame(width: 30, height: 30)
            .clipShape(Circle())
            .overlay(Circle().stroke(Brand.gold, lineWidth: 1))
        } else {
            Image(systemName: "person.crop.circle").font(.title2).foregroundStyle(Brand.gold)
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ books: [Book]) -> some View {
        Section {
            ForEach(books) { book in
                NavigationLink {
                    ChapterListView(book: book)
                } label: {
                    Text(book.name)
                        .font(.body)
                        .foregroundStyle(Brand.cream)
                }
                .listRowBackground(Brand.navy)
            }
        } header: {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Brand.gold)
        }
    }
}
