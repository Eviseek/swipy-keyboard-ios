/// What the keyboard remembers between appearances. Written by the extension only.
public nonisolated struct KeyboardState: Sendable, Codable, Equatable {
    public var activeLanguage: Language
    public var recentEmoji: [String]

    public init(activeLanguage: Language = .english, recentEmoji: [String] = []) {
        self.activeLanguage = activeLanguage
        self.recentEmoji = recentEmoji
    }
}
