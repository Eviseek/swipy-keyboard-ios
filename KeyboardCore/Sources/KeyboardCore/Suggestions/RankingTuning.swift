/// The numbers behind the ranking, in one place to tune by trying the keyboard.
nonisolated enum RankingTuning {
    /// From this many typed letters, the user's own words go before the list's.
    static let ownWordsLeadFromLetters = 3
    /// At most this many of the bar's slots go to own words while other candidates exist.
    static let maxOwnWordsInBar = 2
    static let barSlots = 3
    static let completionLimit = 8
    /// A known pair beats a much more common unrelated word.
    static let pairWeight = 1.5
    /// Added to an own word the list doesn't know, so it can show up but doesn't beat `the` after `t`.
    static let unknownOwnWordBonus = 40
    /// Splits offered when swiping down on a word with a skipped space: at most this many.
    static let splitLimit = 2
    /// A half from the word list needs at least this frequency, so rare fragments (`sje`, single letters
    /// used as abbreviations) don't form splits. About 150 occurrences in the corpora.
    static let splitMinFrequency = 40
    /// One-typo words offered when swiping down: at most this many.
    static let closeWordLimit = 3
    /// Only typed words with at least this many letters get one-typo words.
    static let closeWordMinLetters = 3
    /// A one-typo word needs at least this frequency, so rare words don't crowd out the likely ones.
    static let closeWordMinFrequency = 40
}
