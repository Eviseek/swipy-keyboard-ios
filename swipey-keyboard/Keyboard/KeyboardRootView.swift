import KeyboardCore
import SwiftUI

struct KeyboardRootView: View {
    let viewModel: KeyboardViewModel

    @State private var tracker = TouchTracker()
    @GestureState private var isTouching = false

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.showsEmoji {
                emojiPanel
            } else {
                if viewModel.settings.suggestionBarVisible { suggestionBar }
                keys
            }
        }
        .background(Color(viewModel.theme.background))
        // Keys sit where the layout data says, in every interface language.
        .environment(\.layoutDirection, .leftToRight)
    }

    private var emojiPanel: some View {
        EmojiPanelView(
            recent: viewModel.recentEmoji,
            theme: viewModel.theme,
            includesGlobe: viewModel.includesGlobe,
            onEmoji: viewModel.onEmoji,
            onKey: viewModel.onPanelKey
        )
    }

    private var suggestionBar: some View {
        SuggestionBarView(words: viewModel.barWords, theme: viewModel.theme)
            .frame(height: KeyboardMetrics.suggestionBarHeight)
    }

    private var keys: some View {
        GeometryReader { proxy in
            keyboard(KeyboardGeometry(layout: viewModel.layout, size: proxy.size))
        }
    }

    private func keyboard(_ geometry: KeyboardGeometry) -> some View {
        ZStack(alignment: .topLeading) {
            keyCaps(geometry)
            popups
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        .gesture(touchGesture(geometry))
        // A cancelled gesture never reaches `onEnded`.
        .onChange(of: isTouching) { _, isTouching in
            guard !isTouching else { return }
            tracker.cancel()
            viewModel.onRelease()
        }
    }

    private func keyCaps(_ geometry: KeyboardGeometry) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(geometry.keys.enumerated()), id: \.offset) { _, key in
                keyView(key)
                    .opacity(viewModel.longPressStrip?.covers(key.spec) == true ? 0 : 1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder private var popups: some View {
        if let strip = viewModel.longPressStrip {
            LongPressStripView(
                strip: strip,
                theme: viewModel.theme,
                headroom: headroom,
                verticalOffset: viewModel.settings.popupVerticalOffset
            )
        } else {
            PressFeedbackView(current: viewModel.pressMark, theme: viewModel.theme, headroom: headroom)
        }
    }

    /// Popups may cover the suggestion bar.
    private var headroom: CGFloat {
        viewModel.settings.suggestionBarVisible ? KeyboardMetrics.suggestionBarHeight : 0
    }

    private func keyView(_ key: PlacedKey) -> some View {
        KeyView(
            face: KeyFace(key.spec.role, language: viewModel.language, shift: viewModel.shift),
            accessibilityLabel: KeyFace.accessibilityLabel(for: key.spec.role),
            theme: viewModel.theme,
            variants: key.spec.variants,
            onActivate: { viewModel.onTap(key.spec) },
            onVariant: { viewModel.onTap(KeySpec(role: .letter($0))) }
        )
        .padding(Spacing.space4)
        .frame(width: key.frame.width, height: key.frame.height)
        .offset(x: key.frame.minX, y: key.frame.minY)
    }

    /// The one gesture over the whole keyboard.
    private func touchGesture(_ geometry: KeyboardGeometry) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($isTouching) { _, isTouching, _ in isTouching = true }
            .onChanged { value in
                viewModel.onPress(geometry.key(at: value.startLocation))
                tracker.changed(start: value.startLocation, location: value.location, geometry: geometry) { event in
                    viewModel.onTouch(event, geometry: geometry)
                }
            }
            .onEnded { value in
                tracker.ended(location: value.location) { viewModel.onTouch($0, geometry: geometry) }
                viewModel.onRelease()
            }
    }
}

#if DEBUG
#Preview("Letters") {
    KeyboardRootView(viewModel: .preview())
        .frame(height: KeyboardMetrics.rowHeight * 4 + KeyboardMetrics.suggestionBarHeight)
}

#Preview("Czech, dark") {
    KeyboardRootView(viewModel: .preview(language: .czech, isDark: true))
        .frame(height: KeyboardMetrics.rowHeight * 4 + KeyboardMetrics.suggestionBarHeight)
}
#endif
