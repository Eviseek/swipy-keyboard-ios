/// One theme for both appearances, or a separate optional one for dark mode.
public nonisolated struct ThemeSetting: Sendable, Codable, Equatable {
    public var light: Theme
    public var dark: Theme?

    public init(light: Theme, dark: Theme? = nil) {
        self.light = light
        self.dark = dark
    }

    /// What the keyboard uses until the user saves a setting: follows the system appearance.
    public static let `default` = ThemeSetting(light: .defaultLight, dark: .defaultDark)

    public func theme(isDark: Bool) -> Theme {
        isDark ? dark ?? light : light
    }
}
