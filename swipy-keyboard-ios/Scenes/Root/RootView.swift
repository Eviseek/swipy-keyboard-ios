import SwiftUI

struct RootView: View {
    let container: Container

    @State private var selection = AppTab.settings
    /// Shows the setup guide once, on the first launch.
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some View {
        TabView(selection: $selection) {
            settingsTab
            themesTab
            wordListTab
        }
        .sheet(isPresented: isOnboardingPresented) { onboardingSheet }
    }

    private var settingsTab: some View {
        NavigationStack {
            SettingsView(viewModel: SettingsViewModel(settingsStorage: container.settingsStorage))
        }
        .tabItem { Label { Text(.tabSettings) } icon: { Image(systemName: "gearshape") } }
        .tag(AppTab.settings)
    }

    private var themesTab: some View {
        NavigationStack {
            ThemesView(viewModel: ThemesViewModel(themeStorage: container.themeStorage))
        }
        .tabItem { Label { Text(.tabThemes) } icon: { Image(systemName: "paintpalette") } }
        .tag(AppTab.themes)
    }

    private var wordListTab: some View {
        NavigationStack {
            WordListView(viewModel: WordListViewModel(userDictionary: container.userDictionary))
        }
        .tabItem { Label { Text(.tabWordList) } icon: { Image(systemName: "character.book.closed") } }
        .tag(AppTab.wordList)
    }

    private var isOnboardingPresented: Binding<Bool> {
        Binding(get: { !hasSeenOnboarding }, set: { hasSeenOnboarding = !$0 })
    }

    private var onboardingSheet: some View {
        NavigationStack {
            OnboardingView(viewModel: OnboardingViewModel())
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button { hasSeenOnboarding = true } label: { Text(.commonDone) }
                    }
                }
        }
    }
}

#if DEBUG
#Preview {
    RootView(container: .preview)
}
#endif
