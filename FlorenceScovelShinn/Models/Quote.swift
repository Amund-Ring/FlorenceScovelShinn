import Foundation

struct Quote: Decodable, Identifiable, Hashable {
    let id: String
    let quote: String
    let bookTitle: String
    let chapterTitle: String
    let category: QuoteCategory
    /// `quote` folded by `normalizeForSearch`, computed once at load so
    /// search doesn't re-normalize the whole corpus on every keystroke.
    let searchText: String

    enum CodingKeys: String, CodingKey {
        case id
        case quote
        case bookTitle = "book_title"
        case chapterTitle = "chapter_title"
        case category
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        quote = try c.decode(String.self, forKey: .quote)
        bookTitle = try c.decode(String.self, forKey: .bookTitle)
        chapterTitle = try c.decode(String.self, forKey: .chapterTitle)
        category = try c.decode(QuoteCategory.self, forKey: .category)
        searchText = normalizeForSearch(quote)
    }

    var book: Book? { Book(rawValue: bookTitle) }
}

struct QuotesFile: Decodable {
    let quotes: [Quote]
}
