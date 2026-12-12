/// Which letter keys touch each other, worked out from the letter rows in `LayoutData`.
/// Rows are staggered like on screen: the middle row starts half a key in, the bottom row one and a half.
nonisolated enum KeyNeighbors {
    /// Horizontal start of each row, in key widths.
    private static let rowOffsets: [Double] = [0, 0.5, 1.5]

    /// Neighbours in any of the language's layouts. Czech offers QWERTY and QWERTZ, which differ only in
    /// `y` and `z`; taking both keeps this independent of the chosen layout at the cost of two extra pairs.
    static func neighbors(for language: Language) -> [Character: Set<Character>] {
        var result: [Character: Set<Character>] = [:]
        for variant in language.layoutVariants {
            for (key, near) in neighbors(rows: LayoutData.letters(for: variant)) {
                result[key, default: []].formUnion(near)
            }
        }
        return result
    }

    /// Keys side by side in one row, and keys in the next row up or down at most one key width across.
    static func neighbors(rows: [String]) -> [Character: Set<Character>] {
        let keys = rows.enumerated().flatMap { row, letters in
            letters.enumerated().map { column, letter in
                (letter: letter, row: row, x: Double(column) + rowOffsets[min(row, rowOffsets.count - 1)])
            }
        }
        var result: [Character: Set<Character>] = [:]
        for key in keys {
            result[key.letter] = Set(keys.filter { other in
                let distance = abs(other.x - key.x)
                return other.row == key.row
                    ? distance == 1
                    : abs(other.row - key.row) == 1 && distance <= 1
            }.map(\.letter))
        }
        return result
    }
}
