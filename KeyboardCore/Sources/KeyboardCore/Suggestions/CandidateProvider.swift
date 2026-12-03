/// Words to offer, already in the case shape they should be inserted with.
public protocol CandidateProvider {
    /// Replacements for a finished word: the user's own words first, then spell-checker guesses.
    func candidates(for word: String, language: Language) -> [String]
    /// Longer words that start like the word being typed.
    func completions(for partialWord: String, language: Language) -> [String]
    /// Forgets cached user words, so changes to the dictionary are picked up.
    func reload()
}
