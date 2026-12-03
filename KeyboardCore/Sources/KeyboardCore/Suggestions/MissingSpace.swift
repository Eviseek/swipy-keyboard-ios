import Foundation

/// Finds the ways a word with a skipped space splits into two known words (`dnesje` → `dnes je`).
public nonisolated enum MissingSpace {
    /// One half of a split: how to show it and how common it is.
    private struct Half {
        let display: String
        let frequency: Int
    }

    private struct Split {
        let position: Int
        let left: String
        let right: String
        let score: Double
    }

    /// The best `RankingTuning.splitLimit` splits, best first, as `"left right"` in the list's display
    /// form (which brings the accents back), shaped like the typed word's case.
    public static func splits(of word: String, list: WordList?, ownWords: [String], locale: Locale) -> [String] {
        let characters = Array(word)
        guard characters.count >= 2 else { return [] }
        let ownByFold = Dictionary(
            ownWords.map { (Folding.fold($0, locale: locale), $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let found = (1 ..< characters.count).compactMap { position -> Split? in
            guard characters[position - 1].isLetter, characters[position].isLetter,
                  let left = half(String(characters[..<position]), list: list, ownByFold: ownByFold, locale: locale),
                  let right = half(String(characters[position...]), list: list, ownByFold: ownByFold, locale: locale)
            else { return nil }
            let pair = list?.pairScore(previous: .word(left.display), word: right.display) ?? 0
            let score = Double(left.frequency + right.frequency) + RankingTuning.pairWeight * Double(pair)
            return Split(position: position, left: left.display, right: right.display, score: score)
        }
        let ordered = found.sorted { $0.score != $1.score ? $0.score > $1.score : $0.position < $1.position }
        var seen: Set<String> = []
        return ordered
            .map { "\($0.left) \($0.right)" }
            .filter { seen.insert(Folding.caseKey($0)).inserted }
            .prefix(RankingTuning.splitLimit)
            .map { CaseMatching.apply(shapeOf: word, to: $0, isUserWord: false, locale: locale) }
    }

    private static func half(
        _ text: String, list: WordList?, ownByFold: [String: String], locale: Locale
    ) -> Half? {
        let folded = Folding.fold(text, locale: locale)
        if let list, listAllows(folded, locale: locale),
           let best = bestRecord(for: text, folded: folded, list: list) {
            return Half(display: best.word, frequency: best.frequency)
        }
        // A saved word bypasses the frequency floor and the one-letter set on purpose: the user saved it.
        if let own = ownByFold[folded] {
            return Half(display: own, frequency: RankingTuning.unknownOwnWordBonus)
        }
        return nil
    }

    /// A one-letter half from the list must be a real word of the language, not a stray letter.
    private static func listAllows(_ folded: String, locale: Locale) -> Bool {
        guard folded.count == 1 else { return true }
        let language = locale.language.languageCode?.identifier ?? ""
        return RankingTuning.oneLetterWords[language]?.contains(folded) ?? false
    }

    /// The most frequent record folding like `text` (`mas` finds `máš`). A typed accent wins if it passes the floor.
    private static func bestRecord(for text: String, folded: String, list: WordList) -> ScoredWord? {
        let common = list.words(matchingFolded: folded)
            .filter { $0.frequency >= RankingTuning.splitMinFrequency }
        if Folding.caseKey(text) != folded,
           let exact = common.first(where: { Folding.caseKey($0.word) == Folding.caseKey(text) }) {
            return exact
        }
        return common.max { $0.frequency < $1.frequency }
    }
}
