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

    private func remember(_ emoji: String) {
        recentEmoji = RecentEmoji.adding(emoji, to: recentEmoji)
        var state = stateStorage.load()
        state.recentEmoji = recentEmoji
        // Without Full Access the list only lasts until the keyboard closes.
        try? stateStorage.save(state)
    }
}
