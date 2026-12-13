import Foundation

/// Dictionary keys shared by the phone and watch WatchConnectivity code.
///
/// Phone → watch (application context, latest wins):
///   todayStateJSON: String  — the phone's `todayStateJSON` @AppStorage value
///   favoriteIds:    [String]
///   sentAt:         Date
///
/// Watch → phone (message when reachable, otherwise queued user info):
///   favoriteId: String, isFavorite: Bool, changedAt: Date
///   An explicit value rather than a toggle, so redelivery is harmless.
nonisolated enum WatchSyncKeys {
    static let todayStateJSON = "todayStateJSON"
    static let favoriteIds = "favoriteIds"
    static let sentAt = "sentAt"

    static let favoriteId = "favoriteId"
    static let isFavorite = "isFavorite"
    static let changedAt = "changedAt"
}
