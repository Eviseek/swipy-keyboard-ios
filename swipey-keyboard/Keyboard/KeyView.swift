import KeyboardCore
import SwiftUI

/// Draws one key. It handles no touches: the keyboard's single touch surface does that.
struct KeyView: View {
    let face: KeyFace
    let accessibilityLabel: LocalizedStringResource?
    /// A key's state that its label doesn't say, such as shift off, on or locked.
    var accessibilityValue: LocalizedStringResource?
    let theme: Theme
    /// A cap behind the key, or `nil` for a flat key.
    let fill: RGBAColor?
    /// A finger is on the key: it fills with the accent color instead.
    let isPressed: Bool
    /// Long-press alternatives, offered to VoiceOver as actions.
    let variants: [String]
    /// How strongly the face shows; changes fade in and out.
    var faceOpacity = 1.0
    let onActivate: () -> Void
    let onVariant: (String) -> Void

    var body: some View {
        labeled
            .opacity(faceOpacity)
            // Appearing is instant, so the new state shows at once; only the fade back is animated.
            .animation(faceOpacity < 1 ? .easeOut(duration: KeyboardMetrics.languageNameFadeSeconds) : nil, value: faceOpacity)
            .foregroundStyle(Color(theme.foreground))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(background, in: RoundedRectangle(cornerRadius: CornerRadius.radius6))
            // Lights up at once on touch, fades back on lift. A color change, so Reduce Motion keeps it.
            .animation(isPressed ? nil : .easeOut(duration: KeyboardMetrics.trailFadeSeconds), value: isPressed)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isKeyboardKey)
            // An empty value is not read, so keys without a state stay as they were.
            .accessibilityValue(accessibilityValue.map { Text($0) } ?? Text(verbatim: ""))
            .accessibilityAction(.default, onActivate)
            .accessibilityActions {
                ForEach(variants, id: \.self) { variant in
                    Button { onVariant(variant) } label: { Text(verbatim: variant) }
                }
            }
    }

    private var background: Color {
        if isPressed { return Color(theme.accent) }
        return fill.map { Color($0) } ?? .clear
    }

    @ViewBuilder private var labeled: some View {
        if let accessibilityLabel {
            KeyFaceView(face: face).accessibilityLabel(Text(accessibilityLabel))
        } else if case .character(let text) = face {
            KeyFaceView(face: face).accessibilityLabel(Text(verbatim: text))
        } else {
            KeyFaceView(face: face)
        }
    }
}
