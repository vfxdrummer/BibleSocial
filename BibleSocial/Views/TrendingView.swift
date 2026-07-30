import SwiftUI

/// A discovery feed: the verses the community is most engaged with, sortable a few ways.
/// (Placeholder for a fuller trending experience.)
struct TrendingView: View {
    @State private var sort: TrendingService.Sort = .popular
    @State private var items: [VerseActivity] = []
    @State private var selected: Verse?
    @State private var loading = true

    var body: some View {
        List {
            Section {
                Picker("Sort", selection: $sort) {
                    ForEach(TrendingService.Sort.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.menu)
                .tint(Brand.gold)
                .listRowBackground(Brand.navyElevated)
            }

            Section {
                if loading {
                    ProgressView().tint(Brand.gold)
                        .frame(maxWidth: .infinity).listRowBackground(Brand.navy)
                } else if items.isEmpty {
                    Text("No activity yet — be the first to react or comment on a verse.")
                        .font(.subheadline).foregroundStyle(Brand.creamDim)
                        .listRowBackground(Brand.navy)
                } else {
                    ForEach(items) { item in
                        if let verse = BibleStore.shared.verse(id: item.verse_id) {
                            Button { selected = verse } label: { row(verse, item) }
                                .listRowBackground(Brand.navy)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationTitle("Trending")
        .navigationBarTitleDisplayMode(.inline)
        .brandBackground()
        .task(id: sort) { await load() }
        .sheet(item: $selected) { verse in
            VerseDetailView(verse: verse)
                .presentationDetents([.fraction(0.6), .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Brand.navy)
        }
    }

    private func row(_ verse: Verse, _ item: VerseActivity) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verse.reference).font(.subheadline.weight(.semibold)).foregroundStyle(Brand.gold)
            Text(verse.text)
                .font(.system(.footnote, design: .serif))
                .foregroundStyle(Brand.cream)
                .lineLimit(2)
            HStack(spacing: 14) {
                Label("\(item.reaction_count)", systemImage: "hands.and.sparkles.fill")
                Label("\(item.comment_count)", systemImage: "text.bubble.fill")
            }
            .font(.caption2)
            .foregroundStyle(Brand.creamDim)
        }
        .padding(.vertical, 4)
    }

    private func load() async {
        loading = true
        items = await TrendingService.feed(sort: sort)
        loading = false
    }
}
