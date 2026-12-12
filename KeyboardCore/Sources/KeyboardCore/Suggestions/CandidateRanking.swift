import Foundation

/// Orders candidates by frequency and by how well they follow the previous word.
public nonisolated enum CandidateRanking {
    /// Completions of the typed letters, in the case shape of the typed word.
    /// Words that fit the typed letters best lead (`tri` → `tři`), even ahead of saved words;
    /// within each part, saved words lead from `ownWordsLeadFromLetters` letters.
    public static func completions(typed: String, candidates: [Candidate], locale: Locale) -> [String] {
        rankedCompletions(typed: typed, candidates: candidates, locale: locale).map(\.word)
    }

    /// The same completions as `completions(typed:candidates:locale:)`, still carrying their scores,
    /// so `corrections(…)` can weigh them against close words.
    public static func rankedCompletions(typed: String, candidates: [Candidate], locale: Locale) -> [Candidate] {
        let (fitting, others) = partitionByTypedAccents(candidates, typed: typed, locale: locale)
        let ordered = ownWordsFirst(fitting, typed: typed) + ownWordsFirst(others, typed: typed)
        let shaped = shapeAndDeduplicate(ordered, typed: typed, locale: locale)
        return Array(capOwnWords(shaped).prefix(RankingTuning.completionLimit))
    }

    /// Likely next words. Own words count only when the list knows the pair.
    public static func predictions(candidates: [Candidate]) -> [String] {
        let usable = candidates.filter { !$0.isUserWord || $0.pairScore != nil }
        var seen: Set<String> = []
        let unique = sorted(usable).filter { seen.insert(Folding.caseKey($0.word)).inserted }
        return Array(capOwnWords(unique).prefix(RankingTuning.completionLimit).map(\.word))
    }

    /// Replacements for a finished word: the typed letters with accents added, then the other completions and
    /// one-typo words mixed by score, then close own words, then spell-checker guesses;
    /// word splits go first for an unknown word, last for a known one.
    public static func corrections( // swiftlint:disable:this function_parameter_count
        typed: String,
        completions: [Candidate],
        userWords: [Candidate],
        guesses: [Candidate],
        splits: [String],
        closeWords: [Candidate],
        typedIsKnown: Bool,
        locale: Locale
    ) -> [String] {
        let folded = Folding.fold(typed, locale: locale)
        // Short words allow one wrong letter, longer ones two.
        let limit = folded.count <= 3 ? 1 : 2
        let close = userWords.filter {
            EditDistance.between(folded, Folding.fold($0.word, locale: locale)) <= limit
        }
        let rest = shapeAndDeduplicate(sorted(close) + sorted(guesses), typed: typed, locale: locale)
        var seen: Set<String> = [Folding.caseKey(typed)]
        let restWords = rest.map(\.word)
        // The typed letters with accents added (`mas` → `máš`) lead whatever their score: a skipped accent
        // is the likeliest fix, and a common one-typo word (`má`) would otherwise beat it.
        let isAccentFix = { (candidate: Candidate) in Folding.fold(candidate.word, locale: locale) == folded }
        let accentFixes = completions.filter(isAccentFix)
        let typos = (accentFixes + mergedByScore(completions.filter { !isAccentFix($0) }, closeWords)).map(\.word)
        let ordered = typedIsKnown ? typos + restWords + splits : splits + typos + restWords
        return ordered.filter { seen.insert(Folding.caseKey($0)).inserted }
    }
}

nonisolated extension CandidateRanking {
    /// Frequency plus the weighted pair score, minus the typo's cost. Shared with `CloseWords`,
    /// so close words and completions compare fairly.
    static func score(_ candidate: Candidate) -> Double {
        var score = Double(candidate.frequency ?? 0) + RankingTuning.pairWeight * Double(candidate.pairScore ?? 0)
            - Double(candidate.typoCost)
        if candidate.isUserWord, candidate.frequency == nil { score += Double(RankingTuning.unknownOwnWordBonus) }
        return score
    }
}

