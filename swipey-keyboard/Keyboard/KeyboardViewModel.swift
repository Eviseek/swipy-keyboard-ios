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

    /// The character key being held down.
    var longPressedKey: KeySpec?

    let editor: TextEditing
    private let themeStorage: ThemeStorage
    private let settingsStorage: SettingsStorage
    private let stateStorage: KeyboardStateStorage
    private let onNextKeyboard: () -> Void
    /// The text right after the keyboard added a space, to recognise `3. 1`.
    private var autoSpaceContext: TextContext?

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
        longPressedKey = nil
        updateShift(for: editor.context())
        onAppearanceChanged(isDark: isDark)
    }

    func onAppearanceChanged(isDark: Bool) {
        theme = themeStorage.load().theme(isDark: isDark)
    }

    /// The host's text or cursor changed.
    func onTextChanged() {
        updateShift(for: editor.context())
    }

    func onTap(_ key: KeySpec) {
        switch key.role {
        case .letter, .comma, .period, .space, .returnKey:
            type(key)
        case .delete:
            perform([.deleteBackward(count: 1)])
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

    /// Applies edits and re-evaluates the capital for the text they lead to.
    func perform(_ edits: [TextEdit]) {
        guard !edits.isEmpty else { return }
        let result = editor.context().applying(edits)
        editor.apply(edits)
        updateShift(for: result)
    }

    func switchLanguage() {
        language = language == .english ? .czech : .english
        var state = stateStorage.load()
        state.activeLanguage = language
        // Without Full Access nothing can be saved; the language then lasts until the keyboard closes.
        try? stateStorage.save(state)
    }

    private func type(_ key: KeySpec) {
        guard let text = key.typedText else { return }
        let context = editor.context()
        let typed = context.applying(.insert(text))
        let extra = SmartPunctuation.edits(
            afterTyping: text,
            in: typed,
            settings: settings,
            traits: editor.traits(),
            afterAutoSpace: context == autoSpaceContext
        )
        let result = typed.applying(extra)
        // Only a space that follows a typed mark counts, not the one from a double-space period.
        let addedAutoSpace = extra.last == .insert(" ") || extra.last == .insert(text + " ")
        autoSpaceContext = addedAutoSpace ? result : nil
        perform([.insert(text)] + extra)
    }

    private func updateShift(for context: TextContext) {
        shift = SmartPunctuation.shouldShift(for: context, traits: editor.traits()) ? .on : .off
    }
}
