import KeyboardCore
import SwiftUI

/// An accent popup above the pressed key, leaving a short fading trail.
struct PressFeedbackView: View {
    let current: PressMark?
    let theme: Theme
    let headroom: CGFloat

    @State private var marks: [PressMark] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(reduceMotion ? [current].compactMap(\.self) : marks) { mark in
                PressPopupView(mark: mark, isHeld: mark.id == current?.id, theme: theme, headroom: headroom)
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

/// Opaque while the key is held, then fades away.
private struct PressPopupView: View {
    let mark: PressMark
    let isHeld: Bool
    let theme: Theme
    let headroom: CGFloat

    @State private var hasAppeared = false

    var body: some View {
        Text(verbatim: mark.text)
            .textStyle(.keyCharacter)
            .foregroundStyle(Color(theme.foreground))
            .frame(width: mark.frame.width, height: mark.frame.height)
            .background(Color(theme.accent), in: RoundedRectangle(cornerRadius: CornerRadius.radius8))
            .opacity(isHeld || !hasAppeared ? 1 : 0)
            .animation(.easeOut(duration: KeyboardMetrics.trailFadeSeconds), value: isHeld || !hasAppeared)
            .offset(x: mark.frame.minX, y: max(mark.frame.minY - mark.frame.height, -headroom))
            .onAppear { hasAppeared = true }
    }
}
