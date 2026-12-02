/// User preferences. Written by the containing app only.
public nonisolated struct KeyboardSettings: Sendable, Codable, Equatable {
    public var czechVariant: CzechLayoutVariant
    public var smartPunctuation: Bool
    public var commaKey: Bool
    public var suggestionBarVisible: Bool
    /// Moves the long-press popup up (negative) or down (positive), in points.
    public var popupVerticalOffset: Double

    public init(
        czechVariant: CzechLayoutVariant = .qwerty,
        smartPunctuation: Bool = true,
        commaKey: Bool = false,
        suggestionBarVisible: Bool = true,
        popupVerticalOffset: Double = 0
    ) {
        self.czechVariant = czechVariant
        self.smartPunctuation = smartPunctuation
        self.commaKey = commaKey
        self.suggestionBarVisible = suggestionBarVisible
        self.popupVerticalOffset = popupVerticalOffset
    }
}
