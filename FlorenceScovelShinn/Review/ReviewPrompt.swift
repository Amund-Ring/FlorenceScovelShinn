import Foundation
import Observation

/// Decides when to show Apple's "Enjoying this app?" rating sheet.
///
/// We only ask at a happy moment — right after the user saves a quote — and only
/// once they clearly like the app: used on at least 7 different days and with at
/// least 5 saved quotes. At most once per app version, and never within 120 days
/// of the last ask. iOS adds its own limit (3 times a year) and may skip the sheet.
@MainActor
@Observable
final class ReviewPrompt {
    static let shared = ReviewPrompt()

    /// Bumped when RootView should call `requestReview`.
    private(set) var askToken = 0

    private let defaults = UserDefaults.standard
    private enum Key {
        static let activeDays = "review.activeDays"
        static let lastActiveDay = "review.lastActiveDay"
        static let lastAskedVersion = "review.lastAskedVersion"
        static let lastAskedAt = "review.lastAskedAt"
    }

    static let minActiveDays = 7
    static let minFavorites = 5
    static let minDaysBetweenAsks = 120

    private init() {}

    /// Call when the app comes to the foreground; counts distinct days of use.
    func noteAppActive(now: Date = .now) {
        let day = Int(DailyQuotes.daySeed(now))
        guard defaults.integer(forKey: Key.lastActiveDay) != day else { return }
        defaults.set(day, forKey: Key.lastActiveDay)
        defaults.set(defaults.integer(forKey: Key.activeDays) + 1, forKey: Key.activeDays)
    }

    /// Call right after the user saves (hearts) a quote.
    func noteFavoriteAdded(totalFavorites: Int, now: Date = .now) {
        guard shouldAsk(totalFavorites: totalFavorites, now: now) else { return }
        defaults.set(Self.appVersion, forKey: Key.lastAskedVersion)
        defaults.set(now, forKey: Key.lastAskedAt)
        askToken += 1
    }

    private func shouldAsk(totalFavorites: Int, now: Date) -> Bool {
        guard totalFavorites >= Self.minFavorites,
              defaults.integer(forKey: Key.activeDays) >= Self.minActiveDays,
              defaults.string(forKey: Key.lastAskedVersion) != Self.appVersion
        else { return false }
        if let last = defaults.object(forKey: Key.lastAskedAt) as? Date,
           now.timeIntervalSince(last) < Double(Self.minDaysBetweenAsks) * 86_400 {
            return false
        }
        return true
    }

    private static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }
}
