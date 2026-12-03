/// The word that swipe up and down act on.
public nonisolated struct FocusedWord: Sendable, Equatable {
    public var text: String
    /// Negative when the word starts before the cursor.
    public var startOffsetFromCursor: Int
    public var length: Int
    /// True when a space follows the word and any punctuation attached to it.
    public var endsWithSpace: Bool
    /// Punctuation characters attached to the end of the word.
    public var trailingMarkCount: Int
}

public nonisolated enum WordFocus {
    /// 1. After a space: the word before it. 2. At the end of a word with no space: the word
    /// before that one. 3. Strictly inside a word: that word.
    public static func focused(in context: TextContext) -> FocusedWord? {
        focused(in: context, spanning: nil)
    }

    /// Like `focused(in:)`, but when `expected` has a space and the text ends at the focused
    /// word with exactly those characters, the result covers all of `expected` (a multi-word
    /// replacement that a swipe cycle inserted).
    public static func focused(in context: TextContext, spanning expected: String?) -> FocusedWord? {
        guard let word = plainFocused(in: context) else { return nil }
        guard let expected, expected.contains(" "), expected.count > word.length else { return word }
        let characters = Array(context.before) + Array(context.after)
        let end = context.before.count + word.startOffsetFromCursor + word.length
        let start = end - expected.count
        guard start >= 0, Array(characters[start..<end]) == Array(expected) else { return word }
        var spanned = word
        spanned.text = expected
        spanned.startOffsetFromCursor -= expected.count - word.length
        spanned.length = expected.count
        return spanned
    }

    private static func plainFocused(in context: TextContext) -> FocusedWord? {
        let characters = Array(context.before) + Array(context.after)
        let cursor = context.before.count
        // Only words with letters can be corrected or saved, not emoji or bare numbers.
        let words = WordRanges.find(in: characters).filter { characters[$0].contains(where: \.isLetter) }
        if let inside = words.first(where: { $0.lowerBound < cursor && cursor < $0.upperBound }) {
            return word(inside, characters, cursor)
        }
        var earlier = words.filter { $0.upperBound <= cursor }
        if earlier.last?.upperBound == cursor {
            earlier.removeLast() // The word being typed is never the target.
        }
        return earlier.last.map { word($0, characters, cursor) }
    }

    private static func word(_ range: Range<Int>, _ characters: [Character], _ cursor: Int) -> FocusedWord {
        let marks = characters[range.upperBound...].prefix { $0.isMark }.count
        let next = range.upperBound + marks
        return FocusedWord(
            text: String(characters[range]),
            startOffsetFromCursor: range.lowerBound - cursor,
            length: range.count,
            endsWithSpace: next < characters.count && characters[next] == " ",
            trailingMarkCount: marks
        )
    }
}
