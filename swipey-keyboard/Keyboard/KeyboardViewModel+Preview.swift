#if DEBUG
import KeyboardCore

extension KeyboardViewModel {
    static func preview(
        language: Language = .english,
        isDark: Bool = false
    ) -> KeyboardViewModel {
        let viewModel = KeyboardViewModel(
            editor: FakeTextEditor(),
            candidateProvider: FakeCandidateProvider(),
            userDictionary: FakeUserDictionaryStorage(),
            themeStorage: FakeThemeStorage(),
            settingsStorage: FakeSettingsStorage(),
            stateStorage: FakeKeyboardStateStorage(state: KeyboardState(activeLanguage: language)),
            onNextKeyboard: {}
        )
        viewModel.onAppear(isDark: isDark)
        return viewModel
    }
}
#endif
