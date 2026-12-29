import CoreGraphics
import KeyboardCore

extension KeyboardViewModel {
    func onTouch(_ event: TouchEvent, geometry: KeyboardGeometry) {
        // Typing, deleting and cursor moves start the suggestion list over. The start of a swipe doesn't:
        // it may turn out to be the next step up or down the list. Swipe left does it itself, because it
        // first needs to know what the last swipe put in.
        switch event {
        case .swipeBegan, .swipeUp, .swipeDown, .swipeLeft: break
        default: cycler.reset()
        }
        switch event {
        case .tap(let key):
            onTap(key)
        case .swipeBegan:
            highlightMiddleRow()
        case .swipeLeft:
            deleteWordOrReplacement()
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
            showLongPressStrip(LongPressStrip(pressing: key, in: geometry))
        case .longPressMoved(let x):
            longPressStrip?.select(atX: x)
        case .longPressEnded:
            insertSelectedTile()
        case .repeatDelete(.character):
            performTyping([.deleteBackward(count: 1)])
        case .repeatDelete(.word):
            performTyping(TextActions.deletePreviousWord(in: editor.context()))
        }
    }

    /// Another finger landed while this one was still down. Shift held for the next key asks for a capital,
    /// so it never turns off a shift that is already on.
    func onInterruptedTouch(_ event: TouchEvent, geometry: KeyboardGeometry) {
        if case .tap(let key) = event, key.role == .shift, keepsShiftWhenHeld { return }
        onTouch(event, geometry: geometry)
    }

    private func insertSelectedTile() {
        guard let text = longPressStrip?.selectedText else { return }
        longPressStrip = nil
        onTap(KeySpec(role: .letter(text)))
    }

    /// Stays inside the text the host reveals, so an empty context does nothing.
    private func moveCursor(by offset: Int) {
        let context = editor.context()
        let clamped = min(max(offset, -context.before.count), context.after.count)
        guard clamped != 0 else { return }
        perform([.moveCursor(by: clamped)])
    }
}
