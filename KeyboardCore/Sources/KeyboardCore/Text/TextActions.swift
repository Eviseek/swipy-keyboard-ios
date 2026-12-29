public nonisolated enum TextActions {
    /// Swipe left on the letter rows.
    public static func deleteWord(in context: TextContext) -> [TextEdit] {
        deleteWordAroundCursor(in: context) ?? deletePreviousWord(in: context)
    }

    /// Swipe left right after a swipe put in several words at once (`helloworld ` → `hello world `):
    /// they came from one correction, so they go together, with the space behind them.
    /// Nil for a one-word replacement, or when the text before the cursor doesn't end with it.
    public static func deleteMultiWordReplacement(_ replacement: String, in context: TextContext) -> [TextEdit]? {
        guard replacement.contains(" ") else { return nil }
        let space = context.before.last == " " ? 1 : 0
        guard context.before.dropLast(space).hasSuffix(replacement) else { return nil }
        return [.deleteBackward(count: replacement.count + space)]
    }

    /// True when only marks and a space stand between a multi-word replacement and the cursor (`hello world, `).
    public static func hasMarksAfterMultiWordReplacement(_ replacement: String, in context: TextContext) -> Bool {
        guard replacement.contains(" ") else { return false }
        let space = context.before.last == " " ? 1 : 0
        var rest = context.before.dropLast(space)
        guard rest.last?.isMark == true else { return false }
        while rest.last?.isMark == true { rest.removeLast() }
        return rest.hasSuffix(replacement)
    }

    /// Holding delete, once it deletes by word. Like `deleteWord`, but it never touches
    /// the text after the cursor, as the system keyboard does.
    public static func deletePreviousWord(in context: TextContext) -> [TextEdit] {
        // The host may hide the text before a line break. A plain delete, like the delete key's, still gets
        // past it, and does nothing at the real start of the text.
        guard let last = context.before.last else { return [.deleteBackward(count: 1)] }
        if last == " " { return deleteBeforeSpace(in: context.before) }
        if last.isWordCharacter {
            return [.deleteBackward(count: trailingWordLength(of: context.before))]
        }
        return [.deleteBackward(count: 1)] // A lone mark or a line break.
    }

    /// Swipe right on the letter rows: adds a dot and a space.
    public static func addDot(in context: TextContext) -> [TextEdit] {
        let before = context.before
        guard !before.isEmpty else { return [] }
        if before.hasSuffix(". ") {
            return [.deleteBackward(count: 1), .insert(". ")] // `good. ` grows into `good.. `
        }
        if before.hasSuffix(" "), before.dropLast().last?.isWordCharacter == true {
            return [.deleteBackward(count: 1), .insert(". ")]
        }
        return [.insert(". ")]
    }

    /// Replaces the focused word and leaves the cursor after it and its space.
    /// A space is never added when none follows.
    public static func replaceFocusedWord(with replacement: String, in context: TextContext) -> [TextEdit] {
        guard let word = WordFocus.focused(in: context) else { return [] }
        return replace(word, with: replacement)
    }

    /// Replaces a given word (possibly a multi-word span) the same way.
    public static func replace(_ word: FocusedWord, with replacement: String) -> [TextEdit] {
        let toEnd = word.startOffsetFromCursor + word.length
        let trailing = word.trailingMarkCount + (word.endsWithSpace ? 1 : 0)
        var edits: [TextEdit] = toEnd == 0 ? [] : [.moveCursor(by: toEnd)]
        edits += [.deleteBackward(count: word.length), .insert(replacement)]
        if trailing > 0 { edits.append(.moveCursor(by: trailing)) }
        return edits
    }
}

private nonisolated extension TextActions {
    /// With the cursor strictly inside a word, the whole word and the space behind it go.
    static func deleteWordAroundCursor(in context: TextContext) -> [TextEdit]? {
        let characters = Array(context.before) + Array(context.after)
        let cursor = context.before.count
        let inside = WordRanges.find(in: characters).first { $0.lowerBound < cursor && cursor < $0.upperBound }
        guard let word = inside else { return nil }
        let space = word.upperBound < characters.count && characters[word.upperBound] == " " ? 1 : 0
        return [
            .moveCursor(by: word.upperBound + space - cursor),
            .deleteBackward(count: word.count + space),
        ]
    }

    static func deleteBeforeSpace(in before: String) -> [TextEdit] {
        let rest = before.dropLast()
        guard let previous = rest.last, !previous.isWhitespace else {
            return [.deleteBackward(count: 1)] // Two spaces: one at a time.
        }
        if previous.isMark {
            return [.deleteBackward(count: 2), .insert(" ")] // Drop the mark, keep the space.
        }
        return [.deleteBackward(count: 1 + trailingWordLength(of: String(rest)))]
    }

    static func trailingWordLength(of text: String) -> Int {
        let characters = Array(text)
        guard let word = WordRanges.find(in: characters).last, word.upperBound == characters.count else { return 0 }
        return word.count
    }
}
