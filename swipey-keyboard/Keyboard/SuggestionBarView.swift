import KeyboardCore
import SwiftUI

/// Completions of the word being typed, in three equal slots.
struct SuggestionBarView: View {
    let words: [String]
    let theme: Theme

    var body: some View {
        HStack(spacing: Spacing.space4) {
            ForEach(0..<Self.slotCount, id: \.self) { index in
                slot(words.indices.contains(index) ? words[index] : nil)
            }
        }
        .foregroundStyle(Color(theme.foreground))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    static let slotCount = 3

    private func slot(_ word: String?) -> some View {
        Text(verbatim: word ?? "")
            .textStyle(.suggestion)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(word == nil)
    }
}

#if DEBUG
#Preview {
    SuggestionBarView(words: ["hello", "help", "helmet"], theme: .defaultLight)
        .frame(height: KeyboardMetrics.suggestionBarHeight)
}
#endif
