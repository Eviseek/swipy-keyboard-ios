import Foundation

extension AppError: LocalizedError {
    nonisolated var errorDescription: String? {
        switch self {
        case .storageUnavailable: String(localized: .errorStorageUnavailableDescription)
        case .unknown: String(localized: .errorUnknownDescription)
        }
    }

    nonisolated var recoverySuggestion: String? {
        switch self {
        case .storageUnavailable: String(localized: .errorStorageUnavailableSuggestion)
        case .unknown: String(localized: .errorUnknownSuggestion)
        }
    }
}
