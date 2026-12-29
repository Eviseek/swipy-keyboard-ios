public nonisolated struct Theme: Sendable, Codable, Equatable {
    public var background: RGBAColor
    public var foreground: RGBAColor
    public var accent: RGBAColor
    /// Behind the row with the space bar, a touch lighter or darker than `background`.
    public var bottomRow: RGBAColor
    /// Behind the middle row for a moment when a swipe begins.
    public var swipeHighlight: RGBAColor

    public init(
        background: RGBAColor,
        foreground: RGBAColor,
        accent: RGBAColor,
        bottomRow: RGBAColor,
        swipeHighlight: RGBAColor
    ) {
        self.background = background
        self.foreground = foreground
        self.accent = accent
        self.bottomRow = bottomRow
        self.swipeHighlight = swipeHighlight
    }

    public static let defaultLight = Theme(
        background: RGBAColor(red: 0.93, green: 0.94, blue: 0.95),
        foreground: RGBAColor(red: 0.09, green: 0.09, blue: 0.11),
        accent: RGBAColor(red: 0.98, green: 0.55, blue: 0.20),
        bottomRow: RGBAColor(red: 0.87, green: 0.88, blue: 0.90),
        swipeHighlight: RGBAColor(red: 0.85, green: 0.86, blue: 0.88)
    )

    public static let defaultDark = Theme(
        background: RGBAColor(red: 0.11, green: 0.11, blue: 0.12),
        foreground: RGBAColor(red: 0.95, green: 0.95, blue: 0.96),
        accent: RGBAColor(red: 0.93, green: 0.45, blue: 0.14),
        bottomRow: RGBAColor(red: 0.17, green: 0.17, blue: 0.18),
        swipeHighlight: RGBAColor(red: 0.19, green: 0.19, blue: 0.20)
    )

    private enum CodingKeys: String, CodingKey {
        case background, foreground, accent, bottomRow, swipeHighlight
    }

    /// Themes saved before `bottomRow` or `swipeHighlight` existed have no such key: derive it from
    /// the background, so the saved theme still loads instead of falling back to the default.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        background = try container.decode(RGBAColor.self, forKey: .background)
        foreground = try container.decode(RGBAColor.self, forKey: .foreground)
        accent = try container.decode(RGBAColor.self, forKey: .accent)
        bottomRow = try container.decodeIfPresent(RGBAColor.self, forKey: .bottomRow)
            ?? background.shade(by: 0.06)
        // A little stronger than the bottom row, because it only shows for a moment.
        swipeHighlight = try container.decodeIfPresent(RGBAColor.self, forKey: .swipeHighlight)
            ?? background.shade(by: 0.08)
    }
}

nonisolated extension RGBAColor {
    /// Slightly darker on a light color, slightly lighter on a dark one.
    func shade(by step: Double) -> RGBAColor {
        let isLight = (red + green + blue) / 3 > 0.5
        let shift = { (channel: Double) in min(max(channel + (isLight ? -step : step), 0), 1) }
        return RGBAColor(red: shift(red), green: shift(green), blue: shift(blue), alpha: alpha)
    }
}
