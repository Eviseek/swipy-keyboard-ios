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
