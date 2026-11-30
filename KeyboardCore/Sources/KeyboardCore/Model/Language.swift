import Foundation

public nonisolated enum Language: String, Sendable, Codable, Equatable, CaseIterable {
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
}
