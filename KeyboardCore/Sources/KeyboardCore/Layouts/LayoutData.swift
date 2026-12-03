/// Character rows of every layout. Adding or changing a layout only touches this file.
nonisolated enum LayoutData {
    static let qwerty = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
    static let qwertz = ["qwertzuiop", "asdfghjkl", "yxcvbnm"]

    static func letters(for variant: LayoutVariant) -> [String] {
        switch variant {
        case .qwerty: qwerty
        case .qwertz: qwertz
        }
    }

    /// Long-press alternatives of each letter.
    static func letterVariants(for language: Language) -> [String: [String]] {
        switch language {
        case .czech: czechVariants
        case .english: [:]
        }
    }

    static let czechVariants: [String: [String]] = [
        "a": ["á"], "c": ["č"], "d": ["ď"], "e": ["é", "ě"], "i": ["í"], "n": ["ň"], "o": ["ó"],
        "r": ["ř"], "s": ["š"], "t": ["ť"], "u": ["ú", "ů"], "y": ["ý"], "z": ["ž"],
    ]

    /// Long-press strip of the letter layer's period key, in display order.
    /// The period itself is in the list, so it keeps its place between `,` and `?`.
    static let periodVariants = ["!", "@", "#", ",", ".", "?"]

    static let numbers = ["1234567890", "-/:;()$&@\""]
    static let symbols = ["[]{}#%^*+=", "_\\|~<>€£¥•"]
    /// Third-row characters between the layer key and delete, after period and comma.
    static let punctuation = "?!'"
}
