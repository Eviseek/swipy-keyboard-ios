#if DEBUG
import KeyboardCore
import SwiftUI

/// Shows KeyboardCore behaviour in previews, since the package itself has no SwiftUI.
private struct StorageRoundTripView: View {
    let storage: ThemeStorage

    private let saved = ThemeSetting(light: .defaultLight, dark: .defaultDark)

    var body: some View {
        Text(verbatim: result)
            .padding(Spacing.space16)
    }

    private var result: String {
        do {
            try storage.save(saved)
            return storage.load() == saved ? "Theme round trip: equal" : "Theme round trip: DIFFERENT"
        } catch {
            return "Theme round trip failed: \(error)"
        }
    }
}

#Preview("Storage: App Group files") {
    StorageRoundTripView(storage: AppGroupFileStorage())
}
#endif
