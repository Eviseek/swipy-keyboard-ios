import Foundation
import KeyboardCore
import Observation

@Observable final class ThemesViewModel {
    /// The theme for light mode, or for both when there is no separate dark one.
    var light = Theme.defaultLight
    var dark = Theme.defaultDark
    var useSeparateDarkTheme = true
    var error: AppError?

    private let themeStorage: ThemeStorage
    private var savedSetting: ThemeSetting?

    init(themeStorage: ThemeStorage) {
        self.themeStorage = themeStorage
    }

    var draft: ThemeSetting {
        ThemeSetting(light: light, dark: useSeparateDarkTheme ? dark : nil)
    }

    var hasChanges: Bool {
        draft != savedSetting
    }

    var contrastWarning: LocalizedStringResource? {
        let themes = [draft.light, draft.dark].compactMap(\.self)
        // 3:1 is the accessibility minimum for large characters such as key letters.
        let isLow = themes.contains { $0.foreground.contrastRatio(with: $0.background) < 3 }
        return isLow ? .themesContrastWarning : nil
    }

    /// Only the first call reads the file, so returning to the tab keeps unsaved edits.
    func load() {
        guard savedSetting == nil else { return }
        let setting = themeStorage.load()
        light = setting.light
        dark = setting.dark ?? .defaultDark
        useSeparateDarkTheme = setting.dark != nil
        savedSetting = setting
    }

    func save() async {
        do {
            try themeStorage.save(draft)
            savedSetting = draft
        } catch {
            self.error = AppError(error)
        }
    }
}
