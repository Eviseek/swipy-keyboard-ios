import SwiftUI

/// Keyboard text doesn't scale with Dynamic Type: keys have a fixed size, like the system keyboard.
struct AppTextStyle {
    let font: Font

    static let keyCharacter = AppTextStyle(font: .system(size: 25))
    static let keyAction = AppTextStyle(font: .system(size: 16, weight: .medium))
    static let keySymbol = AppTextStyle(font: .system(size: 20))
    static let emoji = AppTextStyle(font: .system(size: 34))
    static let emojiTab = AppTextStyle(font: .system(size: 18, weight: .light))
    static let suggestion = AppTextStyle(font: .system(size: 17))
}

extension View {
    func textStyle(_ style: AppTextStyle) -> some View {
        font(style.font)
    }
}
