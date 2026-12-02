import SwiftUI

extension View {
    /// Turns off the blur iOS 26 draws over content at a scroll view's edges,
    /// which would fade the first row in a view as small as the keyboard.
    @ViewBuilder func plainScrollEdges() -> some View {
        if #available(iOS 26, *) {
            scrollEdgeEffectHidden(true, for: .all)
        } else {
            self
        }
    }
}
