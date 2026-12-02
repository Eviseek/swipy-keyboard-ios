import Foundation

/// Merges the user's words with the spell checker's.
public nonisolated enum CandidateRanking {
    public static func corrections(
        for word: String,
        userWords: [String],
        guesses: [String],
        locale: Locale
    ) -> [String] {
        let typed = fold(word, locale)
        // Short words allow one wrong letter, longer ones two.
        let limit = typed.count <= 3 ? 1 : 2
        let own = userWords
            .map { (word: $0, distance: EditDistance.between(typed, fold($0, locale))) }
            .filter { $0.distance <= limit }
            .sorted { ($0.distance, $0.word) < ($1.distance, $1.word) }
            .map(\.word)
        return merge(own, guesses, replacing: word, locale: locale)
    }

    public static func completions(
        for partialWord: String,
        userWords: [String],
        completions: [String],
        locale: Locale
    ) -> [String] {
        let typed = fold(partialWord, locale)
        let own = userWords.filter { fold($0, locale).hasPrefix(typed) }.sorted()
        return merge(own, completions, replacing: partialWord, locale: locale)
    }

    /// Case-shapes both lists, then drops repeats, the typed word itself and multi-word guesses.
    private static func merge(
        _ userWords: [String],
        _ others: [String],
        replacing typed: String,
        locale: Locale
    ) -> [String] {
        let shaped = userWords.map { CaseMatching.apply(shapeOf: typed, to: $0, isUserWord: true, locale: locale) }
            + others.map { CaseMatching.apply(shapeOf: typed, to: $0, isUserWord: false, locale: locale) }
        var seen: Set<String> = [typed]
        return shaped.filter { !$0.contains(where: \.isWhitespace) && seen.insert($0).inserted }
    }

    /// Ignores case and diacritics, so `pritel` finds `přítel`.
    private static func fold(_ word: String, _ locale: Locale) -> String {
        word.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: locale)
    }
}
