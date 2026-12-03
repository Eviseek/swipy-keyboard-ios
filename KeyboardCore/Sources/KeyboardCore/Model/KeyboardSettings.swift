/// User preferences. Written by the containing app only.
public nonisolated struct KeyboardSettings: Sendable, Codable, Equatable {
    /// Only the languages the user changed from their default are stored.
    public var layoutVariants: [Language: LayoutVariant]
    public var smartPunctuation: Bool
    public var commaKey: Bool
    public var suggestionBarVisible: Bool
    /// Suggest the next word after a space, not only completions of the word being typed.
    public var nextWordPredictions: Bool
    /// Moves the long-press popup up (negative) or down (positive), in points.
    public var popupVerticalOffset: Double

    public init(
        layoutVariants: [Language: LayoutVariant] = [:],
        smartPunctuation: Bool = true,
        commaKey: Bool = false,
        suggestionBarVisible: Bool = true,
        nextWordPredictions: Bool = true,
        popupVerticalOffset: Double = 0
    ) {
        self.layoutVariants = layoutVariants
        self.smartPunctuation = smartPunctuation
        self.commaKey = commaKey
        self.suggestionBarVisible = suggestionBarVisible
        self.nextWordPredictions = nextWordPredictions
        self.popupVerticalOffset = popupVerticalOffset
    }

    public func layoutVariant(for language: Language) -> LayoutVariant {
        guard let chosen = layoutVariants[language], language.layoutVariants.contains(chosen) else {
            return language.layoutVariants.first ?? .qwerty
        }
        return chosen
    }

    public mutating func setLayoutVariant(_ variant: LayoutVariant, for language: Language) {
        layoutVariants[language] = variant
    }
}

nonisolated extension KeyboardSettings {
    private enum CodingKeys: String, CodingKey {
        case layoutVariants, smartPunctuation, commaKey, suggestionBarVisible, nextWordPredictions, popupVerticalOffset
        /// Before layouts were chosen per language. Read only, so saved settings survive the update.
        case czechVariant
    }

    /// A missing key falls back to its default, so a settings file from an older version
    /// keeps every value it has instead of failing to load and resetting all of them.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = KeyboardSettings()
        var layoutVariants = try container.decodeIfPresent([Language: LayoutVariant].self, forKey: .layoutVariants)
        if layoutVariants == nil, let czech = try container.decodeIfPresent(LayoutVariant.self, forKey: .czechVariant) {
            layoutVariants = [.czech: czech]
        }
        self.init(
            layoutVariants: layoutVariants ?? defaults.layoutVariants,
            smartPunctuation: try container.decodeIfPresent(Bool.self, forKey: .smartPunctuation) ?? defaults.smartPunctuation,
            commaKey: try container.decodeIfPresent(Bool.self, forKey: .commaKey) ?? defaults.commaKey,
            suggestionBarVisible: try container.decodeIfPresent(Bool.self, forKey: .suggestionBarVisible)
                ?? defaults.suggestionBarVisible,
            nextWordPredictions: try container.decodeIfPresent(Bool.self, forKey: .nextWordPredictions)
                ?? defaults.nextWordPredictions,
            popupVerticalOffset: try container.decodeIfPresent(Double.self, forKey: .popupVerticalOffset)
                ?? defaults.popupVerticalOffset
        )
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(layoutVariants, forKey: .layoutVariants)
        try container.encode(smartPunctuation, forKey: .smartPunctuation)
        try container.encode(commaKey, forKey: .commaKey)
        try container.encode(suggestionBarVisible, forKey: .suggestionBarVisible)
        try container.encode(nextWordPredictions, forKey: .nextWordPredictions)
        try container.encode(popupVerticalOffset, forKey: .popupVerticalOffset)
    }
}
