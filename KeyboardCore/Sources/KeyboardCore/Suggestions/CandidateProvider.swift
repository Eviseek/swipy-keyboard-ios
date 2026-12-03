/// Words to offer, already in the case shape they should be inserted with.
public protocol CandidateProvider {
    /// Longer words that start like the word being typed.
    func completions(for partialWord: String, after previous: PreviousWord, language: Language) -> [String]
    /// Likely next words, for when no word is being typed.
    func predictions(after previous: PreviousWord, language: Language) -> [String]
    /// Replacements for a finished word: its completions first, then the user's own words and spell-checker guesses.
    func candidates(for word: String, after previous: PreviousWord, language: Language) -> [String]
    /// Forgets cached user words, so changes to the dictionary are picked up.
    func reload()
}
