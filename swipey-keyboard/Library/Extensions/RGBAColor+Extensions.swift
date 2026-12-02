import KeyboardCore

nonisolated extension RGBAColor {
    /// The same color with each channel scaled toward black.
    func darkened(by amount: Double = 0.25) -> RGBAColor {
        let scale = 1 - amount
        return RGBAColor(red: red * scale, green: green * scale, blue: blue * scale, alpha: alpha)
    }
}
