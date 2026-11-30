import KeyboardCore
import SwiftUI

/// Draws one key. It handles no touches: the keyboard's single touch surface does that.
struct KeyView: View {
    let face: KeyFace
    let accessibilityLabel: LocalizedStringResource?
    let theme: Theme
    let onActivate: () -> Void

    var body: some View {
        labeled
            .foregroundStyle(Color(theme.foreground))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isKeyboardKey)
            .accessibilityAction(.default, onActivate)
    }

    @ViewBuilder private var labeled: some View {
        if let accessibilityLabel {
            faceView.accessibilityLabel(Text(accessibilityLabel))
        } else if case .character(let text) = face {
            faceView.accessibilityLabel(Text(verbatim: text))
        } else {
            faceView
        }
    }

    @ViewBuilder private var faceView: some View {
        switch face {
        case .character(let text):
            Text(verbatim: text).textStyle(.keyCharacter)
        case .title(let text):
            Text(verbatim: text).textStyle(.keyAction).lineLimit(1)
        case .symbol(let name):
            Image(systemName: name).textStyle(.keySymbol)
        }
    }
}
