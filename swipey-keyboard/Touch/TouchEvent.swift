import KeyboardCore

nonisolated enum TouchEvent: Sendable, Equatable {
    case tap(KeySpec)
    /// The finger has just traveled far enough to be swiping; what the swipe does is known on lift.
    /// Sent only for swipes that start above the bottom row.
    case swipeBegan
    case swipeLeft
    case swipeRight
    case swipeUp
    case swipeDown
    case spaceSwipeLeft
    case spaceSwipeRight
    /// Cursor steps since the previous drag event.
    case spaceDrag(offsetCharacters: Int)
    case longPressBegan(KeySpec)
    case longPressMoved(xPosition: Double)
    case longPressEnded
    /// One step of a held delete key.
    case repeatDelete(DeleteUnit)
}
