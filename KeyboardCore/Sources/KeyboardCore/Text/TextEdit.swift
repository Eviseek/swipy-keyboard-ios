/// One change to the text. All counts are in `Character`s.
public nonisolated enum TextEdit: Sendable, Equatable {
    case moveCursor(by: Int)
    case deleteBackward(count: Int)
    case insert(String)
}
