import KeyboardCore

nonisolated enum TouchEvent: Sendable, Equatable {
    case tap(KeySpec)
}
