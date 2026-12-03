import KeyboardCore
import SwiftUI

/// A few keys drawn in the theme's colors, one of them pressed.
struct ThemeSampleView: View {
    let theme: Theme

    private let letters = ["Q", "W", "E", "R", "T", "Y"]
    private let pressedIndex = 2

    var body: some View {
        HStack(spacing: Spacing.space4) {
            ForEach(Array(letters.enumerated()), id: \.offset) { index, letter in
                Text(verbatim: letter)
                    .textStyle(.sampleKey)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.space8)
                    .background(
                        index == pressedIndex ? Color(theme.accent) : .clear,
                        in: RoundedRectangle(cornerRadius: CornerRadius.radius8)
                    )
            }
        }
        .foregroundStyle(Color(theme.foreground))
        .padding(Spacing.space8)
        .background(Color(theme.background), in: RoundedRectangle(cornerRadius: CornerRadius.radius12))
        .accessibilityElement()
        .accessibilityLabel(Text(.themesSample))
    }
}

#Preview {
    ThemeSampleView(theme: .defaultDark)
        .padding(Spacing.space16)
}
