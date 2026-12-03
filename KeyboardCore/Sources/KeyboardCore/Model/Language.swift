import Foundation

/// Adding a language means a new case here, its letter variants in `LayoutData`,
/// and the cases below. Settings and language switching pick it up from `allCases`.
/// `CodingKeyRepresentable` lets a `[Language: …]` dictionary save as a JSON object.
public nonisolated enum Language: String, Sendable, Codable, CodingKeyRepresentable, Equatable, CaseIterable {
    case czech
    case english

    public var locale: Locale {
        switch self {
        case .czech: Locale(identifier: "cs_CZ")
        case .english: Locale(identifier: "en_US")
        }
    }

    /// Shown on the space bar. Language names are deliberately not localized.
    public var displayName: String {
        switch self {
        case .czech: "Czech"
        case .english: "English"
        }
    }

    /// The arrangements the user can choose from. The first one is the default.
    public var layoutVariants: [LayoutVariant] {
        switch self {
        case .czech: [.qwerty, .qwertz]
        case .english: [.qwerty]
        }
    }

    /// The language after this one, wrapping around: what a swipe on the space bar switches to.
    public var next: Language {
        let all = Language.allCases
        let index = all.firstIndex(of: self) ?? all.startIndex
        let nextIndex = all.index(after: index)
        return nextIndex == all.endIndex ? all[all.startIndex] : all[nextIndex]
    }
}
