public nonisolated enum StorageError: Error, Sendable, Equatable {
    /// The App Group container can't be reached, for example without Full Access.
    case containerUnavailable
}
