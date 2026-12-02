/// A word from the list with its frequency byte (0 to 255).
public nonisolated struct ScoredWord: Sendable, Equatable {
    public let word: String
    public let frequency: Int

    public init(word: String, frequency: Int) {
        self.word = word
        self.frequency = frequency
    }
}
