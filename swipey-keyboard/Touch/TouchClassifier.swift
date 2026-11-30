import Foundation
import KeyboardCore

/// The single place that decides what a touch on the keyboard means. It follows one touch
/// from `began` to `ended`.
nonisolated struct TouchClassifier: Sendable {
    var thresholds = TouchThresholds()

    private var touch: Touch?

    var isTracking: Bool { touch != nil }

    mutating func began(at point: CGPoint, geometry: KeyboardGeometry) {
        touch = Touch(start: point, geometry: geometry)
    }

    mutating func moved(to point: CGPoint) -> TouchEvent? {
        guard var current = touch else { return nil }
        defer { touch = current }
        switch current.phase {
        case .pressing:
            if current.travel(to: point) >= thresholds.swipeDistance { current.phase = .swiping }
            return nil
        case .swiping:
            return nil
        case .longPress:
            return .longPressMoved(xPosition: point.x)
        case .cursorDrag(let reported):
            let steps = Int((point.x - current.dragOrigin) / thresholds.pointsPerCharacter)
            current.phase = .cursorDrag(reportedSteps: steps)
            return steps == reported ? nil : .spaceDrag(offsetCharacters: steps - reported)
        }
    }

    /// Called when the finger has stayed down for the long-press delay.
    mutating func longPressDelayPassed(at point: CGPoint) -> TouchEvent? {
        guard var current = touch, current.phase == .pressing, let key = current.startKey else { return nil }
        defer { touch = current }
        if key.spec.role == .space {
            current.phase = .cursorDrag(reportedSteps: 0)
            current.dragOrigin = point.x
            return nil
        }
        // Only character keys have a long press; holding shift or delete is still a tap.
        guard key.spec.typedText != nil, key.spec.role != .returnKey else { return nil }
        current.phase = .longPress
        return .longPressBegan(key.spec)
    }

    /// A key fires only here, so a swipe never types the key it started on.
    mutating func ended(at point: CGPoint) -> TouchEvent? {
        _ = moved(to: point)
        guard let current = touch else { return nil }
        touch = nil
        switch current.phase {
        case .pressing: return current.geometry.key(at: point).map { .tap($0.spec) }
        case .swiping: return swipe(current, to: point)
        case .longPress: return .longPressEnded
        case .cursorDrag: return nil
        }
    }

    mutating func cancel() {
        touch = nil
    }

    private func swipe(_ touch: Touch, to point: CGPoint) -> TouchEvent? {
        let dx = point.x - touch.start.x
        let dy = point.y - touch.start.y
        guard max(abs(dx), abs(dy)) >= thresholds.swipeDistance / 2 else { return nil }
        // Up and down work from any row.
        if abs(dy) > abs(dx) { return dy < 0 ? .swipeUp : .swipeDown }
        if touch.startKey?.spec.role == .space { return dx < 0 ? .spaceSwipeLeft : .spaceSwipeRight }
        // Horizontal text swipes belong to the rows above the bottom one.
        guard !touch.geometry.isInBottomRow(touch.start) else { return nil }
        return dx < 0 ? .swipeLeft : .swipeRight
    }
}

private extension TouchClassifier {
    nonisolated struct Touch: Sendable {
        let start: CGPoint
        let geometry: KeyboardGeometry
        var phase = Phase.pressing
        var dragOrigin: CGFloat = 0

        var startKey: PlacedKey? { geometry.key(at: start) }

        func travel(to point: CGPoint) -> CGFloat {
            hypot(point.x - start.x, point.y - start.y)
        }
    }

    nonisolated enum Phase: Sendable, Equatable {
        case pressing
        case swiping
        case longPress
        case cursorDrag(reportedSteps: Int)
    }
}
