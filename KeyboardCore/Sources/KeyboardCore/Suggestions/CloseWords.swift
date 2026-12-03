import Foundation

/// Finds common list words exactly one typo away from a typed word (`dovre` → `dobre` → `dobře`).
/// Words are compared without accents and case, so a word that differs only in accents is not a typo.
public nonisolated enum CloseWords {
    private static let alphabet = Array("abcdefghijklmnopqrstuvwxyz")

    /// The best `RankingTuning.closeWordLimit` words, best first, shaped like the typed word's case.
    public static func find(near word: String, list: WordList?, previous: PreviousWord, locale: Locale) -> [String] {
        let folded = Folding.fold(word, locale: locale)
        guard let list,
              (RankingTuning.closeWordMinLetters ... RankingTuning.closeWordMaxLetters).contains(folded.count)
        else { return [] }
        let found = variants(of: folded)
            .flatMap { list.words(matchingFolded: $0) }
            .filter { $0.frequency >= RankingTuning.closeWordMinFrequency }
            .map { scored in
                let pair = list.pairScore(previous: previous, word: scored.word) ?? 0
                return (word: scored.word, score: Double(scored.frequency) + RankingTuning.pairWeight * Double(pair))
            }
        let ordered = found.sorted { $0.score != $1.score ? $0.score > $1.score : $0.word < $1.word }
        var seen: Set<String> = []
        return ordered
            .map(\.word)
            .filter { seen.insert(Folding.caseKey($0)).inserted }
            .prefix(RankingTuning.closeWordLimit)
            .map { CaseMatching.apply(shapeOf: word, to: $0, isUserWord: false, locale: locale) }
    }

    /// Every string one deletion, substitution, insertion or neighbour swap away, without `folded` itself.
    private static func variants(of folded: String) -> Set<String> {
        let characters = Array(folded)
        var result: Set<String> = []
        for index in characters.indices {
            var deleted = characters
            deleted.remove(at: index)
            result.insert(String(deleted))
            for letter in alphabet {
                var replaced = characters
                replaced[index] = letter
                result.insert(String(replaced))
            }
            if index + 1 < characters.count {
                var swapped = characters
                swapped.swapAt(index, index + 1)
                result.insert(String(swapped))
            }
        }
        for index in 0 ... characters.count {
            for letter in alphabet {
                var inserted = characters
                inserted.insert(letter, at: index)
                result.insert(String(inserted))
            }
        }
        result.remove(folded)
        return result
    }
}
