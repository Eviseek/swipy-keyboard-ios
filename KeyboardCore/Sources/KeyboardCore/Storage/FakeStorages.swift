#if DEBUG
public final class FakeThemeStorage: ThemeStorage {
    public var setting: ThemeSetting

    public init(setting: ThemeSetting = .default) {
        self.setting = setting
    }

    public func load() -> ThemeSetting { setting }
    public func save(_ setting: ThemeSetting) throws { self.setting = setting }
}

public final class FakeSettingsStorage: SettingsStorage {
    public var settings: KeyboardSettings

    public init(settings: KeyboardSettings = KeyboardSettings()) {
        self.settings = settings
    }

    public func load() -> KeyboardSettings { settings }
    public func save(_ settings: KeyboardSettings) throws { self.settings = settings }
}

public final class FakeKeyboardStateStorage: KeyboardStateStorage {
    public var state: KeyboardState

    public init(state: KeyboardState = KeyboardState()) {
        self.state = state
    }

    public func load() -> KeyboardState { state }
    public func save(_ state: KeyboardState) throws { self.state = state }
}

public final class FakeUserDictionaryStorage: UserDictionaryStorage {
    public var wordsByLanguage: [Language: [String]]

    public init(wordsByLanguage: [Language: [String]] = [:]) {
        self.wordsByLanguage = wordsByLanguage
    }

    public func words(language: Language) -> [String] {
        wordsByLanguage[language] ?? []
    }

    public func add(_ word: String, language: Language) throws {
        let word = UserWord.normalized(word, language: language)
        guard !word.isEmpty, !words(language: language).contains(word) else { return }
        wordsByLanguage[language, default: []].append(word)
    }

    public func remove(_ word: String, language: Language) throws {
        let word = UserWord.normalized(word, language: language)
        wordsByLanguage[language]?.removeAll { $0 == word }
    }
}
#endif
