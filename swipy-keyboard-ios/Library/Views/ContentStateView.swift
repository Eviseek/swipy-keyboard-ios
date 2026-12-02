import SwiftUI

/// Renders a screen's `ViewState`: spinner, content, empty message or error with Retry.
struct ContentStateView<Value: Sendable & Equatable, Content: View>: View {
    private let state: ViewState<Value>
    private let emptyTitle: LocalizedStringResource
    private let retry: () async -> Void
    private let content: (Value) -> Content

    @AccessibilityFocusState private var isErrorFocused: Bool

    init(
        state: ViewState<Value>,
        emptyTitle: LocalizedStringResource = .commonEmptyTitle,
        retry: @escaping () async -> Void,
        @ViewBuilder content: @escaping (Value) -> Content
    ) {
        self.state = state
        self.emptyTitle = emptyTitle
        self.retry = retry
        self.content = content
    }

    var body: some View {
        switch state {
        case .loading:
            ProgressView()
        case .content(let value):
            content(value)
        case .empty:
            ContentUnavailableView { Text(emptyTitle) }
        case .failed(let error):
            failedView(error)
        }
    }

    private func failedView(_ error: AppError) -> some View {
        ContentUnavailableView {
            Text(error.localizedDescription)
                .accessibilityFocused($isErrorFocused)
        } description: {
            if let suggestion = error.recoverySuggestion { Text(suggestion) }
        } actions: {
            AsyncButton(action: retry) { Text(.commonRetry) }
        }
        .onAppear { announce(error) }
    }

    private func announce(_ error: AppError) {
        AccessibilityNotification.Announcement(error.localizedDescription).post()
        isErrorFocused = true
    }
}

#Preview("Loading") {
    ContentStateView(state: ViewState<String>.loading, retry: {}) { Text($0) }
}

#Preview("Content") {
    ContentStateView(state: ViewState.content("vibez"), retry: {}) { Text($0) }
}

#Preview("Empty") {
    ContentStateView(state: ViewState<String>.empty, retry: {}) { Text($0) }
}

#Preview("Failed") {
    ContentStateView(state: ViewState<String>.failed(.storageUnavailable), retry: {}) { Text($0) }
}
