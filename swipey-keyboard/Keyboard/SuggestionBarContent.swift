/// What the suggestion bar shows.
nonisolated enum SuggestionBarContent: Sendable, Equatable {
    /// Endings of the word being typed.
    case completions([String])
    /// Likely next words after a space.
    case predictions([String])
    /// The candidates of a swipe cycle, with the one now in the text.
    case cycling(words: [String], position: Int)

    var words: [String] {
        switch self {
        case .completions(let words), .predictions(let words), .cycling(let words, _):
            words
        }
    }
}
