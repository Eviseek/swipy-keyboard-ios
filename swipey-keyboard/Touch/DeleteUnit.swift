/// How much one step of a held delete key removes.
nonisolated enum DeleteUnit: Sendable, Equatable {
    case character
    case word
}
