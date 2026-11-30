import SwiftUI

@main
struct swipy_keyboard_iosApp: App {
    @State private var container = Container.live()

    var body: some Scene {
        WindowGroup {
            RootView(container: container)
        }
    }
}
