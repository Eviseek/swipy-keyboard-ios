import KeyboardCore
import SwiftUI

extension Color {
    init(_ color: RGBAColor) {
        self.init(.sRGB, red: color.red, green: color.green, blue: color.blue, opacity: color.alpha)
    }
}

extension RGBAColor {
    /// The same color as SwiftUI sees it, so a `ColorPicker` can bind to it.
    var swiftUIColor: Color {
        get { Color(self) }
        set {
            let resolved = newValue.resolve(in: EnvironmentValues())
            // Wide-gamut picks are clamped into the sRGB range the keyboard stores.
            let clamp = { (value: Float) in min(max(Double(value), 0), 1) }
            self = RGBAColor(
                red: clamp(resolved.red),
                green: clamp(resolved.green),
                blue: clamp(resolved.blue),
                alpha: clamp(resolved.opacity)
            )
        }
    }
}
