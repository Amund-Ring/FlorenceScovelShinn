import SwiftUI

// MARK: - Window width

private struct WindowWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    /// Full width of the app's window, safe areas included. Set by RootView.
    /// Lists use it to find the window's centre line, which on iPhone Duo
    /// is where the hinge is.
    var windowWidth: CGFloat {
        get { self[WindowWidthKey.self] }
        set { self[WindowWidthKey.self] = newValue }
    }
}

// MARK: - Column split

/// Widths for a two-column list. The gap between the columns sits on the
/// window's centre line, so on an open iPhone Duo each column stays on its
/// own half of the screen and nothing runs across the fold. The right column
/// is narrower there because the tab bar rail takes space on the right. On
/// iPad, where the tabs are at the top, the centre split gives equal columns.
struct ColumnSplit: Equatable {
    let left: CGFloat
    let right: CGFloat
    let gap: CGFloat

    static let minColumnWidth: CGFloat = 320
    static let gap: CGFloat = 32
    /// Narrowest list that gets two columns. Keeps iPad mini in portrait
    /// (about 710pt) at one column; the open iPhone Duo (about 833pt) and
    /// an 11-inch iPad in portrait (about 786pt) get two.
    static let minTwoColumnWidth: CGFloat = 740

    /// Returns nil when the list should stay a single column.
    /// - Parameters:
    ///   - container: the list content's frame in window coordinates.
    ///   - windowWidth: the window's full width.
    static func make(container: CGRect, windowWidth: CGFloat) -> ColumnSplit? {
        let width = container.width
        guard width >= minTwoColumnWidth else { return nil }

        // Prefer the window's centre line (the hinge on iPhone Duo).
        if windowWidth > 0 {
            let centre = windowWidth / 2 - container.minX
            let left = centre - gap / 2
            let right = width - centre - gap / 2
            if left >= minColumnWidth, right >= minColumnWidth {
                return ColumnSplit(left: left, right: right, gap: gap)
            }
        }

        // Otherwise split the list's own width evenly.
        let half = (width - gap) / 2
        return ColumnSplit(left: half, right: half, gap: gap)
    }
}

// MARK: - Rows

/// Lays quotes out one per row, or two per row when `split` is set.
/// In two-column mode each pair shares a row, top aligned, so the reading
/// order stays left-then-right, then down.
struct QuoteRows<Row: View>: View {
    let quotes: [Quote]
    let split: ColumnSplit?
    /// Builds a row. The Bool is `isLast`: true hides the row's own divider.
    @ViewBuilder let row: (Quote, Bool) -> Row

    private struct Pair: Identifiable {
        let left: Quote
        let right: Quote?
        let isLast: Bool
        var id: String { "pair-\(left.id)" }
    }

    private var pairs: [Pair] {
        stride(from: 0, to: quotes.count, by: 2).map { start in
            Pair(
                left: quotes[start],
                right: start + 1 < quotes.count ? quotes[start + 1] : nil,
                isLast: start + 2 >= quotes.count
            )
        }
    }

    var body: some View {
        if let split {
            ForEach(pairs) { pair in
                VStack(spacing: 0) {
                    HStack(alignment: .top, spacing: split.gap) {
                        // fixedSize keeps a short card at its own height,
                        // so its colour bar doesn't stretch to match the
                        // taller card beside it.
                        row(pair.left, true)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(width: split.left)
                        Group {
                            if let right = pair.right {
                                row(right, true)
                                    .fixedSize(horizontal: false, vertical: true)
                            } else {
                                Color.clear.frame(height: 1)
                            }
                        }
                        .frame(width: split.right)
                    }

                    // One rule per column, at the same height, so the gap on
                    // the centre line stays clear. (A bare Divider would draw
                    // vertically inside an HStack.)
                    if !pair.isLast {
                        HStack(spacing: split.gap) {
                            rule.frame(width: split.left)
                            rule.frame(width: split.right)
                        }
                    }
                }
            }
        } else {
            ForEach(Array(quotes.enumerated()), id: \.element.id) { idx, quote in
                row(quote, idx == quotes.count - 1)
            }
        }
    }

    private var rule: some View {
        VStack(spacing: 0) { Divider().opacity(0.6) }
    }
}

extension View {
    /// Reports this view's frame in window coordinates, for `ColumnSplit`.
    func reportWindowFrame(_ frame: Binding<CGRect>) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
            frame.wrappedValue = $0
        }
    }
}
