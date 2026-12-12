import SwiftUI

enum Layout {
    /// Widest the lists and cards get. On iPad the window can be much wider,
    /// but longer lines get tiring to read, so content centers beyond this.
    static let readableWidth: CGFloat = 760

    /// Narrower column for Focus mode's large centered text.
    static let focusWidth: CGFloat = 640
}

extension View {
    /// Fills the available width up to `maxWidth`, centered in anything wider.
    func readableWidth(_ maxWidth: CGFloat = Layout.readableWidth) -> some View {
        frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }

    /// Shifts a view sitting in the window's top-leading corner so the iPad
    /// window controls (the red/yellow/green buttons) don't cover it. Does
    /// nothing when there are no window controls, like on iPhone.
    @ViewBuilder
    func clearOfWindowControls() -> some View {
        if #available(iOS 26.0, *) {
            containerCornerOffset(.leading)
        } else {
            self
        }
    }
}
