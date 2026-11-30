import CoreGraphics

/// Tuned on a real device.
nonisolated struct TouchThresholds: Sendable, Equatable {
    /// A finger that travels farther than this is swiping, not tapping.
    var swipeDistance: CGFloat = 24
}
