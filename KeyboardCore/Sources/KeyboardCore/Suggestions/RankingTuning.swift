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
}
