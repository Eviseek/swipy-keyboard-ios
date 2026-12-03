#if DEBUG
import KeyboardCore

final class FakeCandidateProvider: CandidateProvider {
    var candidateWords: [String] = []
    var completionWords: [String] = []

    func candidates(for word: String, language: Language) -> [String] { candidateWords }
    func completions(for partialWord: String, language: Language) -> [String] { completionWords }
    func reload() {}
}
#endif
