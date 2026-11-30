import SwiftUI

/// Placeholder until the real screen is built.
struct SettingsView: View {
    var body: some View {
        ContentUnavailableView {
            Text(.commonComingSoon)
        } actions: {
            #if DEBUG
            NavigationLink { SpellCheckerSpikeView() } label: { Text(verbatim: "Debug: spell checker") }
            #endif
        }
        .navigationTitle(Text(.tabSettings))
    }
}

#Preview {
    NavigationStack { SettingsView() }
}
