import KeyboardCore

/// App-wide errors. There is no network in this app, so the cases are about local storage.
nonisolated enum AppError: Error, Sendable, Equatable {
    case storageUnavailable
    case unknown

    init(_ error: Error) {
        switch error {
        case let appError as AppError: self = appError
        case StorageError.containerUnavailable: self = .storageUnavailable
        default: self = .unknown
        }
    }
}
