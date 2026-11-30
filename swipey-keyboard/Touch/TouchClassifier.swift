import Foundation
import KeyboardCore

/// The single place that decides what a touch on the keyboard means.
nonisolated struct TouchClassifier: Sendable {
    var thresholds = TouchThresholds()

    /// Called when the finger lifts. A swipe never types the key it started on.
    func event(start: CGPoint, end: CGPoint, geometry: KeyboardGeometry) -> TouchEvent? {
        let distance = hypot(end.x - start.x, end.y - start.y)
        guard distance < thresholds.swipeDistance else { return nil }
        // A tap types the key under the lifting finger, like the system keyboard.
        return geometry.key(at: end).map { .tap($0.spec) }
    }
}
