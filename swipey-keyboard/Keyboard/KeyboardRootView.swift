import KeyboardCore
import SwiftUI

struct KeyboardRootView: View {
    let viewModel: KeyboardViewModel

    @State private var tracker = TouchTracker()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
        SuggestionBarView(content: viewModel.bar, theme: viewModel.theme, onSelect: viewModel.onBarWordTapped)
            .frame(height: KeyboardMetrics.suggestionBarHeight)
    }

    private var keys: some View {
        GeometryReader { proxy in
            keyboard(KeyboardGeometry(layout: viewModel.layout, size: proxy.size), size: proxy.size)
        }
    }

    private func keyboard(_ geometry: KeyboardGeometry, size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            middleRowBand(geometry.middleRowFrame)
            keyCaps(geometry)
            popups
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay {
            // VoiceOver reaches the keys beneath; the surface is only for fingers.
            TouchSurface(onTouch: { onSurfaceTouch($0, geometry: geometry, size: size) })
                .accessibilityHidden(true)
        }
    }

    /// Lights up behind the second row when a swipe begins. A color change, so Reduce Motion keeps it.
    /// A spring, so a new swipe picks up smoothly from the shade on screen.
    private func middleRowBand(_ frame: CGRect) -> some View {
        let isOn = viewModel.highlightsMiddleRow
        let seconds = isOn ? KeyboardMetrics.rowHighlightRiseSeconds : KeyboardMetrics.rowHighlightFadeSeconds
        return Color(viewModel.theme.swipeHighlight)
            .opacity(isOn ? 1 : 0)
            .animation(.smooth(duration: seconds), value: isOn)
            .frame(width: frame.width, height: frame.height)
            .offset(x: frame.minX, y: frame.minY)
            .accessibilityHidden(true)
    }

    private func keyCaps(_ geometry: KeyboardGeometry) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(geometry.keys.enumerated()), id: \.offset) { _, key in
                keyView(key, isBottomRow: geometry.isInBottomRow(key))
                    .opacity(isLifted(key) ? 0 : 1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// A key that a popup or the long-press strip has lifted out leaves an empty spot behind,
    /// so it isn't drawn twice. It returns once its popup has glided back down; with Reduce Motion
    /// the popup doesn't glide, so the key returns at once.
    private func isLifted(_ key: PlacedKey) -> Bool {
        if let strip = viewModel.longPressStrip { return strip.covers(key.spec) }
        if viewModel.pressMark?.frame == key.frame { return true }
        return !reduceMotion && viewModel.returningMarks.contains { $0.frame == key.frame }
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
            PressFeedbackView(
                current: viewModel.pressMark,
                returning: viewModel.returningMarks,
                theme: viewModel.theme,
                headroom: headroom,
                verticalOffset: viewModel.settings.popupVerticalOffset
            )
        }
    }

    /// Popups may cover the suggestion bar.
    private var headroom: CGFloat {
        viewModel.settings.suggestionBarVisible ? KeyboardMetrics.suggestionBarHeight : 0
    }

    private func keyView(_ key: PlacedKey, isBottomRow: Bool) -> some View {
        KeyView(
            face: KeyFace(key.spec.role, language: viewModel.language, shift: viewModel.shift),
            accessibilityLabel: KeyFace.accessibilityLabel(for: key.spec.role),
            accessibilityValue: KeyFace.accessibilityValue(for: key.spec.role, shift: viewModel.shift),
            theme: viewModel.theme,
            // Bottom-row keys are drawn as caps so their edges show; the letter rows stay flat.
            fill: isBottomRow ? viewModel.theme.bottomRow : nil,
            isPressed: viewModel.pressedKeys.contains(key),
            variants: key.spec.alternatives,
            faceOpacity: faceOpacity(of: key),
            onActivate: { viewModel.onTap(key.spec) },
            onVariant: { viewModel.onTap(KeySpec(role: .letter($0))) }
        )
        // A thin gap between caps; flat keys only need room around the glyph.
        .padding(isBottomRow ? Spacing.space2 : Spacing.space4)
        .frame(width: key.frame.width, height: key.frame.height)
        .offset(x: key.frame.minX, y: key.frame.minY)
    }

    /// The space bar's language name is faint, except right after a switch.
    private func faceOpacity(of key: PlacedKey) -> Double {
        guard key.spec.role == .space, !viewModel.showsLanguageName else { return 1 }
        return KeyboardMetrics.languageNameRestOpacity
    }

    /// Every finger on the keyboard passes through here.
    private func onSurfaceTouch(_ touch: SurfaceTouch, geometry: KeyboardGeometry, size: CGSize) {
        let send = { (event: TouchEvent) in viewModel.onTouch(event, geometry: geometry) }
        switch touch.phase {
        case .began:
            tracker.interruptOthers { viewModel.onInterruptedTouch($0, geometry: geometry) }
            onLanding(touch, size: size)
        case .moved:
            tracker.moved(touch.id, to: touch.location, send: send)
        case .ended:
            tracker.ended(touch.id, at: touch.location, send: send)
        case .cancelled:
            tracker.cancel(touch.id)
        }
        viewModel.onPressedKeysChanged(tracker.pressedKeys)
        // Feedback stays up while any finger is still down.
        if touch.phase == .ended || touch.phase == .cancelled, tracker.isIdle {
            viewModel.onRelease()
        }
    }

    /// Builds the geometry from the layout as it is now, not as last drawn. When typing fast, the previous
    /// key has just turned shift off but the screen still shows capitals, which gave `HEllo`.
    private func onLanding(_ touch: SurfaceTouch, size: CGSize) {
        let geometry = KeyboardGeometry(layout: viewModel.layout, size: size)
        viewModel.onPress(geometry.key(at: touch.location))
        tracker.began(touch.id, at: touch.location, geometry: geometry) { event in
            viewModel.onTouch(event, geometry: geometry)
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