private nonisolated extension CandidateRanking {
    /// Best score first. Equal scores keep the input order (so the spell checker's order survives),
    /// except that saved words among them go shorter first, in the places saved words already hold.
    static func sorted(_ candidates: [Candidate]) -> [Candidate] {
        let byScore = candidates.enumerated()
            .sorted { lhs, rhs in
                let (left, right) = (score(lhs.element), score(rhs.element))
                return left != right ? left > right : lhs.offset < rhs.offset
            }
            .map(\.element)
        var result: [Candidate] = []
        var start = 0
        while start < byScore.count {
            let end = byScore[start...].firstIndex { score($0) != score(byScore[start]) } ?? byScore.count
            result += shortestOwnWordsFirst(Array(byScore[start ..< end]))
            start = end
        }
        return result
    }

    /// Interleaves two lists by score, keeping each list's own order (like merge sort's merge step).
    /// A common one-typo word (`how`) then beats a rare completion (`Hoerner`), while a common completion
    /// (`example`) still beats a rarer one-typo word (`exam`). The first list wins ties.
    static func mergedByScore(_ first: [Candidate], _ second: [Candidate]) -> [Candidate] {
        var result: [Candidate] = []
        var (left, right) = (first[...], second[...])
        while let next = left.first, let other = right.first {
            if score(next) >= score(other) {
                result.append(left.removeFirst())
            } else {
                result.append(right.removeFirst())
            }
        }
        return result + left + right
    }

    /// Saved words swap among their own places only; other words stay where they are.
    static func shortestOwnWordsFirst(_ run: [Candidate]) -> [Candidate] {
        var own = run.filter(\.isUserWord).enumerated()
            .sorted { ($0.element.word.count, $0.offset) < ($1.element.word.count, $1.offset) }
            .map(\.element)
            .makeIterator()
        return run.map { $0.isUserWord ? (own.next() ?? $0) : $0 }
    }

    /// Best score first; from `ownWordsLeadFromLetters` typed letters, saved words before list words.
    static func ownWordsFirst(_ candidates: [Candidate], typed: String) -> [Candidate] {
        guard typed.count >= RankingTuning.ownWordsLeadFromLetters else { return sorted(candidates) }
        return sorted(candidates.filter(\.isUserWord)) + sorted(candidates.filter { !$0.isUserWord })
    }

    /// Splits off the words that fit the typed letters best:
    /// - typed with diacritics (`ně`): words that start with exactly those letters;
    /// - typed without (`mas`): words that are the typed word once accents are added (`máš`),
    ///   since the user most likely skipped the accents rather than stopped mid-word.
    /// Nothing is dropped and each part keeps its order.
    static func partitionByTypedAccents(
        _ candidates: [Candidate], typed: String, locale: Locale
    ) -> (fitting: [Candidate], others: [Candidate]) {
        let fits: (Candidate) -> Bool
        if Folding.hasDiacritics(typed, locale: locale) {
            let prefix = Folding.caseKey(typed)
            fits = { Folding.caseKey($0.word).hasPrefix(prefix) }
        } else {
            let whole = Folding.fold(typed, locale: locale)
            fits = { Folding.fold($0.word, locale: locale) == whole }
        }
        return (candidates.filter(fits), candidates.filter { !fits($0) })
    }

    /// Case-shapes the words, then drops repeats (ignoring case, not accents), the typed word itself
    /// and multi-word guesses.
    static func shapeAndDeduplicate(_ candidates: [Candidate], typed: String, locale: Locale) -> [Candidate] {
        var seen: Set<String> = [Folding.caseKey(typed)]
        return candidates.compactMap { candidate in
            var shaped = candidate
            shaped.word = CaseMatching.apply(
                shapeOf: typed, to: candidate.word, isUserWord: candidate.isUserWord, locale: locale
            )
            let isUsable = !shaped.word.contains(where: \.isWhitespace)
            return isUsable && seen.insert(Folding.caseKey(shaped.word)).inserted ? shaped : nil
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
