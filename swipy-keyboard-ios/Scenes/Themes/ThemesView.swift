import SwiftUI

/// Placeholder until the real screen is built.
struct ThemesView: View {
    var body: some View {
        ContentUnavailableView { Text(.commonComingSoon) }
            .navigationTitle(Text(.tabThemes))
    }
}

#Preview {
    NavigationStack { ThemesView() }
}
