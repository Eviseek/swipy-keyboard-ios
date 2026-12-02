/// Where the words are in a piece of text, counted in characters.
nonisolated enum WordRanges {
    static func find(in characters: [Character]) -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        var start: Int?
        for index in characters.indices {
            if isInWord(index, characters) {
                start = start ?? index
            } else if let first = start {
                ranges.append(first..<index)
                start = nil
            }
        }
        if let start { ranges.append(start..<characters.count) }
        return ranges
    }

    private static func isInWord(_ index: Int, _ characters: [Character]) -> Bool {
        let character = characters[index]
        if character.isWordCharacter { return true }
        guard character.isWordJoiner, index > 0, index + 1 < characters.count else { return false }
        return characters[index - 1].isWordCharacter && characters[index + 1].isWordCharacter
    }
}
