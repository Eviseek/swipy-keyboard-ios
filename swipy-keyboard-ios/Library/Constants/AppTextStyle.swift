import SwiftUI

struct AppTextStyle {
    let font: Font

    static let sampleKey = AppTextStyle(font: .title2)
    static let captionRegular = AppTextStyle(font: .footnote)
}

extension View {
    func textStyle(_ style: AppTextStyle) -> some View {
        font(style.font)
    }
}
