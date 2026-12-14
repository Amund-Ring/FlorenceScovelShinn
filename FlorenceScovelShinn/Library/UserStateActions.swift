import Foundation
import SwiftData

/// Helpers that read and mutate per-quote user state through SwiftData.
/// Centralised so Library, Saved, and any future screen share the same logic.
///
/// Builds a quoteId → state index once on init, so every lookup is O(1).
/// Create one instance per render and reuse it; don't rebuild it per row.
@MainActor
struct UserStateActions {
    let context: ModelContext
    private let byId: [String: QuoteUserState]

    init(context: ModelContext, userStates: [QuoteUserState]) {
        self.context = context
        self.byId = Self.index(userStates)
    }

    /// quoteId → state. Tolerates duplicate rows (keeps the first) instead of trapping.
    static func index(_ userStates: [QuoteUserState]) -> [String: QuoteUserState] {
        Dictionary(userStates.map { ($0.quoteId, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func state(for quoteId: String) -> QuoteUserState? { byId[quoteId] }

    private func findOrCreate(quoteId: String) -> QuoteUserState {
        if let existing = byId[quoteId] {
            return existing
        }
        let new = QuoteUserState(quoteId: quoteId)
        context.insert(new)
        return new
    }

    func toggleFavorite(quoteId: String) {
        let state = findOrCreate(quoteId: quoteId)
        state.isFavorite.toggle()
        if state.isFavorite, state.dateAdded == nil {
            state.dateAdded = Date()
        }
        try? context.save()
        if state.isFavorite {
            let total = (try? context.fetchCount(
                FetchDescriptor<QuoteUserState>(predicate: #Predicate { $0.isFavorite })
            )) ?? 0
            ReviewPrompt.shared.noteFavoriteAdded(totalFavorites: total)
        }
    }

    func isFavorite(quoteId: String) -> Bool {
        byId[quoteId]?.isFavorite ?? false
    }

    func dateAdded(quoteId: String) -> Date? {
        byId[quoteId]?.dateAdded
    }
}
