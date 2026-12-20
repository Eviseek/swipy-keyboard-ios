import KeyboardCore

extension KeyboardViewModel {
    /// Letters, globe and delete inside the panel.
    func onPanelKey(_ key: KeySpec) {
        cycler.reset()
        onTap(key)
    }
}
