import Foundation
import SwiftData

/// Merges duplicate `QuoteUserState` rows that share a `quoteId`.
///
/// Duplicates happen when two devices touch the same quote before iCloud
/// has synced, since CloudKit can't enforce uniqueness. Runs at launch and
/// whenever remote changes arrive.
@MainActor
enum QuoteUserStateDeduper {
    static func run(in context: ModelContext) {
        guard let all = try? context.fetch(FetchDescriptor<QuoteUserState>()) else { return }

        var didChange = false
        for (_, rows) in Dictionary(grouping: all, by: \.quoteId) where rows.count > 1 {
            let keeper = rows[0]
            let favoritedDates = rows.filter(\.isFavorite).compactMap(\.dateAdded)

            keeper.isFavorite = rows.contains(where: \.isFavorite)
            keeper.dateAdded = favoritedDates.min() ?? rows.compactMap(\.dateAdded).min()
            keeper.timesShown = rows.map(\.timesShown).max() ?? 0
            keeper.lastShown = rows.compactMap(\.lastShown).max()

            for duplicate in rows.dropFirst() {
                context.delete(duplicate)
            }
            didChange = true
        }

        if didChange {
            try? context.save()
        }
    }
}
