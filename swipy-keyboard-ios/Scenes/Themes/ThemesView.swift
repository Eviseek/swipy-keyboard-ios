import KeyboardCore
import SwiftUI

struct ThemesView: View {
    @State private var viewModel: ThemesViewModel

    init(viewModel: ThemesViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Form {
            modeSection
            themeSection(
                viewModel.useSeparateDarkTheme ? .themesLightHeader : .themesSingleHeader,
                theme: $viewModel.light
            )
            if viewModel.useSeparateDarkTheme {
                themeSection(.themesDarkHeader, theme: $viewModel.dark)
            }
            saveSection
        }
        .animation(.default, value: viewModel.useSeparateDarkTheme)
        .navigationTitle(Text(.tabThemes))
        .task { viewModel.load() }
        .errorAlert($viewModel.error)
    }

    private var modeSection: some View {
        Section {
            Toggle(isOn: $viewModel.useSeparateDarkTheme) { Text(.themesSeparateDark) }
        }
    }

    private func themeSection(_ title: LocalizedStringResource, theme: Binding<Theme>) -> some View {
        Section {
            ThemeSampleView(theme: theme.wrappedValue)
            ColorPicker(selection: theme.background.swiftUIColor, supportsOpacity: false) {
                Text(.themesBackground)
            }
            ColorPicker(selection: theme.bottomRow.swiftUIColor, supportsOpacity: false) {
                Text(.themesBottomRow)
            }
            ColorPicker(selection: theme.swipeHighlight.swiftUIColor, supportsOpacity: false) {
                Text(.themesSwipeHighlight)
            }
            ColorPicker(selection: theme.foreground.swiftUIColor, supportsOpacity: false) {
                Text(.themesForeground)
            }
            ColorPicker(selection: theme.accent.swiftUIColor, supportsOpacity: false) {
                Text(.themesAccent)
            }
        } header: {
            Text(title)
        }
    }

    private var saveSection: some View {
        Section {
            AsyncButton(action: viewModel.save) { Text(.commonSave) }
                .disabled(!viewModel.hasChanges)
        } footer: {
            if let warning = viewModel.contrastWarning {
                Label { Text(warning) } icon: { Image(systemName: "exclamationmark.triangle") }
            }
        }
    }
}

#if DEBUG
#Preview("Separate dark theme") {
    NavigationStack {
        ThemesView(viewModel: ThemesViewModel(themeStorage: FakeThemeStorage()))
    }
}

#Preview("One theme") {
    NavigationStack {
        ThemesView(viewModel: ThemesViewModel(
            themeStorage: FakeThemeStorage(setting: ThemeSetting(light: .defaultLight))
        ))
    }
}

#Preview("Low contrast") {
    NavigationStack {
        ThemesView(viewModel: ThemesViewModel(themeStorage: FakeThemeStorage(setting: .lowContrast)))
    }
}

private extension ThemeSetting {
    static var lowContrast: ThemeSetting {
        var theme = Theme.defaultLight
        theme.foreground = theme.background
        return ThemeSetting(light: theme)
    }
}
#endif
