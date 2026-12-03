import Foundation

public nonisolated enum CaseMatching {
    /// Gives a candidate the case shape of the word it replaces.
    /// A user word (stored lowercase) follows the typed word exactly; a spell-checker guess
    /// is only ever raised, so `Praha` and `NASA` stay intact.
    public static func apply(
        shapeOf typed: String,
        to candidate: String,
        isUserWord: Bool,
        locale: Locale
    ) -> String {
        let base = isUserWord ? candidate.lowercased(with: locale) : candidate
        if isAllCaps(typed) { return base.uppercased(with: locale) }
        if typed.first?.isUppercase == true {
            return base.prefix(1).uppercased(with: locale) + base.dropFirst()
        }
        return base
    }

    /// A single capital letter counts as capitalized, not as all caps.
    private static func isAllCaps(_ word: String) -> Bool {
        let letters = word.filter(\.isLetter)
        return letters.count > 1 && letters.allSatisfy(\.isUppercase)
    }
}
