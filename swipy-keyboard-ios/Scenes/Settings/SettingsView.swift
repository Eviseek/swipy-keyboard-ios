import SwiftUI

/// Placeholder until the real screen is built.
struct SettingsView: View {
    var body: some View {
        ContentUnavailableView { Text(.commonComingSoon) }
            .navigationTitle(Text(.tabSettings))
    }
}

#Preview {
    NavigationStack { SettingsView() }
}
