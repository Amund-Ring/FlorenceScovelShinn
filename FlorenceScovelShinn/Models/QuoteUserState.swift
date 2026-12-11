import Foundation
import SwiftData

/// Per-quote user data, synced to the user's private iCloud database.
///
/// CloudKit rules: no `@Attribute(.unique)` and every property needs a
/// default or must be optional. Because uniqueness isn't enforced, two
/// devices can create a row for the same quote; `QuoteUserStateDeduper`
/// merges those.
@Model
final class QuoteUserState {
    var quoteId: String = ""
    var isFavorite: Bool = false
    var timesShown: Int = 0
    var lastShown: Date?
    var dateAdded: Date?

    init(
        quoteId: String,
        isFavorite: Bool = false,
        timesShown: Int = 0,
        lastShown: Date? = nil,
        dateAdded: Date? = nil
    ) {
        self.quoteId = quoteId
        self.isFavorite = isFavorite
        self.timesShown = timesShown
        self.lastShown = lastShown
        self.dateAdded = dateAdded
    }
}
