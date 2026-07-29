import SwiftUI

/// A grid of chapter numbers for a book.
struct ChapterListView: View {
    let book: Book

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 5)

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(1...book.chapters.count, id: \.self) { chapter in
                    NavigationLink {
                        ChapterReaderView(book: book, chapter: chapter)
                    } label: {
                        Text("\(chapter)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(Brand.cream)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(Brand.navyElevated, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .padding()
        }
        .navigationTitle(book.name)
        .navigationBarTitleDisplayMode(.inline)
        .brandBackground()
    }
}
