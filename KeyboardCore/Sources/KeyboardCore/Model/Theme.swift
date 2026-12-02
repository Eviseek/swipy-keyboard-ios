public nonisolated struct Theme: Sendable, Codable, Equatable {
    public var background: RGBAColor
    public var foreground: RGBAColor
    public var accent: RGBAColor

    public init(background: RGBAColor, foreground: RGBAColor, accent: RGBAColor) {
        self.background = background
        self.foreground = foreground
        self.accent = accent
    }

    public static let defaultLight = Theme(
        background: RGBAColor(red: 0.93, green: 0.94, blue: 0.95),
        foreground: RGBAColor(red: 0.09, green: 0.09, blue: 0.11),
        accent: RGBAColor(red: 0.98, green: 0.55, blue: 0.20)
    )

    public static let defaultDark = Theme(
        background: RGBAColor(red: 0.11, green: 0.11, blue: 0.12),
        foreground: RGBAColor(red: 0.95, green: 0.95, blue: 0.96),
        accent: RGBAColor(red: 0.93, green: 0.45, blue: 0.14)
    )
}
