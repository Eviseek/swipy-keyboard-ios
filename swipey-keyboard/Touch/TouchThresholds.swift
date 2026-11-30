import Foundation

/// Tuned on a real device.
nonisolated struct TouchThresholds: Sendable, Equatable {
    /// A finger that travels farther than this is swiping, not tapping.
    var swipeDistance: CGFloat = 24
    /// How long a still finger waits before it counts as a long press.
    var longPressDelay: Duration = .milliseconds(400)
    /// Finger travel on the space bar that moves the cursor by one character.
    var pointsPerCharacter: CGFloat = 9
}
