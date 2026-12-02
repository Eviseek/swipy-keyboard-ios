import SwiftUI

struct RootView: View {
    let container: Container

    @State private var selection = AppTab.settings

    var body: some View {
        TabView(selection: $selection) {
            settingsTab
            themesTab
            wordListTab
        }
    }

    private var settingsTab: some View {
        NavigationStack { SettingsView() }
            .tabItem { Label { Text(.tabSettings) } icon: { Image(systemName: "gearshape") } }
            .tag(AppTab.settings)
    }

    private var themesTab: some View {
        NavigationStack { ThemesView() }
            .tabItem { Label { Text(.tabThemes) } icon: { Image(systemName: "paintpalette") } }
            .tag(AppTab.themes)
    }

    private var wordListTab: some View {
        NavigationStack { WordListView() }
            .tabItem { Label { Text(.tabWordList) } icon: { Image(systemName: "character.book.closed") } }
            .tag(AppTab.wordList)
    }
}

#if DEBUG
#Preview {
    RootView(container: .preview)
}
#endif
