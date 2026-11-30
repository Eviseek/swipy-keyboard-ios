import Foundation

/// The one definition of how a user word is stored, shared by the file and fake storages.
nonisolated enum UserWord {
    static func normalized(_ word: String, language: Language) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(with: language.locale)
    }
}
