import Foundation
import Observation
import WatchConnectivity
import os

/// Today quotes and favourites on the watch.
///
/// The phone is the source of truth: it sends its Today slots and favourite
/// IDs as the application context. Hearts tapped here are applied locally at
/// once, sent to the phone, and remembered as "pending" until the phone's
/// context agrees, so an older context arriving late can't undo them.
/// Everything is cached in UserDefaults so the app works with the phone away.
@MainActor
@Observable
final class WatchModel: NSObject {
    let store = QuoteStore()

    private(set) var todayIds: [String] = []
    private(set) var favoriteIds: Set<String> = []
    /// True once the phone has sent its Today set at least once.
    private(set) var hasSynced = false

    private var syncedFavorites: Set<String> = []
    private var pending: [String: PendingFavorite] = [:]

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let log = Logger(subsystem: "com.amundring.florencescovelshinn.watchkitapp", category: "sync")

    private struct PendingFavorite: Codable {
        var isFavorite: Bool
        var changedAt: Date
    }

    private enum Key {
        static let todayStateJSON = "todayStateJSON"
        static let syncedFavorites = "syncedFavoriteIds"
        static let pending = "pendingFavorites"
    }

    override init() {
        super.init()
        loadCache()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    var todayQuotes: [Quote] {
        let synced = todayIds.compactMap { store.quote(id: $0) }
        return synced.isEmpty ? DailyQuotes.dailySet(from: store.quotes) : synced
    }

    func isFavorite(_ id: String) -> Bool { favoriteIds.contains(id) }

    func toggleFavorite(_ id: String) {
        let value = !favoriteIds.contains(id)
        let now = Date()
        pending[id] = PendingFavorite(isFavorite: value, changedAt: now)
        recomputeFavorites()
        saveCache()
        send(id: id, isFavorite: value, at: now)
    }

    // MARK: - Sync

    private func send(id: String, isFavorite: Bool, at date: Date) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        let payload: [String: Any] = [
            WatchSyncKeys.favoriteId: id,
            WatchSyncKeys.isFavorite: isFavorite,
            WatchSyncKeys.changedAt: date,
        ]
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil) { error in
                // Not delivered now: queue it so it arrives later.
                WCSession.default.transferUserInfo(payload)
            }
        } else {
            session.transferUserInfo(payload)
        }
    }

    /// Re-sends hearts the phone hasn't confirmed yet (e.g. tapped before
    /// the session was activated).
    private func resendPending() {
        for (id, p) in pending { send(id: id, isFavorite: p.isFavorite, at: p.changedAt) }
    }

    private func apply(context: [String: Any]) {
        if let json = context[WatchSyncKeys.todayStateJSON] as? String {
            let ids = Self.decodeSlots(json)
            if !ids.isEmpty {
                defaults.set(json, forKey: Key.todayStateJSON)
                todayIds = ids
                hasSynced = true
            }
        }
        if let ids = context[WatchSyncKeys.favoriteIds] as? [String] {
            syncedFavorites = Set(ids)
            // The phone has caught up with these taps; stop overriding it.
            // Very old unconfirmed taps are dropped rather than kept forever.
            let cutoff = Date().addingTimeInterval(-24 * 60 * 60)
            pending = pending.filter { id, p in
                syncedFavorites.contains(id) != p.isFavorite && p.changedAt > cutoff
            }
            recomputeFavorites()
        }
        saveCache()
    }

    private func recomputeFavorites() {
        var result = syncedFavorites
        for (id, p) in pending {
            if p.isFavorite { result.insert(id) } else { result.remove(id) }
        }
        favoriteIds = result
    }

    private static func decodeSlots(_ json: String) -> [String] {
        guard let data = json.data(using: .utf8),
              let state = try? JSONDecoder().decode(TodayState.self, from: data) else { return [] }
        return state.slots.map(\.id)
    }

    // MARK: - Cache

    private func loadCache() {
        if let json = defaults.string(forKey: Key.todayStateJSON) {
            todayIds = Self.decodeSlots(json)
            hasSynced = !todayIds.isEmpty
        }
        syncedFavorites = Set(defaults.stringArray(forKey: Key.syncedFavorites) ?? [])
        if let data = defaults.data(forKey: Key.pending),
           let decoded = try? JSONDecoder().decode([String: PendingFavorite].self, from: data) {
            pending = decoded
        }
        recomputeFavorites()
    }

    private func saveCache() {
        defaults.set(Array(syncedFavorites).sorted(), forKey: Key.syncedFavorites)
        if let data = try? JSONEncoder().encode(pending) {
            defaults.set(data, forKey: Key.pending)
        }
    }
}

extension WatchModel: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let context = session.receivedApplicationContext
        let ids = context[WatchSyncKeys.favoriteIds] as? [String]
        let json = context[WatchSyncKeys.todayStateJSON] as? String
        Task { @MainActor in
            var c: [String: Any] = [:]
            if let ids { c[WatchSyncKeys.favoriteIds] = ids }
            if let json { c[WatchSyncKeys.todayStateJSON] = json }
            if !c.isEmpty { self.apply(context: c) }
            self.resendPending()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let ids = applicationContext[WatchSyncKeys.favoriteIds] as? [String]
        let json = applicationContext[WatchSyncKeys.todayStateJSON] as? String
        Task { @MainActor in
            var c: [String: Any] = [:]
            if let ids { c[WatchSyncKeys.favoriteIds] = ids }
            if let json { c[WatchSyncKeys.todayStateJSON] = json }
            self.apply(context: c)
        }
    }
}
