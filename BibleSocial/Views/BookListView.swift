import SwiftUI

/// Root screen: the 66 books, split into Old and New Testament.
struct BookListView: View {
    private let books = BibleStore.shared.books

    var body: some View {
        List {
            section("Old Testament", books.filter { !$0.isNewTestament })
            section("New Testament", books.filter { $0.isNewTestament })
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationTitle("Bible Social")
        .brandBackground()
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
