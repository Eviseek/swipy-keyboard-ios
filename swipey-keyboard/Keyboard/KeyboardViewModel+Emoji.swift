import KeyboardCore

extension KeyboardViewModel {
    func onEmoji(_ emoji: String) {
        cycler.reset()
        performTyping([.insert(emoji)])
        remember(emoji)
    }

    /// Letters, globe and delete inside the panel.
    func onPanelKey(_ key: KeySpec) {
        cycler.reset()
        onTap(key)
    }

    /// Called when the panel closes, so new emoji show up only then.
    func refreshRecentEmoji() {
        recentEmoji = latestRecentEmoji
    }

    /// Saves at once, so nothing is lost if the keyboard goes away with the panel open,
    /// but leaves `recentEmoji` alone: the open panel's list must not move under the finger.
    private func remember(_ emoji: String) {
        latestRecentEmoji = RecentEmoji.adding(emoji, to: latestRecentEmoji)
        var state = stateStorage.load()
        state.recentEmoji = latestRecentEmoji
        // Without Full Access the list only lasts until the keyboard closes.
        try? stateStorage.save(state)
    }
}
