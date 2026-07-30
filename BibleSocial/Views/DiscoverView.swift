import SwiftUI

/// Discovery surface: what the community is engaging with (Trending), and your/your-group's saved
/// verse lists (Collections). Both respect the active lens.
struct DiscoverView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case trending, collections
        var id: String { rawValue }
        var label: String { self == .trending ? "Trending" : "Collections" }
    }

    @State private var mode: Mode = .trending
    @State private var lens = AppLens.shared

    // Trending
    @State private var sort: TrendingService.Sort = .popular
    @State private var trending: [VerseActivity] = []
    @State private var loadingTrending = true

    // Collections
    @State private var collections: [Collection] = []
    @State private var loadingCollections = true
    @State private var newCollectionName = ""

    @State private var selected: Verse?

    var body: some View {
        List {
            Section {
                Picker("Mode", selection: $mode) {
                    ForEach(Mode.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Brand.navy)
            }

            if mode == .trending { trendingContent } else { collectionsContent }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationTitle("Discover")
        .navigationBarTitleDisplayMode(.inline)
        .brandBackground()
        .task(id: sort) { await loadTrending() }
        .task { await loadCollections() }
        .sheet(item: $selected) { verse in
            VerseDetailView(verse: verse)
                .presentationDetents([.fraction(0.6), .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Brand.navy)
        }
    }

    // MARK: Trending

    @ViewBuilder
    private var trendingContent: some View {
        Section {
            Picker("Sort", selection: $sort) {
                ForEach(TrendingService.Sort.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.menu).tint(Brand.gold)
            .listRowBackground(Brand.navyElevated)
        }
        Section {
            if loadingTrending {
                ProgressView().tint(Brand.gold).frame(maxWidth: .infinity).listRowBackground(Brand.navy)
            } else if trending.isEmpty {
                emptyText("No activity yet — be the first to react or comment on a verse.")
            } else {
                ForEach(trending) { item in
                    if let verse = BibleStore.shared.verse(id: item.verse_id) {
                        Button { selected = verse } label: { trendingRow(verse, item) }
                            .listRowBackground(Brand.navy)
                    }
                }
            }
        }
    }

    private func trendingRow(_ verse: Verse, _ item: VerseActivity) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verse.reference).font(.subheadline.weight(.semibold)).foregroundStyle(Brand.gold)
            Text(verse.text).font(.system(.footnote, design: .serif)).foregroundStyle(Brand.cream).lineLimit(2)
            HStack(spacing: 14) {
                Label("\(item.reaction_count)", systemImage: "hands.and.sparkles.fill")
                Label("\(item.comment_count)", systemImage: "text.bubble.fill")
            }
            .font(.caption2).foregroundStyle(Brand.creamDim)
        }
        .padding(.vertical, 4)
    }

    // MARK: Collections

    @ViewBuilder
    private var collectionsContent: some View {
        Section {
            Text(lens.selection.isGroup
                 ? "Shared with \(lens.selection.title)"
                 : "Your private collections")
                .font(.caption).foregroundStyle(Brand.creamDim)
                .listRowBackground(Brand.navy)
        }
        Section("New collection") {
            HStack {
                TextField("Name (e.g. Anxiety, Advent)", text: $newCollectionName)
                    .foregroundStyle(Brand.cream)
                Button("Create") { Task { await createCollection() } }
                    .disabled(newCollectionName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .tint(Brand.gold)
            }
            .listRowBackground(Brand.navyElevated)
        }
        Section {
            if loadingCollections {
                ProgressView().tint(Brand.gold).frame(maxWidth: .infinity).listRowBackground(Brand.navy)
            } else if collections.isEmpty {
                emptyText("No collections yet — create one, then add verses from any verse.")
            } else {
                ForEach(collections) { collection in
                    NavigationLink {
                        CollectionDetailView(collection: collection)
                    } label: {
                        Label(collection.name, systemImage: "bookmark.fill").foregroundStyle(Brand.cream)
                    }
                    .listRowBackground(Brand.navy)
                }
            }
        }
    }

    private func emptyText(_ text: String) -> some View {
        Text(text).font(.subheadline).foregroundStyle(Brand.creamDim).listRowBackground(Brand.navy)
    }

    // MARK: Load / actions

    private func loadTrending() async {
        loadingTrending = true
        trending = await TrendingService.feed(sort: sort)
        loadingTrending = false
    }

    private func loadCollections() async {
        loadingCollections = true
        collections = await CollectionService.collections()
        loadingCollections = false
    }

    private func createCollection() async {
        let name = newCollectionName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        await CollectionService.create(name: name)
        newCollectionName = ""
        await loadCollections()
    }
}

/// The verses inside one collection.
struct CollectionDetailView: View {
    let collection: Collection
    @State private var verses: [Verse] = []
    @State private var loading = true
    @State private var selected: Verse?

    var body: some View {
        List {
            if loading {
                ProgressView().tint(Brand.gold).frame(maxWidth: .infinity).listRowBackground(Brand.navy)
            } else if verses.isEmpty {
                Text("No verses yet — open a verse and tap the bookmark to add it here.")
                    .font(.subheadline).foregroundStyle(Brand.creamDim).listRowBackground(Brand.navy)
            } else {
                ForEach(verses) { verse in
                    Button { selected = verse } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verse.reference).font(.subheadline.weight(.semibold)).foregroundStyle(Brand.gold)
                            Text(verse.text).font(.system(.footnote, design: .serif))
                                .foregroundStyle(Brand.cream).lineLimit(2)
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Brand.navy)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationTitle(collection.name)
        .navigationBarTitleDisplayMode(.inline)
        .brandBackground()
        .task { await load() }
        .sheet(item: $selected) { verse in
            VerseDetailView(verse: verse)
                .presentationDetents([.fraction(0.6), .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Brand.navy)
        }
    }

    private func load() async {
        let ids = await CollectionService.verseIDs(in: collection.id)
        verses = ids.compactMap { BibleStore.shared.verse(id: $0) }
        loading = false
    }
}
