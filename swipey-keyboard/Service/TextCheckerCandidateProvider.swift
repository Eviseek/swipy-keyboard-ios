import KeyboardCore
import UIKit

/// The system spell checker, with the user's own words ranked first.
final class TextCheckerCandidateProvider: CandidateProvider {
    private let userDictionary: UserDictionaryStorage
    private let checker = UITextChecker()
    private var userWords: [Language: [String]] = [:]

    init(userDictionary: UserDictionaryStorage) {
        self.userDictionary = userDictionary
    }

    func candidates(for word: String, language: Language) -> [String] {
        let guesses = checker.guesses(
            forWordRange: Self.range(of: word),
            in: word,
            language: language.locale.identifier
        )
        return CandidateRanking.corrections(
            for: word, userWords: words(language), guesses: guesses ?? [], locale: language.locale
        )
    }

    func completions(for partialWord: String, language: Language) -> [String] {
        let completions = checker.completions(
            forPartialWordRange: Self.range(of: partialWord),
            in: partialWord,
            language: language.locale.identifier
        )
        return CandidateRanking.completions(
            for: partialWord, userWords: words(language), completions: completions ?? [], locale: language.locale
        )
    }

    func reload() {
        userWords = [:]
    }

    /// Cached, because the file would otherwise be read on every keystroke.
    private func words(_ language: Language) -> [String] {
        if let cached = userWords[language] { return cached }
        let words = userDictionary.words(language: language)
        userWords[language] = words
        return words
    }

    private static func range(of word: String) -> NSRange {
        NSRange(location: 0, length: word.utf16.count)
    }
}
