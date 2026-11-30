import CoreGraphics
import Foundation

/// Feeds the gesture into the classifier and runs the long-press timer.
final class TouchTracker {
    private var classifier = TouchClassifier()
    private var longPressTimer: Task<Void, Never>?
    private var location = CGPoint.zero

    func changed(start: CGPoint, location: CGPoint, geometry: KeyboardGeometry, send: @escaping (TouchEvent) -> Void) {
        self.location = location
        if !classifier.isTracking {
            classifier.began(at: start, geometry: geometry)
            startLongPressTimer(send: send)
        }
        if let event = classifier.moved(to: location) { send(event) }
    }

    func ended(location: CGPoint, send: (TouchEvent) -> Void) {
        longPressTimer?.cancel()
        if let event = classifier.ended(at: location) { send(event) }
    }

    /// The system took the touch away.
    func cancel() {
        longPressTimer?.cancel()
        classifier.cancel()
    }

    private func startLongPressTimer(send: @escaping (TouchEvent) -> Void) {
        longPressTimer?.cancel()
        let delay = classifier.thresholds.longPressDelay
        longPressTimer = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self else { return }
            if let event = classifier.longPressDelayPassed(at: location) { send(event) }
        }
    }
}
