/// What stands before the word being typed.
public nonisolated enum PreviousWord: Sendable, Equatable {
    case sentenceStart
    case word(String)
}

public nonisolated extension PreviousWord {
    /// The word before the one starting `offset` characters from the cursor (≤ 0).
    /// A sentence end or a line break in between makes it `.sentenceStart`.
    /// A context that starts mid-word yields that fragment as the previous word. It can't be told from
    /// a real first word, and an unknown fragment has no list followers, so ranking falls back to frequency.
    static func find(in context: TextContext, beforeOffset offset: Int) -> PreviousWord {
        var characters = Array(context.before.dropLast(max(0, -offset)))
        while let last = characters.last, last.isMark || (last.isWhitespace && !last.isNewline) {
            if last.endsSentence { return .sentenceStart }
            characters.removeLast()
        }
        guard let last = characters.last, !last.isNewline,
              let range = WordRanges.find(in: characters).last, range.upperBound == characters.count
        else { return .sentenceStart }
        return .word(String(characters[range]))
    }
}
