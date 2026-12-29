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
    /// Only typed words with at least this many letters get one-typo words. Two, so `id` can become `in` or `it`.
    static let closeWordMinLetters = 2
    /// A one-typo word needs at least this frequency, so rare words don't crowd out the likely ones.
    static let closeWordMinFrequency = 40
    /// What each kind of typo costs a one-typo word, in frequency points. Frequency is `8 × ln(count)`
    /// (`scripts/build-wordlist.py`), so 8 points mean "about 2.7 times less likely".
    /// A key next to the intended one (`hoe` → `how`: `e` is next to `w`).
    static let neighborKeyCost = 4
    /// Two neighbouring letters typed in the wrong order (`teh` → `the`).
    static let swappedLettersCost = 4
    /// A letter left out (`hoe` → `home`). Cheap enough that `wich` gives `which` before `with`.
    static let missedLetterCost = 5
    /// A letter typed twice (`hhere` → `here`). As cheap as a missed letter, so `there` doesn't win.
    static let repeatedLetterCost = 5
    /// A letter too many that touches a key typed next to it, like a finger brushing a second key
    /// (`thwe` → `the`). Dearer than a missed letter, so `wat` gives `what` before `at` (`w` is next to `a`).
    static let extraNearLetterCost = 14
    /// A letter too many, far from the keys around it. Rare, so `hoe` is not read as `he` with a stray `o`.
    static let extraLetterCost = 50
    /// A key far from the intended one (`hoe` → `hue`).
    static let farKeyCost = 20
    /// Longest typed word (in letters) that gets one-typo words; longer tokens would make thousands of variants.
    static let closeWordMaxLetters = 20
    /// Real one-letter words per language code, folded. Other one-letter halves from the list are junk.
    static let oneLetterWords: [String: Set<String>] = [
        "cs": ["a", "i", "k", "o", "s", "u", "v", "z"],
        "en": ["a", "i"]
    ]
}
