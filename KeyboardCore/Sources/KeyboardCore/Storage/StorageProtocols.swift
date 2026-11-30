public protocol ThemeStorage {
    func load() -> ThemeSetting
    func save(_ setting: ThemeSetting) throws
}

public protocol SettingsStorage {
    func load() -> KeyboardSettings
    func save(_ settings: KeyboardSettings) throws
}

public protocol KeyboardStateStorage {
    func load() -> KeyboardState
    func save(_ state: KeyboardState) throws
}

/// Words the user added, per language. Stored lowercased; lookup ignores case.
public protocol UserDictionaryStorage {
    func words(language: Language) -> [String]
    func add(_ word: String, language: Language) throws
    func remove(_ word: String, language: Language) throws
}
