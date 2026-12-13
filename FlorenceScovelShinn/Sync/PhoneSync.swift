import Foundation
import SwiftData
import WatchConnectivity
import os

/// Keeps the Apple Watch app in step with the phone.
///
/// Sends the current Today slots and favourite IDs as the WatchConnectivity
/// application context (only the latest matters), and applies heart taps
/// coming back from the watch to SwiftData, which then syncs via iCloud.
@MainActor
final class PhoneSync: NSObject {
    static let shared = PhoneSync()

    private var container: ModelContainer?
    private let log = Logger(subsystem: "com.amundring.florencescovelshinn", category: "watch-sync")

    func start(container: ModelContainer) {
        self.container = container
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// Pushes Today + favourites to the watch. Cheap; call on any change.
    func pushCurrentState() {
        guard WCSession.isSupported(),
              WCSession.default.activationState == .activated,
              WCSession.default.isPaired,
              WCSession.default.isWatchAppInstalled,
              let context = container?.mainContext else { return }

        let favorites = (try? context.fetch(
            FetchDescriptor<QuoteUserState>(predicate: #Predicate { $0.isFavorite })
        )) ?? []
        let today = UserDefaults.standard.string(forKey: "todayStateJSON") ?? ""

        do {
            try WCSession.default.updateApplicationContext([
                WatchSyncKeys.todayStateJSON: today,
                WatchSyncKeys.favoriteIds: Array(Set(favorites.map(\.quoteId))).sorted(),
                WatchSyncKeys.sentAt: Date(),
            ])
        } catch {
            log.error("updateApplicationContext failed: \(error, privacy: .public)")
        }
    }

    /// Sets (not toggles) a favourite from the watch.
    private func applyFavorite(id: String, isFavorite: Bool) {
        guard let context = container?.mainContext else { return }
        let rows = (try? context.fetch(
            FetchDescriptor<QuoteUserState>(predicate: #Predicate { $0.quoteId == id })
        )) ?? []
        if rows.isEmpty {
            context.insert(QuoteUserState(quoteId: id, isFavorite: isFavorite,
                                          dateAdded: isFavorite ? Date() : nil))
        } else {
            for row in rows {
                row.isFavorite = isFavorite
                if isFavorite, row.dateAdded == nil { row.dateAdded = Date() }
            }
        }
        try? context.save()
        pushCurrentState()
    }

    private nonisolated func handleIncoming(_ payload: [String: Any]) {
        guard let id = payload[WatchSyncKeys.favoriteId] as? String,
              let value = payload[WatchSyncKeys.isFavorite] as? Bool else { return }
        Task { @MainActor in self.applyFavorite(id: id, isFavorite: value) }
    }
}

extension PhoneSync: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.pushCurrentState() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // The user switched watches; start talking to the new one.
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in self.pushCurrentState() }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handleIncoming(message)
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        handleIncoming(message)
        replyHandler([:])
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        handleIncoming(userInfo)
    }
}
