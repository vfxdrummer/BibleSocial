import SwiftUI

/// The verses of one chapter. Tap a verse to open its discussion.
struct ChapterReaderView: View {
    let book: Book
    let chapter: Int

    @State private var selected: Verse?

    private var verses: [Verse] { BibleStore.shared.verses(book: book, chapter: chapter) }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(verses) { verse in
                    Button {
                        selected = verse
                    } label: {
                        verseRow(verse, isSelected: selected == verse)
                    }
                    .buttonStyle(.plain)
                    Divider().overlay(Brand.cream.opacity(0.08))
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
        }
        .navigationTitle("\(book.name) \(chapter)")
        .navigationBarTitleDisplayMode(.inline)
        .brandBackground()
        .sheet(item: $selected) { verse in
            VerseDetailView(verse: verse)
                .presentationDetents([.fraction(0.6), .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Brand.navy)
        }
    }

    private func verseRow(_ verse: Verse, isSelected: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(verse.number)")
                .font(.caption2.weight(.bold).monospacedDigit())
                .foregroundStyle(Brand.gold)
                .frame(minWidth: 22, alignment: .trailing)
            Text(verse.text)
                .font(.system(.body, design: .serif))
                .foregroundStyle(Brand.cream)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, isSelected ? 10 : 0)
        .background(isSelected ? Brand.gold.opacity(0.12) : .clear,
                    in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .animation(.snappy(duration: 0.2), value: isSelected)
    }
}
