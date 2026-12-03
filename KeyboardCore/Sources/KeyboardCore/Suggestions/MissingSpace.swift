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
        if let scored = list?.word(text), scored.frequency >= RankingTuning.splitMinFrequency {
            return Half(display: scored.word, frequency: scored.frequency)
        }
        if let own = ownByFold[Folding.fold(text, locale: locale)] {
            return Half(display: own, frequency: RankingTuning.unknownOwnWordBonus)
        }
        return nil
    }
}
