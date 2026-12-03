import KeyboardCore
import SwiftUI

/// A few keys drawn in the theme's colors, one of them pressed, above a strip of the bottom row.
struct ThemeSampleView: View {
    let theme: Theme

    private let letters = ["Q", "W", "E", "R", "T", "Y"]
    private let pressedIndex = 2

    var body: some View {
        VStack(spacing: Spacing.space4) {
            letterRow
            bottomRow
        }
        .foregroundStyle(Color(theme.foreground))
        .padding(Spacing.space8)
        .background(Color(theme.background), in: RoundedRectangle(cornerRadius: CornerRadius.radius12))
        .accessibilityElement()
        .accessibilityLabel(Text(.themesSample))
    }

    private var letterRow: some View {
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
    }

    private var bottomRow: some View {
        HStack(spacing: Spacing.space4) {
            bottomKey("globe")
            bottomKey("space")
                .layoutPriority(1)
            bottomKey("return")
        }
        .textStyle(.sampleKey)
    }

    private func bottomKey(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.space8)
            .background(Color(theme.bottomRow), in: RoundedRectangle(cornerRadius: CornerRadius.radius8))
    }
}

#Preview {
    VStack(spacing: Spacing.space16) {
        ThemeSampleView(theme: .defaultLight)
        ThemeSampleView(theme: .defaultDark)
    }
    .padding(Spacing.space16)
}
