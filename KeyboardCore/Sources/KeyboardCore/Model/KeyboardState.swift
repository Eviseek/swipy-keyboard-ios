/// What the keyboard remembers between appearances. Written by the extension only.
public nonisolated struct KeyboardState: Sendable, Codable, Equatable {
    public var activeLanguage: Language
    /// In the order the emoji panel shows them.
    public var recentEmoji: [String]
    /// The same emoji, most recently used first. Decides which one drops off when the list is full.
    public var recentEmojiUseOrder: [String]

    public init(activeLanguage: Language = .english, recentEmoji: [String] = [], recentEmojiUseOrder: [String] = []) {
        self.activeLanguage = activeLanguage
        self.recentEmoji = recentEmoji
        self.recentEmojiUseOrder = recentEmojiUseOrder
    }
}

nonisolated extension KeyboardState {
    private enum CodingKeys: String, CodingKey {
        case activeLanguage, recentEmoji, recentEmojiUseOrder
    }

    /// A missing or unreadable value falls back to its default on its own, so a state file from another
    /// version keeps everything it can instead of failing to load and resetting the language and emoji.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = KeyboardState()
        self.init(
            activeLanguage: (try? container.decodeIfPresent(Language.self, forKey: .activeLanguage))
                ?? defaults.activeLanguage,
            recentEmoji: (try? container.decodeIfPresent([String].self, forKey: .recentEmoji)) ?? defaults.recentEmoji,
            recentEmojiUseOrder: (try? container.decodeIfPresent([String].self, forKey: .recentEmojiUseOrder))
                ?? defaults.recentEmojiUseOrder
        )
    }
}
