import Foundation

/// One JSON file per kind of data in the App Group container, shared by the app and the keyboard.
public final class AppGroupFileStorage {
    public static let appGroupID = "group.app.eviseek.swipy"

    private let directory: URL?

    public init(groupID: String = AppGroupFileStorage.appGroupID) {
        directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    }

    private func url(for file: File) throws -> URL {
        guard let directory else { throw StorageError.containerUnavailable }
        return directory.appending(path: file.rawValue)
    }

    /// A missing, unreachable or corrupt file yields `nil` and is left untouched.
    private func read<Value: Decodable>(_ type: Value.Type, from file: File) -> Value? {
        guard let url = try? url(for: file), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func write(_ value: some Encodable, to file: File) throws {
        let data = try JSONEncoder().encode(value)
        try data.write(to: url(for: file), options: .atomic)
    }
}

private extension AppGroupFileStorage {
    enum File: String {
        case theme = "theme.json"
        case settings = "settings.json"
        case keyboardState = "keyboard-state.json"
        case userDictionary = "user-dictionary.json"
    }
}

extension AppGroupFileStorage: ThemeStorage {
    public func load() -> ThemeSetting {
        read(ThemeSetting.self, from: .theme) ?? .default
    }

    public func save(_ setting: ThemeSetting) throws {
        try write(setting, to: .theme)
    }
}

extension AppGroupFileStorage: SettingsStorage {
    public func load() -> KeyboardSettings {
        read(KeyboardSettings.self, from: .settings) ?? KeyboardSettings()
    }

    public func save(_ settings: KeyboardSettings) throws {
        try write(settings, to: .settings)
    }
}

extension AppGroupFileStorage: KeyboardStateStorage {
    public func load() -> KeyboardState {
        read(KeyboardState.self, from: .keyboardState) ?? KeyboardState()
    }

    public func save(_ state: KeyboardState) throws {
        try write(state, to: .keyboardState)
    }
}

extension AppGroupFileStorage: UserDictionaryStorage {
    public func words(language: Language) -> [String] {
        read([String: [String]].self, from: .userDictionary)?[language.rawValue] ?? []
    }

    public func add(_ word: String, language: Language) throws {
        let word = UserWord.normalized(word, language: language)
        guard !word.isEmpty else { return }
        try updateWords(language: language) { words in
            if !words.contains(word) { words.append(word) }
        }
    }

    public func remove(_ word: String, language: Language) throws {
        let word = UserWord.normalized(word, language: language)
        try updateWords(language: language) { words in
            words.removeAll { $0 == word }
        }
    }

    /// Both processes write this file, so it is re-read right before every change.
    private func updateWords(language: Language, change: (inout [String]) -> Void) throws {
        var dictionary = try currentDictionary()
        var words = dictionary[language.rawValue] ?? []
        change(&words)
        dictionary[language.rawValue] = words
        try write(dictionary, to: .userDictionary)
    }

    /// Throws when an existing file can't be read, so a passing read failure never wipes saved words.
    /// A corrupt file counts as empty and is replaced by this save.
    private func currentDictionary() throws -> [String: [String]] {
        let url = try url(for: .userDictionary)
        guard FileManager.default.fileExists(atPath: url.path()) else { return [:] }
        let data = try Data(contentsOf: url)
        return (try? JSONDecoder().decode([String: [String]].self, from: data)) ?? [:]
    }
}
