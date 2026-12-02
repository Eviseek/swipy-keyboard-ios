extension Character {
    /// Part of a word: letters (Czech diacritics included), digits and emoji.
    nonisolated var isWordCharacter: Bool {
        if isLetter || isNumber { return true }
        guard let scalar = unicodeScalars.first else { return false }
        return scalar.properties.isEmojiPresentation || (scalar.properties.isEmoji && unicodeScalars.count > 1)
    }

    /// Joins two halves into one word when it stands between word characters.
    nonisolated var isWordJoiner: Bool {
        self == "'" || self == "’" || self == "-"
    }

    /// Anything that is neither part of a word nor blank space.
    nonisolated var isMark: Bool {
        !isWordCharacter && !isWhitespace
    }

    nonisolated var endsSentence: Bool {
        self == "." || self == "?" || self == "!"
    }
}
