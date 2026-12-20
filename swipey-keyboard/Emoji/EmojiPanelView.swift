import KeyboardCore
import SwiftUI

/// Replaces the keys: a scrolling grid of one category, with the category tabs below.
/// It uses ordinary buttons, because the grid has to scroll.
struct EmojiPanelView: View {
    let recent: [String]
    let theme: Theme
    let includesGlobe: Bool
    let onEmoji: (String) -> Void
    let onKey: (KeySpec) -> Void

    @State private var category: EmojiCategory

    init(
        recent: [String],
        theme: Theme,
        includesGlobe: Bool,
        onEmoji: @escaping (String) -> Void,
        onKey: @escaping (KeySpec) -> Void
    ) {
        self.recent = recent
        self.theme = theme
        self.includesGlobe = includesGlobe
        self.onEmoji = onEmoji
        self.onKey = onKey
        _category = State(initialValue: recent.isEmpty ? .smileys : .recent)
    }

    var body: some View {
        VStack(spacing: Spacing.space4) {
            grid
            bottomRow
        }
        .padding(.horizontal, Spacing.space4)
        .foregroundStyle(Color(theme.foreground))
    }

    private var emoji: [String] {
        category == .recent ? recent : EmojiData.emoji(in: category)
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: Spacing.space4) {
                ForEach(emoji, id: \.self) { item in
                    Button { onEmoji(item) } label: {
                        Text(verbatim: item)
                            .textStyle(.emoji)
                            .frame(maxWidth: .infinity)
                            .frame(height: KeyboardMetrics.emojiRowHeight)
                            // The whole cell takes the tap, not only the glyph.
                            .contentShape(Rectangle())
                    }
                }
            }
        }
        .plainScrollEdges()
        // A new category starts at the top.
        .id(category)
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.space2), count: KeyboardMetrics.emojiColumns)
    }

    private var bottomRow: some View {
        HStack(spacing: 0) {
            keyButton(.layerSwitch(to: .letters))
            if includesGlobe { keyButton(.globe) }
            ForEach(EmojiCategory.allCases) { categoryButton($0) }
            keyButton(.delete)
        }
        .frame(height: KeyboardMetrics.emojiTabHeight)
        .buttonStyle(.plain)
        // The circle fades between tabs. A fade doesn't move anything, so it stays with Reduce Motion on.
        .animation(.default, value: category)
    }

    private func categoryButton(_ item: EmojiCategory) -> some View {
        Button { category = item } label: {
            Image(systemName: item.symbolName)
                .textStyle(.emojiTab)
                // The circle alone can be close to the background color, so the icon fills too.
                .symbolVariant(item == category ? .fill : .none)
                // The icon swaps at once; only the circle fades. Fading the icon too crossfades
                // the outline and filled glyphs, which leaves both half see-through midway and blinks.
                .contentTransition(.identity)
                .background {
                    if item == category {
                        Circle()
                            .fill(Color(theme.bottomRow))
                            .frame(width: KeyboardMetrics.emojiTabSelection, height: KeyboardMetrics.emojiTabSelection)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(item.title))
        .accessibilityAddTraits(item == category ? .isSelected : [])
    }

    private func keyButton(_ role: KeyRole) -> some View {
        Button { onKey(KeySpec(role: role)) } label: {
            KeyFaceView(face: KeyFace(role, language: .english, shift: .off))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(KeyFace.accessibilityLabel(for: role) ?? .keyboardKeyEmoji))
    }
}

#if DEBUG
#Preview {
    EmojiPanelView(recent: [], theme: .defaultLight, includesGlobe: true, onEmoji: { _ in }, onKey: { _ in })
        .frame(height: KeyboardMetrics.rowHeight * 4)
}
#endif
