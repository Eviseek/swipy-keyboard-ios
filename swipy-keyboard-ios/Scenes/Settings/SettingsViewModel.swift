import KeyboardCore
import Observation

@Observable final class SettingsViewModel {
    /// Every change is saved right away.
    var settings = KeyboardSettings() {
        didSet { save() }
    }
    var error: AppError?

    private let settingsStorage: SettingsStorage
    private var savedSettings = KeyboardSettings()

    init(settingsStorage: SettingsStorage) {
        self.settingsStorage = settingsStorage
    }

    /// Languages with more than one layout to choose from.
    var languagesWithLayoutChoice: [Language] {
        Language.allCases.filter { $0.layoutVariants.count > 1 }
    }

    func load() {
        savedSettings = settingsStorage.load()
        settings = savedSettings
    }

    private func save() {
        // Loading assigns the saved value, which must not write the file again.
        guard settings != savedSettings else { return }
        do {
            try settingsStorage.save(settings)
            savedSettings = settings
        } catch {
            self.error = AppError(error)
        }
    }
}
