import Foundation

/// Tuned on a real device.
nonisolated struct TouchThresholds: Sendable, Equatable {
    /// A finger that travels farther than this is swiping, not tapping.
    var swipeDistance: CGFloat = 24
    /// How long a still finger waits before it counts as a long press.
    var longPressDelay: Duration = .milliseconds(400)
    /// Finger travel on the space bar that moves the cursor by one character.
    var pointsPerCharacter: CGFloat = 9
    /// A second tap on shift within this time of the first turns on caps lock, as on the system keyboard.
    var shiftDoubleTapWindow: Duration = .milliseconds(300)

    // Holding delete follows the system keyboard: a pause, characters, then whole words.
    /// How long delete is held before it starts repeating.
    var deleteRepeatDelay: Duration = .milliseconds(500)
    var characterDeleteInterval: Duration = .milliseconds(100)
    /// Characters deleted one by one before the repeat switches to whole words.
    var charactersBeforeWordDelete = 20
    var wordDeleteInterval: Duration = .milliseconds(250)
}
