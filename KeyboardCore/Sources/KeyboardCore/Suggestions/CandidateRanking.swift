import Foundation

/// Orders candidates by frequency and by how well they follow the previous word.
public nonisolated enum CandidateRanking {
    /// Completions of the typed letters, in the case shape of the typed word.
    public static func completions(typed: String, candidates: [Candidate], locale: Locale) -> [String] {
        let ordered = typed.count >= RankingTuning.ownWordsLeadFromLetters
            ? sorted(candidates.filter(\.isUserWord)) + sorted(candidates.filter { !$0.isUserWord })
            : sorted(candidates)
        let shaped = shapeAndDeduplicate(ordered, typed: typed, locale: locale)
        return Array(capOwnWords(shaped).prefix(RankingTuning.completionLimit).map(\.word))
    }

    /// Likely next words. Own words count only when the list knows the pair.
    public static func predictions(candidates: [Candidate]) -> [String] {
        let usable = candidates.filter { !$0.isUserWord || $0.pairScore != nil }
        var seen: Set<String> = []
        let unique = sorted(usable).filter { seen.insert($0.word).inserted }
        return Array(capOwnWords(unique).prefix(RankingTuning.completionLimit).map(\.word))
    }

    /// Replacements for a finished word: its completions, then close own words, then spell-checker guesses.
    public static func corrections(
        typed: String,
        completions: [String],
        userWords: [Candidate],
        guesses: [Candidate],
        locale: Locale
    ) -> [String] {
        let folded = Folding.fold(typed, locale: locale)
        // Short words allow one wrong letter, longer ones two.
        let limit = folded.count <= 3 ? 1 : 2
        let close = userWords.filter {
            EditDistance.between(folded, Folding.fold($0.word, locale: locale)) <= limit
        }
        let rest = shapeAndDeduplicate(sorted(close) + sorted(guesses), typed: typed, locale: locale)
        var seen: Set<String> = [typed]
        return (completions + rest.map(\.word)).filter { seen.insert($0).inserted }
    }
}

private nonisolated extension CandidateRanking {
    static func score(_ candidate: Candidate) -> Double {
        var score = Double(candidate.frequency ?? 0) + RankingTuning.pairWeight * Double(candidate.pairScore ?? 0)
        if candidate.isUserWord, candidate.frequency == nil { score += Double(RankingTuning.unknownOwnWordBonus) }
        return score
    }

    /// Best score first, then the shorter word, then the input order.
    static func sorted(_ candidates: [Candidate]) -> [Candidate] {
        candidates.enumerated()
            .sorted { lhs, rhs in
                let (left, right) = (score(lhs.element), score(rhs.element))
                if left != right { return left > right }
                if lhs.element.word.count != rhs.element.word.count {
                    return lhs.element.word.count < rhs.element.word.count
                }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    /// Case-shapes the words, then drops repeats, the typed word itself and multi-word guesses.
    static func shapeAndDeduplicate(_ candidates: [Candidate], typed: String, locale: Locale) -> [Candidate] {
        var seen: Set<String> = [typed]
        return candidates.compactMap { candidate in
            var shaped = candidate
            shaped.word = CaseMatching.apply(
                shapeOf: typed, to: candidate.word, isUserWord: candidate.isUserWord, locale: locale
            )
            let isUsable = !shaped.word.contains(where: \.isWhitespace)
            return isUsable && seen.insert(shaped.word).inserted ? shaped : nil
        }
    }

    /// Keeps own words from taking every slot: the best other word moves into the last slot.
    static func capOwnWords(_ ordered: [Candidate]) -> [Candidate] {
        let slots = ordered.prefix(RankingTuning.barSlots)
        guard slots.filter(\.isUserWord).count > RankingTuning.maxOwnWordsInBar,
              let other = ordered.indices.first(where: { !ordered[$0].isUserWord })
        else { return ordered }
        var result = ordered
        let moved = result.remove(at: other)
        result.insert(moved, at: RankingTuning.barSlots - 1)
        return result
    }
}
