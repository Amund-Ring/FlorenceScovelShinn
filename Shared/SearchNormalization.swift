import Foundation

/// Folds text so search matches what users mean, not how it was typed:
/// - case and diacritics are ignored
/// - curly quotes/apostrophes (the iOS keyboard default) match straight ones,
///   since quotes.json mixes both styles
/// - "can't" matches "cannot" (Shinn uses both)
/// - runs of whitespace collapse to one space
func normalizeForSearch(_ text: String) -> String {
    var s = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    for (from, to) in [("\u{2019}", "'"), ("\u{2018}", "'"), ("\u{02BC}", "'"),
                       ("\u{201C}", "\""), ("\u{201D}", "\""),
                       ("can't", "cannot"), ("can not", "cannot")] {
        s = s.replacingOccurrences(of: from, with: to)
    }
    return s.split(whereSeparator: \.isWhitespace).joined(separator: " ")
}
