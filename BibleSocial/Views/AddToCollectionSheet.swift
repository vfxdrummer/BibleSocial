import SwiftUI

/// Save a verse into a collection — your private ones, or the current group's (per the active lens).
struct AddToCollectionSheet: View {
    let verse: Verse
    @Environment(\.dismiss) private var dismiss
    @State private var lens = AppLens.shared

    @State private var collections: [Collection] = []
    @State private var newName = ""
    @State private var loading = true
    @State private var note: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(lens.selection.isGroup
                         ? "Saving to \(lens.selection.title) (shared with the group)"
                         : "Saving to your private collections")
                        .font(.caption).foregroundStyle(Brand.creamDim)
                        .listRowBackground(Brand.navy)
                }

                Section("New collection") {
                    HStack {
                        TextField("Name", text: $newName).foregroundStyle(Brand.cream)
                        Button("Create & add") { Task { await createAndAdd() } }
                            .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                            .tint(Brand.gold)
                    }
                    .listRowBackground(Brand.navyElevated)
                }

                Section("Add to") {
                    if loading {
                        ProgressView().tint(Brand.gold).listRowBackground(Brand.navy)
                    } else if collections.isEmpty {
                        Text("No collections yet — create one above.")
                            .font(.subheadline).foregroundStyle(Brand.creamDim).listRowBackground(Brand.navy)
                    } else {
                        ForEach(collections) { collection in
                            Button { Task { await add(to: collection) } } label: {
                                Label(collection.name, systemImage: "bookmark").foregroundStyle(Brand.cream)
                            }
                            .listRowBackground(Brand.navy)
                        }
                    }
                }

                if let note {
                    Section { Text(note).font(.footnote).foregroundStyle(Brand.gold).listRowBackground(Brand.navy) }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Brand.navy.ignoresSafeArea())
            .navigationTitle("Add to collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() }.tint(Brand.gold) }
            }
            .task { await load() }
        }
    }

    private func load() async {
        collections = await CollectionService.collections()
        loading = false
    }

    private func add(to collection: Collection) async {
        await CollectionService.add(verseID: verse.id, to: collection.id)
        dismiss()
    }

    private func createAndAdd() async {
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard let collection = await CollectionService.create(name: name) else {
            note = "Couldn't create — try again."; return
        }
        await CollectionService.add(verseID: verse.id, to: collection.id)
        dismiss()
    }
}
