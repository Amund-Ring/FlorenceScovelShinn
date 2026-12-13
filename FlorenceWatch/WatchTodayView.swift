import SwiftUI

/// Today's three quotes, one per page. Scroll with the Digital Crown.
struct WatchTodayView: View {
    @Environment(WatchModel.self) private var model

    var body: some View {
        NavigationStack {
            TabView {
                ForEach(model.todayQuotes) { quote in
                    QuotePage(quote: quote)
                }
            }
            .tabViewStyle(.verticalPage)
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }
}

private struct QuotePage: View {
    @Environment(WatchModel.self) private var model
    let quote: Quote

    var body: some View {
        let palette = CategoryColors.palette(for: quote.category)
        let favorite = model.isFavorite(quote.id)

        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    Text(quote.category.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(palette.accent.opacity(0.2), in: Capsule())
                    Spacer()
                    Button {
                        model.toggleFavorite(quote.id)
                    } label: {
                        Image(systemName: favorite ? "heart.fill" : "heart")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(favorite ? palette.accent : .secondary)
                            .contentTransition(.symbolEffect(.replace))
                            .frame(width: 34, height: 34)
                            .background(.white.opacity(0.08), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(favorite ? "Remove from Saved" : "Save")
                    // Keep clear of the page indicator on the trailing edge.
                    .padding(.trailing, 8)
                }

                Rectangle()
                    .fill(palette.accent)
                    .frame(width: 28, height: 3)
                    .clipShape(Capsule())

                Text(quote.quote)
                    .font(.system(size: 17, design: .serif))
                    .lineSpacing(2)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(quote.bookTitle)
                    .font(.system(size: 12))
                    .italic()
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // The screen corners are very round: inset the text so the first
            // and last lines aren't clipped, and leave room to scroll the
            // last line up past the bottom corners.
            .padding(.horizontal, 10)
            .padding(.bottom, 28)
        }
        // Pure black, so the display blends into the bezel (and OLED
        // pixels stay off); the category colour lives in the label, bar and heart.
        .containerBackground(.black, for: .tabView)
    }
}
