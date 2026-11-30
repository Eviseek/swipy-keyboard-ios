import Foundation
import KeyboardCore
import Observation

@Observable final class KeyboardViewModel {
    private(set) var theme = Theme.defaultLight
    private(set) var settings = KeyboardSettings()
    private(set) var language = Language.english
    private(set) var layer = LayoutLayer.letters
    private(set) var shift = ShiftState.off
    /// True when the system doesn't draw its own globe key below the keyboard.
    var includesGlobe = false

    private let editor: TextEditing
    private let themeStorage: ThemeStorage
    private let settingsStorage: SettingsStorage
    private let stateStorage: KeyboardStateStorage
    private let onNextKeyboard: () -> Void

    init(
        editor: TextEditing,
        themeStorage: ThemeStorage,
        settingsStorage: SettingsStorage,
        stateStorage: KeyboardStateStorage,
        onNextKeyboard: @escaping () -> Void
    ) {
        self.editor = editor
        self.themeStorage = themeStorage
        self.settingsStorage = settingsStorage
        self.stateStorage = stateStorage
        self.onNextKeyboard = onNextKeyboard
    }

    var layout: KeyboardLayout {
        LayoutProvider.layout(
            language: language,
            czechVariant: settings.czechVariant,
            layer: layer,
            shifted: shift == .on,
            commaKey: settings.commaKey,
            includesGlobe: includesGlobe
        )
    }

    /// Runs each time the keyboard appears, so changes made in the app are picked up.
    func onAppear(isDark: Bool) {
        settings = settingsStorage.load()
        language = stateStorage.load().activeLanguage
        layer = .letters
        onAppearanceChanged(isDark: isDark)
    }

    func onAppearanceChanged(isDark: Bool) {
        theme = themeStorage.load().theme(isDark: isDark)
    }

    func onTouch(_ event: TouchEvent) {
        switch event {
        case .tap(let key): onTap(key)
        }
    }

    func onTap(_ key: KeySpec) {
        switch key.role {
        case .letter, .comma, .period, .space, .returnKey:
            type(key)
        case .delete:
            editor.apply([.deleteBackward(count: 1)])
        case .shift:
            shift = shift == .on ? .off : .on
        case .layerSwitch(let target):
            layer = target
        case .globe:
            onNextKeyboard()
        case .emoji:
            break // The emoji panel comes in a later change.
        }
    }

    private func type(_ key: KeySpec) {
        guard let text = key.typedText else { return }
        editor.apply([.insert(text)])
        if case .letter = key.role { shift = .off }
    }
}
