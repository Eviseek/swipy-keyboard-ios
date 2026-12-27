import KeyboardCore
import SwiftUI

/// A few keys drawn in the theme's colors: one pressed, the middle row lit as during a swipe,
/// and a strip of the bottom row.
struct ThemeSampleView: View {
    let theme: Theme

    private let topLetters = ["Q", "W", "E", "R", "T", "Y"]
    private let middleLetters = ["A", "S", "D", "F", "G", "H"]
    private let pressedLetter = "E"

    var body: some View {
        VStack(spacing: Spacing.space4) {
            letterRow(topLetters)
            letterRow(middleLetters)
                // Without a shape, the form rounds the ends of the band on iOS 27.
                .background(Color(theme.swipeHighlight), in: Rectangle())
            bottomRow
        }
        .foregroundStyle(Color(theme.foreground))
        // The rows add their own side padding, so the highlight can reach the edges.
        .padding(.vertical, Spacing.space8)
        .background(Color(theme.background), in: RoundedRectangle(cornerRadius: CornerRadius.radius12))
        .accessibilityElement()
        .accessibilityLabel(Text(.themesSample))
    }

    private func letterRow(_ letters: [String]) -> some View {
        HStack(spacing: Spacing.space4) {
            ForEach(letters, id: \.self) { letter in
                Text(verbatim: letter)
                    .textStyle(.sampleKey)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.space8)
                    .background(
                        letter == pressedLetter ? Color(theme.accent) : .clear,
                        in: RoundedRectangle(cornerRadius: CornerRadius.radius8)
                    )
            }
        }
        .padding(.horizontal, Spacing.space8)
    }

    private var bottomRow: some View {
        HStack(spacing: Spacing.space4) {
            bottomKey("globe")
            bottomKey("space")
                .layoutPriority(1)
            bottomKey("return")
        }
        .textStyle(.sampleKey)
        .padding(.horizontal, Spacing.space8)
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
