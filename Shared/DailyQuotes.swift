import Foundation

/// Deterministic per-day quote picks, so every device (and the watch
/// complication) agrees on "today" without talking to each other.
enum DailyQuotes {
    /// Three distinct quotes for `date`. Used by the watch before it has ever
    /// synced with the phone.
    static func dailySet(from quotes: [Quote], on date: Date = .now, count: Int = 3) -> [Quote] {
        var rng = SeededGenerator(seed: daySeed(date))
        var pool = quotes
        var picked: [Quote] = []
        while picked.count < count, !pool.isEmpty {
            picked.append(pool.remove(at: Int(rng.next() % UInt64(pool.count))))
        }
        return picked
    }

    /// One quote for `date` whose text is at most `maxLength` characters,
    /// for complications where long quotes would be truncated.
    static func shortQuote(from quotes: [Quote], maxLength: Int, on date: Date = .now, salt: UInt64 = 0) -> Quote? {
        let pool = quotes.filter { $0.quote.count <= maxLength }
        guard !pool.isEmpty else { return quotes.min { $0.quote.count < $1.quote.count } }
        var rng = SeededGenerator(seed: daySeed(date) &+ salt)
        return pool[Int(rng.next() % UInt64(pool.count))]
    }

    /// yyyyMMdd in the user's calendar, e.g. 20261213.
    static func daySeed(_ date: Date) -> UInt64 {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return UInt64((c.year ?? 0) * 10_000 + (c.month ?? 0) * 100 + (c.day ?? 0))
    }
}

/// SplitMix64: tiny, fast and stable across OS versions (unlike
/// `SystemRandomNumberGenerator`, which can't be seeded).
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
