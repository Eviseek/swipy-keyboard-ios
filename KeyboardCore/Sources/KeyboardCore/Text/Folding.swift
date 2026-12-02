import Foundation

/// The one way words are compared ignoring case, diacritics and the curly apostrophe.
nonisolated enum Folding {
    /// `Přítel` and `pritel` fold the same, and so do `don’t` and `don't`.
    static func fold(_ word: String, locale: Locale) -> String {
        word
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: locale)
    }
}
