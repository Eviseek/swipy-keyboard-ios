import KeyboardCore
import SwiftUI

/// Words above the keys. Completions and predictions fill three equal slots; a swipe cycle
/// scrolls sideways with the word now in the text highlighted.
struct SuggestionBarView: View {
    let content: SuggestionBarContent
    let theme: Theme
    let onSelect: (Int) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scrolledIndex: Int?
    @State private var barWidth: CGFloat = 0

    static let slotCount = 3

    var body: some View {
        Group {
            switch content {
            case .completions(let words), .predictions(let words):
                slots(words)
            case .cycling(let words, let position):
                cycle(words, position: position)
            }
        }
        .foregroundStyle(Color(theme.foreground))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { barWidth = $0 }
    }

    private func slots(_ words: [String]) -> some View {
        HStack(spacing: Spacing.space4) {
            ForEach(0..<Self.slotCount, id: \.self) { index in
                slot(words.indices.contains(index) ? words[index] : nil, index: index)
            }
        }
    }

    @ViewBuilder private func slot(_ word: String?, index: Int) -> some View {
        if let word {
            Button { onSelect(index) } label: {
                wordLabel(word)
            }
            .buttonStyle(.plain)
        } else {
            wordLabel("").accessibilityHidden(true)
        }
    }

    private func cycle(_ words: [String], position: Int) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.space4) {
                ForEach(words.indices, id: \.self) { index in
                    cycleButton(words[index], index: index, isCurrent: index == position)
                }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .plainScrollEdges()
        .scrollBounceBehavior(.basedOnSize)
        .scrollPosition(id: $scrolledIndex, anchor: .center)
        .animation(reduceMotion ? nil : .default, value: scrolledIndex)
        .onChange(of: position, initial: true) { _, new in scrolledIndex = new }
    }

    private func cycleButton(_ word: String, index: Int, isCurrent: Bool) -> some View {
        Button { onSelect(index) } label: {
            wordLabel(word)
                .padding(.horizontal, Spacing.space8)
                .frame(minWidth: slotWidth)
                .frame(maxHeight: .infinity)
                .background(
                    isCurrent ? Color(theme.accent) : .clear,
                    in: RoundedRectangle(cornerRadius: CornerRadius.radius8)
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private func wordLabel(_ word: String) -> some View {
        Text(verbatim: word)
            .textStyle(.suggestion)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
    }

    /// One third of the bar, less the gaps, so three words fit without scrolling.
    private var slotWidth: CGFloat {
        max((barWidth - Spacing.space4 * CGFloat(Self.slotCount - 1)) / CGFloat(Self.slotCount), 0)
    }
}

#if DEBUG
#Preview("Completions") {
    SuggestionBarView(content: .completions(["hello", "help", "helmet"]), theme: .defaultLight, onSelect: { _ in })
        .frame(height: KeyboardMetrics.suggestionBarHeight)
}

#Preview("Predictions") {
    SuggestionBarView(content: .predictions(["den", "ráno", "večer"]), theme: .defaultLight, onSelect: { _ in })
        .frame(height: KeyboardMetrics.suggestionBarHeight)
}

#Preview("Cycling") {
    SuggestionBarView(
        content: .cycling(words: ["děkuju", "děkuji", "dekuju", "děkuju!", "děkujeme", "děkovat"], position: 3),
        theme: .defaultLight,
        onSelect: { _ in }
    )
    .frame(height: KeyboardMetrics.suggestionBarHeight)
}
#endif
