import KeyboardCore
import SwiftUI

struct SettingsView: View {
    @State private var viewModel: SettingsViewModel

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Form {
            setupSection
            layoutSection
            typingSection
            popupSection
            debugSection
            creditsSection
        }
        .navigationTitle(Text(.tabSettings))
        .task { viewModel.load() }
        .errorAlert($viewModel.error)
    }

    private var setupSection: some View {
        Section {
            NavigationLink {
                OnboardingView(viewModel: OnboardingViewModel())
            } label: {
                Text(.settingsSetUpKeyboard)
            }
        }
    }

    private var layoutSection: some View {
        Section {
            ForEach(viewModel.languagesWithLayoutChoice, id: \.self) { language in
                layoutPicker(for: language)
            }
            Toggle(isOn: $viewModel.settings.commaKey) { Text(.settingsCommaKey) }
        }
    }

    private func layoutPicker(for language: Language) -> some View {
        Picker(selection: layoutVariant(for: language)) {
            ForEach(language.layoutVariants, id: \.self) { variant in
                Text(verbatim: variant.rawValue.uppercased()).tag(variant)
            }
        } label: {
            Text(.settingsLanguageLayout(language.displayName))
        }
    }

    /// Hand-rolled because reading falls back to the language's default layout.
    private func layoutVariant(for language: Language) -> Binding<LayoutVariant> {
        Binding(
            get: { viewModel.settings.layoutVariant(for: language) },
            set: { viewModel.settings.setLayoutVariant($0, for: language) }
        )
    }

    private var typingSection: some View {
        Section {
            Toggle(isOn: $viewModel.settings.smartPunctuation) { Text(.settingsSmartPunctuation) }
            Toggle(isOn: $viewModel.settings.suggestionBarVisible) { Text(.settingsSuggestionBar) }
            Toggle(isOn: $viewModel.settings.nextWordPredictions) { Text(.settingsNextWordPredictions) }
                .disabled(!viewModel.settings.suggestionBarVisible)
        } footer: {
            Text(.settingsSmartPunctuationFooter)
        }
    }

    private var popupSection: some View {
        Section {
            VStack(alignment: .leading, spacing: Spacing.space8) {
                LabeledContent {
                    Text(viewModel.settings.popupVerticalOffset, format: .number)
                } label: {
                    Text(.settingsPopupPosition)
                }
                popupSlider
            }
        } footer: {
            Text(.settingsPopupPositionFooter)
        }
    }

    private var popupSlider: some View {
        Slider(value: $viewModel.settings.popupVerticalOffset, in: -60...60, step: 5) {
            Text(.settingsPopupPosition)
        }
    }

    private var creditsSection: some View {
        Section {} footer: {
            Text(.settingsWordListCredit)
        }
    }

    @ViewBuilder private var debugSection: some View {
        #if DEBUG
        Section {
            NavigationLink { SpellCheckerSpikeView() } label: { Text(verbatim: "Debug: spell checker") }
        }
        #endif
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        SettingsView(viewModel: SettingsViewModel(settingsStorage: Container.preview.settingsStorage))
    }
}
#endif
