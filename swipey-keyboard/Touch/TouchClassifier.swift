import Foundation
import KeyboardCore

/// The single place that decides what a touch on the keyboard means. It follows one touch
/// from `began` to `ended`; several fingers get one classifier each.
nonisolated struct TouchClassifier: Sendable {
    var thresholds = TouchThresholds()

    private var touch: Touch?

    var isTracking: Bool { touch != nil }

    /// The key the touch started on, while it is still being followed.
    var startKey: PlacedKey? { touch?.startKey }

    /// How long the finger must stay down before `holdDelayPassed` is due.
    var holdDelay: Duration {
        touch?.startKey?.spec.role == .delete ? thresholds.deleteRepeatDelay : thresholds.longPressDelay
    }

    mutating func began(at point: CGPoint, geometry: KeyboardGeometry) {
        touch = Touch(start: point, geometry: geometry)
    }

    mutating func moved(to point: CGPoint) -> TouchEvent? {
        guard var current = touch else { return nil }
        defer { touch = current }
        switch current.phase {
        case .pressing:
            guard current.travel(to: point) >= thresholds.swipeDistance else { return nil }
            current.phase = .swiping
            return current.geometry.isInBottomRow(current.start) ? nil : .swipeBegan
        case .swiping, .repeatingDelete:
            return nil
        case .longPress:
            return .longPressMoved(xPosition: point.x)
        case .cursorDrag(let reported):
            let steps = Int((point.x - current.dragOrigin) / thresholds.pointsPerCharacter)
            current.phase = .cursorDrag(reportedSteps: steps)
            return steps == reported ? nil : .spaceDrag(offsetCharacters: steps - reported)
        }
    }

    /// Called when the finger has stayed down for `holdDelay`.
    mutating func holdDelayPassed(at point: CGPoint) -> TouchEvent? {
        guard var current = touch, current.phase == .pressing, let key = current.startKey else { return nil }
        defer { touch = current }
        switch key.spec.role {
        case .space:
            current.phase = .cursorDrag(reportedSteps: 0)
            current.dragOrigin = point.x
            return nil
        case .delete:
            current.phase = .repeatingDelete
            return .repeatDelete(.character)
        default:
            // Only character keys have a long press; holding shift is still a tap.
            guard key.spec.typedText != nil, key.spec.role != .returnKey else { return nil }
            current.phase = .longPress
            return .longPressBegan(key.spec)
        }
    }

    /// Another finger came down. With two thumbs the next key usually lands before the
    /// previous one lifts, so a key still being pressed fires now to keep the typed order.
    /// A held delete stops. Afterwards `isTracking` says whether this touch is still alive.
    mutating func anotherTouchBegan() -> TouchEvent? {
        guard let current = touch else { return nil }
        switch current.phase {
        case .pressing:
            touch = nil
            return current.startKey.map { .tap($0.spec) }
        case .repeatingDelete:
            touch = nil
            return nil
        case .swiping, .longPress, .cursorDrag:
            return nil
        }
    }

    /// A key fires only here, so a swipe never types the key it started on.
    /// A flick can be so fast that it is recognised only now; then the swipe's start comes before its result.
    mutating func ended(at point: CGPoint) -> [TouchEvent] {
        // Any other last step, such as a cursor move, is dropped: the finger is already leaving.
        let start = moved(to: point) == .swipeBegan ? TouchEvent.swipeBegan : nil
        return [start, result(at: point)].compactMap(\.self)
    }

    mutating func cancel() {
        touch = nil
    }

    /// What the finished touch does, if anything.
    private mutating func result(at point: CGPoint) -> TouchEvent? {
        guard let current = touch else { return nil }
        touch = nil
        switch current.phase {
        case .pressing: return current.geometry.key(at: point).map { .tap($0.spec) }
        case .swiping: return swipe(current, to: point)
        case .longPress: return .longPressEnded
        // The repeat already deleted; lifting adds nothing.
        case .cursorDrag, .repeatingDelete: return nil
        }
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
        case repeatingDelete
    }
}
