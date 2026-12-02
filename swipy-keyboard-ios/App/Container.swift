import KeyboardCore

/// Builds and owns the containing app's services.
final class Container {
    let themeStorage: ThemeStorage
    let settingsStorage: SettingsStorage
    let userDictionary: UserDictionaryStorage

    init(themeStorage: ThemeStorage, settingsStorage: SettingsStorage, userDictionary: UserDictionaryStorage) {
        self.themeStorage = themeStorage
        self.settingsStorage = settingsStorage
        self.userDictionary = userDictionary
    }

    static func live() -> Container {
        let storage = AppGroupFileStorage()
        return Container(themeStorage: storage, settingsStorage: storage, userDictionary: storage)
    }

    #if DEBUG
    static let preview = Container(
        themeStorage: FakeThemeStorage(),
        settingsStorage: FakeSettingsStorage(),
        userDictionary: FakeUserDictionaryStorage(wordsByLanguage: [.english: ["vibez"], .czech: ["čau"]])
    )
    #endif
}
