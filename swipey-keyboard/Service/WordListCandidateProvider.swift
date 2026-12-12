import KeyboardCore
import UIKit

/// The bundled word lists, the user's own words and the system spell checker, ranked together.
/// A missing or unreadable list is not an error: the spell checker alone still answers.
final class WordListCandidateProvider: CandidateProvider {
    private static let listLimit = 50
    /// The spell checker is only asked when the list has fewer completions than this.
    private static let minListCompletions = 3

    private let userDictionary: UserDictionaryStorage
    private let checker = UITextChecker()
    private var userWords: [Language: [String]] = [:]
    /// Both loads and failures are cached (`nil` = failed), so a bad file isn't retried on every keystroke.
    private var lists: [Language: WordList?] = [:]

    init(userDictionary: UserDictionaryStorage) {
        self.userDictionary = userDictionary
    }

    func completions(for partialWord: String, after previous: PreviousWord, language: Language) -> [String] {
        let candidates = completionCandidates(for: partialWord, after: previous, language: language)
        return CandidateRanking.completions(typed: partialWord, candidates: candidates, locale: language.locale)
    }

    func predictions(after previous: PreviousWord, language: Language) -> [String] {
        guard let list = wordList(language) else { return [] }
        let followers = list.followers(of: previous)
        let ownFolded = Set(words(language).map { Folding.fold($0, locale: language.locale) })
        let candidates = followers.map {
            Candidate(
                word: $0.word.word,
                frequency: $0.word.frequency,
                pairScore: $0.pairScore,
                isUserWord: ownFolded.contains(Folding.fold($0.word.word, locale: language.locale))
            )
        }
        return CandidateRanking.predictions(candidates: candidates)
    }

    func candidates(for word: String, after previous: PreviousWord, language: Language) -> [String] {
        let list = wordList(language)
        let guesses = checker.guesses(
            forWordRange: Self.range(of: word),
            in: word,
            language: language.locale.identifier
        )
        let own = words(language)
        let foldedWord = Folding.fold(word, locale: language.locale)
        let typedIsKnown = list?.frequency(of: word) != nil
            || own.contains { Folding.fold($0, locale: language.locale) == foldedWord }
        let completions = CandidateRanking.rankedCompletions(
            typed: word,
            candidates: completionCandidates(for: word, after: previous, language: language),
            locale: language.locale
        )
        return CandidateRanking.corrections(
            typed: word,
            completions: completions,
            userWords: own.map { ownCandidate($0, list: list, previous: previous) },
            guesses: (guesses ?? []).map { known($0, list: list, previous: previous) },
            splits: MissingSpace.splits(of: word, list: list, ownWords: own, locale: language.locale),
            closeWords: CloseWords.find(near: word, list: list, previous: previous, locale: language.locale),
            typedIsKnown: typedIsKnown,
            locale: language.locale
        )
    }

    func reload() {
        userWords = [:]
    }
}

private extension WordListCandidateProvider {
    /// Every word that could finish `partialWord`: list words, own words, and the spell checker's
    /// completions when the list has few. Unranked; `CandidateRanking` orders them.
    func completionCandidates(for partialWord: String, after previous: PreviousWord, language: Language) -> [Candidate] {
        let list = wordList(language)
        let typed = Folding.fold(partialWord, locale: language.locale)
        let fromList = list?.completions(prefix: partialWord, limit: Self.listLimit) ?? []
        var candidates = fromList.map { candidate($0, list: list, previous: previous) }
        let own = words(language).filter { Folding.fold($0, locale: language.locale).hasPrefix(typed) }
        candidates += own.map { ownCandidate($0, list: list, previous: previous) }
        if fromList.count < Self.minListCompletions {
            let system = checker.completions(
                forPartialWordRange: Self.range(of: partialWord),
                in: partialWord,
                language: language.locale.identifier
            )
            candidates += (system ?? []).map { known($0, list: list, previous: previous) }
        }
        return candidates
    }

    func candidate(_ scored: ScoredWord, list: WordList?, previous: PreviousWord) -> Candidate {
        Candidate(
            word: scored.word,
            frequency: scored.frequency,
            pairScore: list?.pairScore(previous: previous, word: scored.word)
        )
    }

    /// A word with whatever the list knows about it, which may be nothing.
    func known(_ word: String, list: WordList?, previous: PreviousWord, isUserWord: Bool = false) -> Candidate {
        Candidate(
            word: word,
            frequency: list?.frequency(of: word),
            pairScore: list?.pairScore(previous: previous, word: word),
            isUserWord: isUserWord
        )
    }

    func ownCandidate(_ word: String, list: WordList?, previous: PreviousWord) -> Candidate {
        known(word, list: list, previous: previous, isUserWord: true)
    }

    /// Cached, because the file would otherwise be read on every keystroke.
    func words(_ language: Language) -> [String] {
        if let cached = userWords[language] { return cached }
        let words = userDictionary.words(language: language)
        userWords[language] = words
        return words
    }

    func wordList(_ language: Language) -> WordList? {
        if let cached = lists[language] { return cached }
        let list = Self.loadList(language)
        lists[language] = .some(list)
        return list
    }

    static func loadList(_ language: Language) -> WordList? {
        let code = switch language {
        case .czech: "cs"
        case .english: "en"
        }
        guard let url = Bundle.main.url(forResource: "wordlist-\(code)", withExtension: "bin") else { return nil }
        return try? WordList(contentsOf: url)
    }

    static func range(of word: String) -> NSRange {
        NSRange(location: 0, length: word.utf16.count)
    }
}
