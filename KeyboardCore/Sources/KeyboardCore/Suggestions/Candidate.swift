/// A word that may be offered, with what is known about it.
public nonisolated struct Candidate: Sendable, Equatable {
    public var word: String
    /// Frequency byte from the word list (0 to 255), nil when the list doesn't know the word.
    public var frequency: Int?
    /// How strongly the previous word points to this one, nil when the pair isn't in the list.
    public var pairScore: Int?
    public var isUserWord: Bool
    /// How unlikely the typo that leads from the typed word to this one is, in frequency points
    /// (see `RankingTuning`). 0 for words that need no typo, such as completions.
    public var typoCost: Int

    public init(
        word: String, frequency: Int? = nil, pairScore: Int? = nil, isUserWord: Bool = false, typoCost: Int = 0
    ) {
        self.word = word
        self.frequency = frequency
        self.pairScore = pairScore
        self.isUserWord = isUserWord
        self.typoCost = typoCost
    }
}
