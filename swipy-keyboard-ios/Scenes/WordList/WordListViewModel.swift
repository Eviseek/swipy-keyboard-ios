import Foundation
import KeyboardCore
import Observation

@Observable final class WordListViewModel {
    var language = Language.english
    var query = ""
    var error: AppError?
    /// `nil` until the first load.
    private var words: [Language: [String]]?

    private let userDictionary: UserDictionaryStorage

    init(userDictionary: UserDictionaryStorage) {
        self.userDictionary = userDictionary
    }

    /// The selected language's words that match the search.
    var state: ViewState<[String]> {
        guard let words else { return .loading }
        let all = words[language] ?? []
        guard !all.isEmpty else { return .empty }
        return .content(query.isEmpty ? all : all.filter { $0.localizedStandardContains(query) })
    }

    /// Also runs on every return to the app, because the keyboard adds words meanwhile.
    func load() {
        words = Dictionary(uniqueKeysWithValues: Language.allCases.map { language in
            let sorted = userDictionary.words(language: language).sorted { first, second in
                first.compare(second, locale: language.locale) == .orderedAscending
            }
            return (language, sorted)
        })
    }

    func delete(_ word: String) {
        do {
            try userDictionary.remove(word, language: language)
        } catch {
            self.error = AppError(error)
        }
        load()
    }
}
