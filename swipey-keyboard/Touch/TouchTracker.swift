import CoreGraphics
import Foundation

/// Follows every finger on the keyboard, one classifier each, and runs their timers.
final class TouchTracker {
    private var fingers: [SurfaceTouch.ID: Finger] = [:]
    private let thresholds = TouchThresholds()

    /// No finger is down.
    var isIdle: Bool { fingers.isEmpty }

    /// The key under each finger still down. A key that fired early because another finger
    /// landed is gone from here; a held delete stays for the whole repeat.
    var pressedKeys: [PlacedKey] { fingers.values.compactMap(\.classifier.startKey) }

    /// A new finger is landing, so keys still being pressed fire now. Call it before `began` and build
    /// the geometry in between: a key that fires can turn shift off or switch the layer.
    func interruptOthers(send: (TouchEvent) -> Void) {
        for id in fingers.keys {
            interrupt(id, send: send)
        }
    }

    func began(_ id: SurfaceTouch.ID, at point: CGPoint, geometry: KeyboardGeometry, send: @escaping (TouchEvent) -> Void) {
        var finger = Finger(classifier: TouchClassifier(thresholds: thresholds), location: point)
        finger.classifier.began(at: point, geometry: geometry)
        fingers[id] = finger
        startHoldTimer(for: id, send: send)
    }

    func moved(_ id: SurfaceTouch.ID, to point: CGPoint, send: (TouchEvent) -> Void) {
        guard var finger = fingers[id] else { return }
        finger.location = point
        let event = finger.classifier.moved(to: point)
        fingers[id] = finger
        if let event { send(event) }
    }

    func ended(_ id: SurfaceTouch.ID, at point: CGPoint, send: (TouchEvent) -> Void) {
        guard var finger = fingers.removeValue(forKey: id) else { return }
        finger.timer?.cancel()
        if let event = finger.classifier.ended(at: point) { send(event) }
    }

    /// The system took the touch away.
    func cancel(_ id: SurfaceTouch.ID) {
        fingers.removeValue(forKey: id)?.timer?.cancel()
    }

    /// A new finger came down while this one is still on the glass.
    private func interrupt(_ id: SurfaceTouch.ID, send: (TouchEvent) -> Void) {
        guard var finger = fingers[id] else { return }
        let event = finger.classifier.anotherTouchBegan()
        if finger.classifier.isTracking {
            fingers[id] = finger
        } else {
            finger.timer?.cancel()
            fingers[id] = nil
        }
        if let event { send(event) }
    }

    private func startHoldTimer(for id: SurfaceTouch.ID, send: @escaping (TouchEvent) -> Void) {
        guard let delay = fingers[id]?.classifier.holdDelay else { return }
        fingers[id]?.timer = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self, let event = holdDelayPassed(for: id) else { return }
            send(event)
            if case .repeatDelete = event { await repeatDelete(send: send) }
        }
    }

    private func holdDelayPassed(for id: SurfaceTouch.ID) -> TouchEvent? {
        guard var finger = fingers[id] else { return nil }
        let event = finger.classifier.holdDelayPassed(at: finger.location)
        fingers[id] = finger
        return event
    }

    /// Runs inside the hold timer until the finger lifts, which cancels the task.
    private func repeatDelete(send: (TouchEvent) -> Void) async {
        var deleted = 1 // The first character went when the delay passed.
        while !Task.isCancelled {
            let unit: DeleteUnit = deleted >= thresholds.charactersBeforeWordDelete ? .word : .character
            try? await Task.sleep(for: unit == .word ? thresholds.wordDeleteInterval : thresholds.characterDeleteInterval)
            guard !Task.isCancelled else { return }
            send(.repeatDelete(unit))
            deleted += 1
        }
    }
}

private extension TouchTracker {
    struct Finger {
        var classifier: TouchClassifier
        var location: CGPoint
        var timer: Task<Void, Never>?
    }
}
