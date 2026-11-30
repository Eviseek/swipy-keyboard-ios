import KeyboardCore

extension KeyboardViewModel {
    func onTouch(_ event: TouchEvent) {
        // Typing, deleting and cursor moves start the suggestion list over.
        if event != .swipeUp, event != .swipeDown { cycler.reset() }
        switch event {
        case .tap(let key):
            onTap(key)
        case .swipeLeft:
            perform(TextActions.deleteWord(in: editor.context()))
        case .swipeRight:
            perform(TextActions.addDot(in: editor.context()))
        case .swipeUp:
            previousSuggestion()
        case .swipeDown:
            nextSuggestion()
        case .spaceSwipeLeft, .spaceSwipeRight:
            switchLanguage()
        case .spaceDrag(let offset):
            moveCursor(by: offset)
        case .longPressBegan(let key):
            longPressedKey = key
        case .longPressMoved:
            break // Choosing from the long-press strip comes in a later change.
        case .longPressEnded:
            if let key = longPressedKey { onTap(key) }
            longPressedKey = nil
        }
    }

    /// Stays inside the text the host reveals, so an empty context does nothing.
    private func moveCursor(by offset: Int) {
        let context = editor.context()
        let clamped = min(max(offset, -context.before.count), context.after.count)
        guard clamped != 0 else { return }
        perform([.moveCursor(by: clamped)])
    }
}
