import KeyboardCore
import SwiftUI

/// An accent popup that rises out of the pressed character key and settles back into it.
struct PressFeedbackView: View {
    let current: PressMark?
    /// Popups still gliding back down; they stay opaque until they land.
    let returning: [PressMark]
    let theme: Theme
    let headroom: CGFloat
    /// The user's own adjustment, shared with the long-press strip.
    let verticalOffset: CGFloat

    @State private var marks: [PressMark] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(reduceMotion ? [current].compactMap(\.self) : marks) { mark in
                PressPopupView(
                    mark: mark,
                    isHeld: mark.id == current?.id,
                    isReturning: returning.contains { $0.id == mark.id },
                    theme: theme,
                    headroom: headroom,
                    verticalOffset: verticalOffset
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onChange(of: current) { _, new in
            if let new { marks = (marks + [new]).suffix(KeyboardMetrics.trailLength) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Rises from the key to where a long-press tile sits. On lift it glides back while its accent fades;
/// its letter stays until it lands, where the key's own letter takes over beneath it, so the letter stays steady.
private struct PressPopupView: View {
    let mark: PressMark
    let isHeld: Bool
    let isReturning: Bool
    let theme: Theme
    let headroom: CGFloat
    let verticalOffset: CGFloat

    @State private var hasAppeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(verbatim: mark.text)
            .textStyle(.keyCharacter)
            .foregroundStyle(Color(theme.foreground))
            // No animation: on landing the key's own identical letter takes over beneath it.
            .opacity(showsLetter ? 1 : 0)
            .frame(width: mark.frame.width, height: mark.frame.height)
            .background { accent }
            .offset(x: mark.frame.minX, y: top)
            .animation(reduceMotion ? nil : glide, value: isRaised)
            .onAppear { hasAppeared = true }
    }

    /// Fades from the moment the finger lifts and is gone as the popup lands. The animation sits on
    /// the shape itself, so the glide's animation can't take it over. Fading is not movement,
    /// so Reduce Motion keeps it.
    private var accent: some View {
        RoundedRectangle(cornerRadius: CornerRadius.radius8)
            .fill(Color(theme.accent))
            .opacity(showsAccent ? 1 : 0)
            .animation(.easeOut(duration: KeyboardMetrics.popupReturnSeconds), value: showsAccent)
    }

    private var showsAccent: Bool { isHeld || !hasAppeared }
    /// Until the popup lands; then the key beneath shows the same letter in the same place.
    private var showsLetter: Bool { isHeld || isReturning || !hasAppeared }

    /// Up: the long-press strip's glide, so a press that turns into a long press doesn't jump.
    /// Down: no spring, so it lands on time and exactly on the key, before the key reappears beneath it.
    private var glide: Animation {
        isRaised
            ? .snappy(duration: KeyboardMetrics.tileSelectionSeconds)
            : .easeOut(duration: KeyboardMetrics.popupReturnSeconds)
    }

    /// Up while the finger is on the key; on lift it glides back into the key's place.
    private var isRaised: Bool { hasAppeared && isHeld }

    /// Rises from the key to where the long-press strip lifts its selected tile, and returns on lift.
    /// With Reduce Motion on it appears up there at once and doesn't move.
    private var top: CGFloat {
        guard isRaised || reduceMotion else { return mark.frame.minY }
        let lift = mark.frame.height * KeyboardMetrics.selectedTileLift
        // The keyboard can't draw above its own top edge.
        return max(mark.frame.minY - lift + verticalOffset, -headroom)
    }
}
