import Foundation

/// Finds common list words exactly one typo away from a typed word (`dovre` → `dobre` → `dobře`).
/// Words are compared without accents and case, so a word that differs only in accents is not a typo.
/// Each word carries the cost of its typo (`RankingTuning`), so a likely slip (`hoe` → `how`, `e` is next to `w`)
/// beats a more common word behind an unlikely one (`he`, an extra letter).
public nonisolated enum CloseWords {
    private static let alphabet = Array("abcdefghijklmnopqrstuvwxyz")

    /// The best `RankingTuning.closeWordLimit` words, best first, shaped like the typed word's case.
    /// They keep their frequency, pair score and typo cost, so they can be ranked against completions.
    public static func find(
        near word: String, list: WordList?, previous: PreviousWord, language: Language
    ) -> [Candidate] {
        let locale = language.locale
        let folded = Folding.fold(word, locale: locale)
        guard let list,
              (RankingTuning.closeWordMinLetters ... RankingTuning.closeWordMaxLetters).contains(folded.count)
        else { return [] }
        let found = variants(of: folded, neighbors: KeyNeighbors.neighbors(for: language))
            .flatMap { variant, cost in
                list.words(matchingFolded: variant)
                    .filter { $0.frequency >= RankingTuning.closeWordMinFrequency }
                    .map { scored in
                        Candidate(
                            word: scored.word,
                            frequency: scored.frequency,
                            pairScore: list.pairScore(previous: previous, word: scored.word),
                            typoCost: cost
                        )
                    }
            }
        return best(found, typed: word, locale: locale)
    }

    /// Best score first, one entry per word, capped and shaped like the typed word's case.
    private static func best(_ found: [Candidate], typed: String, locale: Locale) -> [Candidate] {
        let score = CandidateRanking.score
        let ordered = found.sorted { score($0) != score($1) ? score($0) > score($1) : $0.word < $1.word }
        var seen: Set<String> = []
        return ordered
            .filter { seen.insert(Folding.caseKey($0.word)).inserted }
            .prefix(RankingTuning.closeWordLimit)
            .map { candidate in
                var shaped = candidate
                shaped.word = CaseMatching.apply(shapeOf: typed, to: candidate.word, isUserWord: false, locale: locale)
                return shaped
            }
    }

    /// Every string one deletion, substitution, insertion or neighbour swap away, without `folded` itself,
    /// with the cost of the cheapest typo that leads to it.
    private static func variants(of folded: String, neighbors: [Character: Set<Character>]) -> [String: Int] {
        let characters = Array(folded)
        let edits = deletionsAndSwaps(of: characters, neighbors: neighbors)
            + substitutions(of: characters, neighbors: neighbors)
            + insertions(into: characters)
        var result: [String: Int] = [:]
        for (variant, cost) in edits {
            let key = String(variant)
            result[key] = min(result[key] ?? .max, cost)
        }
        result[folded] = nil
        return result
    }

    /// One letter removed (the user typed one too many), or two neighbours swapped.
    private static func deletionsAndSwaps(
        of characters: [Character], neighbors: [Character: Set<Character>]
    ) -> [(variant: [Character], cost: Int)] {
        characters.indices.flatMap { index in
            var deleted = characters
            deleted.remove(at: index)
            let cost = extraLetterCost(at: index, in: characters, neighbors: neighbors)
            var edits = [(variant: deleted, cost: cost)]
            if index + 1 < characters.count {
                var swapped = characters
                swapped.swapAt(index, index + 1)
                edits.append((variant: swapped, cost: RankingTuning.swappedLettersCost))
            }
            return edits
        }
    }

    /// What the letter at `index` costs as one too many: cheapest when it repeats the letter before or after it,
    /// dearer when it only touches that letter's key (likely brushed by the same finger), dearest otherwise.
    private static func extraLetterCost(
        at index: Int, in characters: [Character], neighbors: [Character: Set<Character>]
    ) -> Int {
        let letter = characters[index]
        let adjacent = [index - 1, index + 1].filter(characters.indices.contains).map { characters[$0] }
        if adjacent.contains(letter) { return RankingTuning.repeatedLetterCost }
        let isBrushed = adjacent.contains { neighbors[$0]?.contains(letter) ?? false }
        return isBrushed ? RankingTuning.extraNearLetterCost : RankingTuning.extraLetterCost
    }

    /// One letter replaced: cheap when the typed key is next to the replacement, expensive otherwise.
    private static func substitutions(
        of characters: [Character], neighbors: [Character: Set<Character>]
    ) -> [(variant: [Character], cost: Int)] {
        characters.indices.flatMap { index in
            alphabet.map { letter in
                var replaced = characters
                replaced[index] = letter
                let isNeighbor = neighbors[characters[index]]?.contains(letter) ?? false
                return (variant: replaced, cost: isNeighbor ? RankingTuning.neighborKeyCost : RankingTuning.farKeyCost)
            }
        }
    }

    /// One letter added (the user left it out).
    private static func insertions(into characters: [Character]) -> [(variant: [Character], cost: Int)] {
        (0 ... characters.count).flatMap { index in
            alphabet.map { letter in
                var inserted = characters
                inserted.insert(letter, at: index)
                return (variant: inserted, cost: RankingTuning.missedLetterCost)
            }
        }
    }
}
