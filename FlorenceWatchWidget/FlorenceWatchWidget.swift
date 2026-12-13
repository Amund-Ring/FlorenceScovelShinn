import SwiftUI
import WidgetKit

/// A short Florence Scovel Shinn quote, new each day, for watch faces and
/// the Smart Stack. Tapping it opens the watch app.
@main
struct FlorenceWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        DailyQuoteWidget()
    }
}

struct DailyQuoteWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DailyQuote", provider: DailyQuoteProvider()) { entry in
            DailyQuoteView(entry: entry)
                .containerBackground(entry.accent.gradient.opacity(0.4), for: .widget)
        }
        .configurationDisplayName("Daily Quote")
        .description("A short affirmation from Florence Scovel Shinn, new each day.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .accessoryCircular, .accessoryCorner])
    }
}

struct DailyQuoteEntry: TimelineEntry {
    let date: Date
    /// Up to ~80 characters, fits three or four lines.
    let rectangular: Quote?
    /// Very short, for the single-line inline family.
    let inline: Quote?

    var accent: Color {
        rectangular.map { CategoryColors.palette(for: $0.category).accent } ?? .gray
    }

    init(date: Date, quotes: [Quote]) {
        self.date = date
        rectangular = DailyQuotes.shortQuote(from: quotes, maxLength: 80, on: date)
        inline = DailyQuotes.shortQuote(from: quotes, maxLength: 34, on: date, salt: 7)
    }
}

struct DailyQuoteProvider: TimelineProvider {
    private static let quotes = QuoteStore().quotes

    func placeholder(in context: Context) -> DailyQuoteEntry {
        DailyQuoteEntry(date: .now, quotes: Self.quotes)
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyQuoteEntry) -> Void) {
        completion(DailyQuoteEntry(date: .now, quotes: Self.quotes))
    }

    /// Today's entry plus one at each of the next few midnights.
    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyQuoteEntry>) -> Void) {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: .now)
        var entries = [DailyQuoteEntry(date: .now, quotes: Self.quotes)]
        for day in 1...3 {
            if let date = calendar.date(byAdding: .day, value: day, to: startOfToday) {
                entries.append(DailyQuoteEntry(date: date, quotes: Self.quotes))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct DailyQuoteView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DailyQuoteEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(entry.inline?.quote ?? "Florence")
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "quote.opening")
                    .font(.system(size: 20, weight: .semibold))
                    .widgetAccentable()
            }
        case .accessoryCorner:
            Image(systemName: "quote.opening")
                .font(.system(size: 20, weight: .semibold))
                .widgetAccentable()
                .widgetLabel(entry.inline?.quote ?? "Florence")
        default:
            rectangular
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let quote = entry.rectangular {
                Text(quote.category.rawValue.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(CategoryColors.palette(for: quote.category).accent)
                    .widgetAccentable()
                Text(quote.quote)
                    .font(.system(size: 15))
                    .fontDesign(.serif)
                    .minimumScaleFactor(0.8)
                    .lineLimit(4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

#Preview(as: .accessoryRectangular) {
    DailyQuoteWidget()
} timeline: {
    DailyQuoteEntry(date: .now, quotes: QuoteStore().quotes)
}
