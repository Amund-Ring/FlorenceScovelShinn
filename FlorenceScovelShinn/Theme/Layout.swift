import SwiftUI

enum Layout {
    /// Column for Focus mode's large centered text.
    static let focusWidth: CGFloat = 640

    /// Widest the Today cards get; wider windows centre them. A little wider
    /// than Focus mode because the cards carry padding and buttons. Library
    /// and Saved use the width with two columns instead (see ColumnSplit).
    static let cardWidth: CGFloat = 720
}

extension View {
    /// Fills the available width up to `maxWidth`, centered in anything wider.
    func readableWidth(_ maxWidth: CGFloat) -> some View {
        frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }

    /// Shifts a view sitting in the window's top-leading corner so it is
    /// clear of the iPad window controls (the red/yellow/green buttons) and
    /// of a strongly rounded screen corner, as on iPhone Duo. Does nothing
    /// on a regular iPhone.
    func clearOfWindowControls() -> some View {
        modifier(ClearOfTopLeadingCorner())
    }
}

private struct ClearOfTopLeadingCorner: ViewModifier {
    @Environment(\.screenCornerClearance) private var cornerClearance

    func body(content: Content) -> some View {
        let padded = content.padding(.leading, cornerClearance)
        if #available(iOS 26.0, *) {
            padded.containerCornerOffset(.leading)
        } else {
            padded
        }
    }
}

private struct ScreenCornerClearanceKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    /// Extra leading space for content in the top-leading corner. Non-zero
    /// when nothing sits above the content (no top safe area) but the status
    /// bar sits beside it, as on both iPhone Duo screens: the content then
    /// runs right into the screen's rounded corner. Set by RootView.
    var screenCornerClearance: CGFloat {
        get { self[ScreenCornerClearanceKey.self] }
        set { self[ScreenCornerClearanceKey.self] = newValue }
    }
}

extension Layout {
    static let screenCornerClearance: CGFloat = 14

    static func screenCornerClearance(for insets: EdgeInsets) -> CGFloat {
        let statusBarBeside = insets.leading > 0 || insets.trailing > 0
        return insets.top == 0 && statusBarBeside ? screenCornerClearance : 0
    }
}
