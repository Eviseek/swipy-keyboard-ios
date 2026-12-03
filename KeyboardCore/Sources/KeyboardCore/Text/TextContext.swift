/// The text around the cursor, as far as the host app reveals it.
public nonisolated struct TextContext: Sendable, Equatable {
    public var before: String
    public var after: String

    public init(before: String = "", after: String = "") {
        self.before = before
        self.after = after
    }
}

public nonisolated extension TextContext {
    /// The context as it will look after the edit, without waiting for the host to report it.
    func applying(_ edit: TextEdit) -> TextContext {
        var result = self
        switch edit {
        case .moveCursor(let offset) where offset > 0:
            let moved = result.after.prefix(offset)
            result.before += moved
            result.after.removeFirst(moved.count)
        case .moveCursor(let offset):
            let moved = result.before.suffix(-offset)
            result.after = moved + result.after
            result.before.removeLast(moved.count)
        case .deleteBackward(let count):
            result.before.removeLast(min(count, result.before.count))
        case .insert(let text):
            result.before += text
        }
        return result
    }

    /// True when `reported` can be the same place in the text. Hosts may reveal
    /// more or less text around the cursor from one moment to the next.
    func isSamePlace(as reported: TextContext) -> Bool {
        let sameBefore = before.hasSuffix(reported.before) || reported.before.hasSuffix(before)
        let sameAfter = after.hasPrefix(reported.after) || reported.after.hasPrefix(after)
        return sameBefore && sameAfter && before.isEmpty == reported.before.isEmpty
    }

    func applying(_ edits: [TextEdit]) -> TextContext {
        edits.reduce(self) { $0.applying($1) }
    }
}
