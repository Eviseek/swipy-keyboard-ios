nonisolated enum ViewState<Content: Sendable & Equatable>: Sendable, Equatable {
    case loading
    case content(Content)
    case empty
    case failed(AppError)
}
