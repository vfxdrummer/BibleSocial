import Foundation

/// One book of the Bible, its chapters, and each chapter's verses (as plain text).
struct Book: Identifiable {
    let index: Int          // 0-based canonical order (0 = Genesis … 65 = Revelation)
    let abbrev: String      // e.g. "jn"
    let name: String        // e.g. "John"
    let chapters: [[String]]

    var id: Int { index }
    /// Old Testament = first 39 books; New Testament = last 27.
    var isNewTestament: Bool { index >= 39 }
}

/// A single verse plus the identity used to key its reactions/comments across the network.
struct Verse: Identifiable, Hashable {
    let bookIndex: Int
    let chapter: Int        // 1-based
    let number: Int         // 1-based verse number
    let text: String
    /// Stable cross-app identifier, e.g. "jn.3.16". This is what the social layer references.
    let id: String
    /// Human reference, e.g. "John 3:16".
    let reference: String
}

/// Loads the bundled public-domain KJV once and exposes books/verses. The KJV text is public domain
/// (in the U.S.; the U.K. holds a perpetual Crown copyright — revisit translation before any launch).
@MainActor
final class BibleStore {
    static let shared = BibleStore()
    private(set) var books: [Book] = []
    private var booksByAbbrev: [String: Book] = [:]

    private struct RawBook: Decodable {
        let abbrev: String
        let chapters: [[String]]
    }

    private init() { load() }

    private func load() {
        guard let url = Bundle.main.url(forResource: "kjv", withExtension: "json"),
              var data = try? Data(contentsOf: url) else {
            assertionFailure("kjv.json missing from bundle")
            return
        }
        // Strip a leading UTF-8 BOM if present (JSONDecoder rejects it).
        if data.starts(with: [0xEF, 0xBB, 0xBF]) { data.removeFirst(3) }

        guard let raw = try? JSONDecoder().decode([RawBook].self, from: data) else {
            assertionFailure("kjv.json failed to decode")
            return
        }

        books = raw.enumerated().map { index, rawBook in
            let cleaned = rawBook.chapters.map { $0.map(Self.clean) }
            let name = index < Self.names.count ? Self.names[index] : rawBook.abbrev
            return Book(index: index, abbrev: rawBook.abbrev, name: name, chapters: cleaned)
        }
        booksByAbbrev = Dictionary(books.map { ($0.abbrev, $0) }, uniquingKeysWith: { a, _ in a })
    }

    /// Resolve a verse id like "jn.3.16" back to a typed `Verse` (for the trending feed).
    func verse(id: String) -> Verse? {
        let parts = id.split(separator: ".")
        guard parts.count == 3, let book = booksByAbbrev[String(parts[0])],
              let chapter = Int(parts[1]), let number = Int(parts[2]) else { return nil }
        return verses(book: book, chapter: chapter).first { $0.number == number }
    }

    /// The KJV source marks translator-supplied words with { }; drop them for clean reading.
    private static func clean(_ text: String) -> String {
        text.replacingOccurrences(of: "{", with: "")
            .replacingOccurrences(of: "}", with: "")
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespaces)
    }

    /// Build the typed verses for one chapter (1-based chapter number).
    func verses(book: Book, chapter: Int) -> [Verse] {
        guard chapter >= 1, chapter <= book.chapters.count else { return [] }
        return book.chapters[chapter - 1].enumerated().map { i, text in
            let number = i + 1
            return Verse(
                bookIndex: book.index,
                chapter: chapter,
                number: number,
                text: text,
                id: "\(book.abbrev).\(chapter).\(number)",
                reference: "\(book.name) \(chapter):\(number)"
            )
        }
    }

    /// 66-book Protestant canon in KJV order — matches the bundled data's ordering.
    static let names: [String] = [
        "Genesis", "Exodus", "Leviticus", "Numbers", "Deuteronomy", "Joshua", "Judges", "Ruth",
        "1 Samuel", "2 Samuel", "1 Kings", "2 Kings", "1 Chronicles", "2 Chronicles", "Ezra",
        "Nehemiah", "Esther", "Job", "Psalms", "Proverbs", "Ecclesiastes", "Song of Solomon",
        "Isaiah", "Jeremiah", "Lamentations", "Ezekiel", "Daniel", "Hosea", "Joel", "Amos",
        "Obadiah", "Jonah", "Micah", "Nahum", "Habakkuk", "Zephaniah", "Haggai", "Zechariah",
        "Malachi", "Matthew", "Mark", "Luke", "John", "Acts", "Romans", "1 Corinthians",
        "2 Corinthians", "Galatians", "Ephesians", "Philippians", "Colossians", "1 Thessalonians",
        "2 Thessalonians", "1 Timothy", "2 Timothy", "Titus", "Philemon", "Hebrews", "James",
        "1 Peter", "2 Peter", "1 John", "2 John", "3 John", "Jude", "Revelation",
    ]
}
