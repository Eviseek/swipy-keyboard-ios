import Foundation

/// The one way words are compared ignoring case, diacritics and the curly apostrophe.
public nonisolated enum Folding {
    /// `Přítel` and `pritel` fold the same, and so do `don’t` and `don't`.
    public static func fold(_ word: String, locale: Locale) -> String {
        word
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: locale)
    }

    /// Lowercase with the straight apostrophe, but keeping diacritics: `Děku` and `děku` match, `deku` does not.
    public static func caseKey(_ word: String) -> String {
        word.replacingOccurrences(of: "\u{2019}", with: "'").lowercased()
    }

    /// Whether the text holds any diacritic, so the typist chose an accent on purpose.
    public static func hasDiacritics(_ text: String, locale: Locale) -> Bool {
        text.folding(options: .diacriticInsensitive, locale: locale) != text
    }
}
