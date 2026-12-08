nonisolated enum ShiftState: Sendable, Equatable {
    case off
    /// Upper case for the next letter, then back to `off`.
    case on
    /// Caps lock: every letter is upper case until shift is tapped again.
    case locked

    var isShifted: Bool { self != .off }
}
