import SwiftUI

enum Layout {
    /// Column for Focus mode's large centered text. Lists and cards use the
    /// full window width; users can make the window narrower on iPad.
    static let focusWidth: CGFloat = 640
}

extension View {
    /// Fills the available width up to `maxWidth`, centered in anything wider.
    func readableWidth(_ maxWidth: CGFloat) -> some View {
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
