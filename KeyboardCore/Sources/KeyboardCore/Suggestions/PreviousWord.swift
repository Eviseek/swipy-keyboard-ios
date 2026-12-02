/// What stands before the word being typed.
public nonisolated enum PreviousWord: Sendable, Equatable {
    case sentenceStart
    case word(String)
}
