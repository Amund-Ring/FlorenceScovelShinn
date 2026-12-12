import SwiftUI

/// Full-screen swipeable quote viewer. Accessible from Today (3 slots)
/// and Saved (filtered favorites). Loops infinitely; tap dots / chevrons /
/// screen halves or swipe sideways to navigate. Pull down to dismiss.
struct FocusMode: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass

    /// Snapshot of the quotes this view was opened with. Callers like Saved
    /// pass a live list that shrinks when a quote is unfavorited; reading that
    /// directly let `idx` point past the end and crashed. The snapshot keeps
    /// the card on screen (heart off) so it can be re-favorited.
    @State private var quotes: [Quote]
    @State private var idx: Int

    /// Lookup if a quote id is currently favorited. Recomputed every render
    /// so the heart icon stays in sync with SwiftData.
    var isFavorite: (String) -> Bool = { _ in false }
    var onToggleFavorite: (String) -> Void = { _ in }

    init(
        quotes: [Quote],
        idx: Int,
        isFavorite: @escaping (String) -> Bool = { _ in false },
        onToggleFavorite: @escaping (String) -> Void = { _ in }
    ) {
        _quotes = State(initialValue: quotes)
        _idx = State(initialValue: quotes.indices.contains(idx) ? idx : 0)
        self.isFavorite = isFavorite
        self.onToggleFavorite = onToggleFavorite
    }

    @State private var dragOffset: CGFloat = 0
    @State private var transitioning: Bool = false
    /// Vertical pull-down distance for the swipe-to-dismiss gesture.
    @State private var dismissOffset: CGFloat = 0
    /// Locked once a drag starts so a swipe is either horizontal (change card)
    /// or vertical (dismiss), never both.
    @State private var dragAxis: Axis?

    private var current: Quote { quotes[idx] }
    private var palette: CategoryPalette { CategoryColors.palette(for: current.category) }

    private var background: Color {
        colorScheme == .dark ? AppTheme.nightCard : palette.background
    }

    /// Match the PWA's scaling: longer quotes get smaller text. Wide windows
    /// (iPad) scale everything up so it doesn't look lost on the big screen.
    private var quoteFontSize: CGFloat {
        let len = current.quote.count
        let base: CGFloat
        if len > 220 { base = 17.5 }
        else if len > 150 { base = 18.5 }
        else if len > 100 { base = 20.5 }
        else { base = 21 }
        return sizeClass == .regular ? base * 1.35 : base
    }

    /// 0 at rest → 1 once the pull-down reaches the dismiss threshold.
    private var dismissProgress: CGFloat {
        min(max(dismissOffset / 300, 0), 1)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Corners round off while being pulled down, like a card lifting away.
                RoundedRectangle(cornerRadius: dismissOffset > 0 ? 40 : 0, style: .continuous)
                    .fill(background)
                    .ignoresSafeArea()
                VStack(spacing: 0) {
                    topBar
                    Spacer(minLength: 0)
                    content
                    Spacer(minLength: 0)
                    bottomBar
                }
            }
            .contentShape(Rectangle())
            // Tap the left edge zone for the previous card, right edge zone for
            // the next. Taps in the middle do nothing. Buttons and page dots
            // handle their own taps first.
            .onTapGesture { location in
                let edgeZone = geo.size.width * 0.25
                if location.x < edgeZone {
                    go(to: idx - 1)
                } else if location.x > geo.size.width - edgeZone {
                    go(to: idx + 1)
                }
            }
        }
        .scaleEffect(1 - dismissProgress * 0.08)
        .offset(y: dismissOffset)
        .presentationBackground(.clear)
        .animation(.easeInOut(duration: 0.30), value: current.id)
        .gesture(swipeGesture)
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            iconButton(systemImage: "xmark") { dismiss() }
                .clearOfWindowControls()
            Spacer()
            iconButton(
                systemImage: isFavorite(current.id) ? "heart.fill" : "heart",
                tint: isFavorite(current.id) ? heartAccent : nil,
                borderTint: isFavorite(current.id) ? heartAccent : nil,
                fillTint: isFavorite(current.id) ? heartAccent.opacity(colorScheme == .dark ? 0.14 : 0.10) : nil,
                symbolEffectValue: isFavorite(current.id)
            ) {
                onToggleFavorite(current.id)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }

    private var heartAccent: Color { Color(red: 0.78, green: 0.40, blue: 0.40) }

    // MARK: - Center content

    private var content: some View {
        VStack(spacing: 40) {
            Text(current.category.rawValue.uppercased())
                .font(AppFont.sans(15, weight: .semibold))
                .tracking(4)
                .foregroundStyle((colorScheme == .dark ? palette.accent : palette.text).opacity(0.6))

//            Text("\u{201C}\(current.quote)\u{201D}")
            Text(current.quote)
                .font(AppFont.serif(quoteFontSize))
                .lineSpacing(quoteFontSize * 0.45)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
//                .multilineTextAlignment(.leading)
            
//            Text("\(quoteFontSize, specifier: "%.1f")pt")
//                .font(.system(size: 11, weight: .medium).monospacedDigit())
//                .foregroundStyle(.secondary)

            VStack(spacing: 5) {
                Text(current.bookTitle)
                    .font(AppFont.sans(16))
                    .italic()
                    .foregroundStyle(.secondary)
                Text(current.chapterTitle)
                    .font(AppFont.sans(15.5))
                    .italic()
                    .foregroundStyle(AppTheme.textMuted(colorScheme))
            }

            if quotes.count > 1, quotes.count < 5 {
                pageDots
                    .padding(.top, 8)
            }
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 24)
        .readableWidth(Layout.focusWidth)
        .opacity(transitioning ? 0 : 1)
        .offset(x: dragOffset * 0.4)
        .id(current.id)
        .transition(.opacity)
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(quotes.indices, id: \.self) { i in
                Capsule()
                    .fill(i == idx ? Color.primary : AppTheme.border(colorScheme))
                    .frame(width: 36, height: 8)
                    .opacity(i == idx ? 1 : 0.5)
                    .contentShape(Capsule())
                    .onTapGesture { go(to: i) }
            }
        }
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack {
            iconButton(systemImage: "chevron.left", size: 40, isPrimary: true) { go(to: idx - 1) }
            Spacer()
            Text("\(idx + 1) / \(quotes.count)")
                .font(AppFont.sans(12, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer()
            iconButton(systemImage: "chevron.right", size: 40, isPrimary: true) { go(to: idx + 1) }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 28)
    }

    // MARK: - Icon button

    @ViewBuilder
    private func iconButton(
        systemImage: String,
        size: CGFloat = 36,
        isPrimary: Bool = false,
        tint: Color? = nil,
        borderTint: Color? = nil,
        fillTint: Color? = nil,
        symbolEffectValue: Bool? = nil,
        action: @escaping () -> Void
    ) -> some View {
        let radius: CGFloat = size > 36 ? 12 : 10
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size * 0.4, weight: .medium))
                .foregroundStyle(tint ?? (isPrimary ? .primary : .secondary))
                .symbolEffect(.bounce, value: symbolEffectValue ?? false)
                .frame(width: size, height: size)
                .background(
                    RoundedRectangle(cornerRadius: radius)
                        .fill(fillTint ?? (colorScheme == .dark
                                           ? AppTheme.nightBg
                                           : Color.white.opacity(0.7)))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(borderTint ?? AppTheme.border(colorScheme), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Navigation

    private func go(to newIdx: Int) {
        guard quotes.count > 1, !transitioning else { return }
        let n = quotes.count
        let wrapped = ((newIdx % n) + n) % n
        guard wrapped != idx else {
            withAnimation(.easeOut(duration: 0.15)) { dragOffset = 0 }
            return
        }
        transitioning = true
        withAnimation(.easeInOut(duration: 0.18)) {
            // Triggers content fade-out via `transitioning`.
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            idx = wrapped
            dragOffset = 0
            withAnimation(.easeInOut(duration: 0.18)) {
                transitioning = false
            }
        }
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                let t = value.translation
                if dragAxis == nil {
                    dragAxis = abs(t.height) > abs(t.width) ? .vertical : .horizontal
                }
                switch dragAxis {
                case .vertical:
                    // Only pulling down dismisses; upward drags rubber-band.
                    dismissOffset = t.height > 0 ? t.height : t.height * 0.1
                default:
                    guard !transitioning else { return }
                    dragOffset = t.width
                }
            }
            .onEnded { value in
                let axis = dragAxis
                dragAxis = nil
                if axis == .vertical {
                    let shouldDismiss = value.translation.height > 120
                        || value.predictedEndTranslation.height > 300
                    if shouldDismiss {
                        dismiss()
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            dismissOffset = 0
                        }
                    }
                    return
                }
                guard !transitioning else { return }
                if abs(value.translation.width) > 60 {
                    if value.translation.width < 0 {
                        go(to: idx + 1)
                    } else {
                        go(to: idx - 1)
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.15)) { dragOffset = 0 }
                }
            }
    }
}
