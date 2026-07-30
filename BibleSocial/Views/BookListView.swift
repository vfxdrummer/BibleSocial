import SwiftUI

/// Root screen: the 66 books, split into Old and New Testament.
struct BookListView: View {
    private let books = BibleStore.shared.books
    @State private var session = Session.shared
    @State private var lens = AppLens.shared
    @State private var showingProfile = false

    var body: some View {
        List {
            section("Old Testament", books.filter { !$0.isNewTestament })
            section("New Testament", books.filter { $0.isNewTestament })
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationTitle("Bible Social")
        .brandBackground()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Picker("Lens", selection: Binding(
                        get: { lens.selection },
                        set: { lens.set($0) }
                    )) {
                        Label("Public", systemImage: "globe").tag(AppLens.Selection.publicAll)
                        Label("Just me", systemImage: "lock.fill").tag(AppLens.Selection.justMe)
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
