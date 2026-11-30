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
        guard !isWebAddress(context.before), !context.after.hasPrefix(" ") else { return [] }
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
