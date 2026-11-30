import SwiftUI

/// A button that runs async work: it blocks re-entry and shows a spinner while the work runs.
struct AsyncButton<Label: View>: View {
    private let action: () async -> Void
    private let label: Label

    @State private var isRunning = false

    init(action: @escaping () async -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }

    var body: some View {
        Button(action: start) {
            // The label stays in the tree, so the size and the accessibility label don't change.
            label
                .opacity(isRunning ? 0 : 1)
                .overlay { if isRunning { ProgressView() } }
        }
        .disabled(isRunning)
    }

    private func start() {
        guard !isRunning else { return }
        isRunning = true
        Task {
            await action()
            isRunning = false
        }
    }
}

#Preview {
    AsyncButton(action: { try? await Task.sleep(for: .seconds(2)) }) {
        Text(.commonRetry)
    }
}
