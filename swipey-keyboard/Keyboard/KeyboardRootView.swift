import KeyboardCore
import SwiftUI

struct KeyboardRootView: View {
    let viewModel: KeyboardViewModel

    @State private var tracker = TouchTracker()
    @GestureState private var isTouching = false

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.settings.suggestionBarVisible { suggestionBar }
            keys
        }
        .background(Color(viewModel.theme.background))
        // Keys sit where the layout data says, in every interface language.
        .environment(\.layoutDirection, .leftToRight)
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
            ForEach(Array(geometry.keys.enumerated()), id: \.offset) { _, key in
                keyView(key)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        .gesture(touchGesture(geometry))
        // A cancelled gesture never reaches `onEnded`.
        .onChange(of: isTouching) { _, isTouching in
            if !isTouching { tracker.cancel() }
        }
    }

    private func keyView(_ key: PlacedKey) -> some View {
        KeyView(
            face: KeyFace(key.spec.role, language: viewModel.language, shift: viewModel.shift),
            accessibilityLabel: KeyFace.accessibilityLabel(for: key.spec.role),
            theme: viewModel.theme,
            onActivate: { viewModel.onTap(key.spec) }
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
                tracker.changed(
                    start: value.startLocation,
                    location: value.location,
                    geometry: geometry,
                    send: viewModel.onTouch
                )
            }
            .onEnded { value in
                tracker.ended(location: value.location, send: viewModel.onTouch)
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
