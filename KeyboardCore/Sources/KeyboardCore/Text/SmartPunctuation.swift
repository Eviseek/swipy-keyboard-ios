public nonisolated enum SmartPunctuation {
    /// Extra edits to apply after `text` was typed.
    /// - Parameters:
    ///   - context: the text including what was just typed.
    ///   - afterAutoSpace: the character was typed right after a space this keyboard inserted.
    public static func edits(
        afterTyping text: String,
        in context: TextContext,
        settings: KeyboardSettings,
        traits: FieldTraits,
        afterAutoSpace: Bool = false
    ) -> [TextEdit] {
        guard settings.smartPunctuation, !traits.isAddress, let typed = text.first else { return [] }
        if typed == " " { return doubleSpacePeriod(in: context) }
        if typed.isNumber, afterAutoSpace {
            // `3. 1` was meant as `3.1`.
            return [.deleteBackward(count: 2), .insert(text)]
        }
        guard typed.endsSentence || typed == "," else { return [] }
        if afterAutoSpace {
            // `...` and `?!` stay together: the mark moves in front of the automatic space.
            return [.deleteBackward(count: 2), .insert(text + " ")]
        }
        let spaceAfter = context.after.hasPrefix(" ") ? "" : " "
        if hasStraySpace(beforeMark: text, in: context.before) {
            // `how are you ?` was meant as `how are you?`.
            return [.deleteBackward(count: text.count + 1), .insert(text + spaceAfter)]
        }
        guard !isWebAddress(context.before), !spaceAfter.isEmpty else { return [] }
        return [.insert(" ")]
    }

    /// Whether the next letter should be a capital. An empty context counts as a sentence start.
    public static func shouldShift(for context: TextContext, traits: FieldTraits) -> Bool {
        guard !traits.isAddress else { return false }
        switch traits.autocapitalization {
        case .none: return false
        case .allCharacters: return true
        case .words: return context.before.last?.isWhitespace ?? true
        case .sentences: return isSentenceStart(context.before)
        }
    }
}

private nonisolated extension SmartPunctuation {
    static func doubleSpacePeriod(in context: TextContext) -> [TextEdit] {
        guard context.before.hasSuffix("  "),
              let previous = context.before.dropLast(2).last,
              previous.isWordCharacter
        else { return [] }
        return [.deleteBackward(count: 2), .insert(". ")]
    }

    /// One space the user typed between a word and the mark, as in `you ?`.
    /// Several spaces in a row, a mark at the start of a line and addresses are left alone.
    static func hasStraySpace(beforeMark mark: String, in before: String) -> Bool {
        let beforeMark = before.dropLast(mark.count)
        guard beforeMark.last == " " else { return false }
        let beforeSpace = beforeMark.dropLast()
        guard let previous = beforeSpace.last, !previous.isWhitespace else { return false }
        // `3 .5` and the Czech `3 ,5` may be the start of a decimal number.
        if previous.isNumber, mark == "." || mark == "," { return false }
        return !isWebAddress(String(beforeSpace))
    }

    /// Looks at the characters since the last blank. Extend these checks to cover more addresses.
    static func isWebAddress(_ before: String) -> Bool {
        let token = String(before.reversed().prefix { !$0.isWhitespace }.reversed()).lowercased()
        return token == "www"
            || token.hasPrefix("www.")
            || token.hasPrefix("mailto:")
            || token.contains("://")
            || token.contains("@")
    }

    static func isSentenceStart(_ before: String) -> Bool {
        let trimmed = before.reversed().drop { $0.isWhitespace }
        guard let last = trimmed.first else { return true }
        let blanks = before.suffix(before.count - trimmed.count)
        if blanks.contains(where: \.isNewline) { return true }
        return !blanks.isEmpty && last.endsSentence
    }
}
