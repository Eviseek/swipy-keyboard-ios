#if DEBUG
import SwiftUI
import UIKit

/// Run on a real device: does the system spell checker really work for Czech?
struct SpellCheckerSpikeView: View {
    private let samples = [
        ("en_US", "vivez"), ("en_US", "hel"),
        ("cs_CZ", "pritel"), ("cs_CZ", "zlutoucky"), ("cs_CZ", "děku"),
    ]
    private let checker = UITextChecker()

    var body: some View {
        List {
            Text(verbatim: "cs_CZ listed: \(UITextChecker.availableLanguages.contains("cs_CZ"))")
            ForEach(samples, id: \.1) { language, word in
                result(for: word, language: language)
            }
        }
    }

    private func result(for word: String, language: String) -> some View {
        let range = NSRange(location: 0, length: word.utf16.count)
        let guesses = checker.guesses(forWordRange: range, in: word, language: language) ?? []
        let completions = checker.completions(forPartialWordRange: range, in: word, language: language) ?? []
        return VStack(alignment: .leading, spacing: Spacing.space4) {
            Text(verbatim: "\(language): \(word)")
            Text(verbatim: "guesses: \(guesses.prefix(5).joined(separator: ", "))")
            Text(verbatim: "completions: \(completions.prefix(5).joined(separator: ", "))")
        }
    }
}

#Preview {
    SpellCheckerSpikeView()
}
#endif
