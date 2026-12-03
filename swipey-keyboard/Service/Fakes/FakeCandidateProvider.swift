#if DEBUG
import KeyboardCore

final class FakeCandidateProvider: CandidateProvider {
    var candidateWords: [String] = []
    var completionWords: [String] = []
    var predictionWords: [String] = []

    func candidates(for word: String, after previous: PreviousWord, language: Language) -> [String] { candidateWords }
    func completions(for partialWord: String, after previous: PreviousWord, language: Language) -> [String] {
        completionWords
    }
    func predictions(after previous: PreviousWord, language: Language) -> [String] { predictionWords }
    func reload() {}
}
#endif
