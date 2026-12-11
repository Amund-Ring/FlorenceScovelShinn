import Foundation
import SwiftData
import SwiftUI

/// Owns Today-slot logic. Persists slots as JSON in @AppStorage and
/// reads/writes per-quote usage (timesShown, lastShown) through SwiftData.
@MainActor
struct TodayController {
    let store: QuoteStore
    let context: ModelContext
    private let byId: [String: QuoteUserState]
    /// Usage map for the weighted picker, built once per controller.
    private let usage: [String: (timesShown: Int, lastShown: Date?)]

    init(store: QuoteStore, context: ModelContext, userStates: [QuoteUserState]) {
        self.store = store
        self.context = context
        self.byId = UserStateActions.index(userStates)
        self.usage = byId.mapValues { ($0.timesShown, $0.lastShown) }
    }

    private func userState(for quoteId: String) -> QuoteUserState {
        if let existing = byId[quoteId] {
            return existing
        }
        let new = QuoteUserState(quoteId: quoteId)
        context.insert(new)
        return new
    }

    private func recordShown(_ quoteId: String) {
        let state = userState(for: quoteId)
        state.timesShown += 1
        state.lastShown = Date()
    }

    /// Initial pick of 3 quotes if state is empty.
    func bootstrapIfNeeded(_ state: inout TodayState) {
        guard state.slots.isEmpty else { return }
        var picked: Set<String> = []
        var slots: [TodaySlot] = []
        for _ in 0..<3 {
            guard let q = store.pickQuote(excluding: picked, usage: usage) else { break }
            picked.insert(q.id)
            slots.append(TodaySlot(id: q.id, locked: false))
            recordShown(q.id)
        }
        state.slots = slots
        try? context.save()
    }

    /// Replaces slots whose quote no longer exists in quotes.json (removed or
    /// de-duplicated in an update). Without this they'd silently vanish, and a
    /// locked one could never be refreshed. Returns true if anything changed.
    func replaceMissing(_ state: inout TodayState) -> Bool {
        let missing = state.slots.indices.filter { store.quote(id: state.slots[$0].id) == nil }
        guard !missing.isEmpty else { return false }
        var exclude = Set(state.slots.map(\.id))
        for i in missing {
            guard let q = store.pickQuote(excluding: exclude, usage: usage) else { continue }
            state.slots[i] = TodaySlot(id: q.id, locked: false)
            exclude.insert(q.id)
            recordShown(q.id)
        }
        try? context.save()
        return true
    }

    func toggleLock(_ state: inout TodayState, at index: Int) {
        guard state.slots.indices.contains(index) else { return }
        state.slots[index].locked.toggle()
    }

    func refreshSlot(_ state: inout TodayState, at index: Int) {
        guard state.slots.indices.contains(index) else { return }
        let exclude = Set(state.slots.enumerated().compactMap { $0.offset == index ? nil : $0.element.id })
        guard let q = store.pickQuote(excluding: exclude, usage: usage) else { return }
        state.slots[index].id = q.id
        recordShown(q.id)
        try? context.save()
    }

    func refreshAll(_ state: inout TodayState) {
        let lockedIds = Set(state.slots.filter(\.locked).map(\.id))
        var alreadyPicked: Set<String> = []
        for i in state.slots.indices where !state.slots[i].locked {
            let exclude = lockedIds.union(alreadyPicked)
            guard let q = store.pickQuote(excluding: exclude, usage: usage) else { continue }
            state.slots[i].id = q.id
            alreadyPicked.insert(q.id)
            recordShown(q.id)
        }
        try? context.save()
    }
}
