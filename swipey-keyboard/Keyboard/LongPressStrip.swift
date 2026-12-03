import CoreGraphics
import KeyboardCore

/// The tiles shown while a key is held, and which one the finger has chosen.
nonisolated struct LongPressStrip: Sendable, Equatable {
    let tiles: [Tile]
    /// True for a variant strip, which replaces the normal keys.
    let hidesKeys: Bool
    var selected: Int

    var selectedText: String { tiles[selected].text }

    init?(pressing key: KeySpec, in geometry: KeyboardGeometry) {
        guard let text = key.typedText,
              let row = geometry.rows.first(where: { row in row.contains { $0.spec == key } }),
              let pressed = row.first(where: { $0.spec == key })
        else { return nil }
        hidesKeys = !key.variants.isEmpty
        if key.variants.isEmpty {
            tiles = row.compactMap(Self.rowTile)
            selected = tiles.firstIndex { $0.text == text } ?? 0
        } else {
            (tiles, selected) = Self.variantTiles(text, variants: key.variants, key: pressed.frame, width: geometry.width)
        }
    }

    /// Whether the normal key must disappear: always for a variant strip,
    /// otherwise when a tile is drawn in its place.
    func covers(_ key: KeySpec) -> Bool {
        hidesKeys || tiles.indices.contains { abs($0 - selected) <= 1 && tiles[$0].text == key.typedText }
    }

    /// The tile under the finger, or the nearest one.
    mutating func select(atX x: CGFloat) {
        let nearest = tiles.indices.min { abs(tiles[$0].frame.midX - x) < abs(tiles[$1].frame.midX - x) }
        selected = nearest ?? selected
    }

    /// The physical row, without keys such as shift and delete.
    private static func rowTile(_ key: PlacedKey) -> Tile? {
        guard key.spec.role != .space, key.spec.role != .returnKey, let text = key.spec.typedText else { return nil }
        return Tile(text: text, frame: key.frame)
    }

    /// The plain letter sits on the pressed key with the variants to its right,
    /// or to its left when they would leave the screen. Variants that include the plain
    /// letter keep their own order. The plain letter is the default by its position,
    /// so it is preselected wherever it sits in the strip.
    private static func variantTiles(
        _ letter: String,
        variants: [String],
        key: CGRect,
        width: CGFloat
    ) -> (tiles: [Tile], plainIndex: Int) {
        let texts = orderedTexts(letter, variants: variants, key: key, width: width)
        let plainIndex = texts.firstIndex(of: letter) ?? 0
        // Shifted back on screen when needed; the plain letter then sits as close to the key as fits.
        let idealX = key.minX - key.width * CGFloat(plainIndex)
        let maxX = max(width - key.width * CGFloat(texts.count), 0)
        let startX = min(max(idealX, 0), maxX)
        // Letter variant strips sit over the top row of the keyboard. An ordered strip (the
        // period's) belongs to a key far below it, so it sits one row above the pressed key.
        let top = variants.contains(letter) ? max(key.minY - key.height, 0) : 0
        let tiles = texts.enumerated().map { index, text in
            let x = startX + key.width * CGFloat(index)
            return Tile(text: text, frame: CGRect(x: x, y: top, width: key.width, height: key.height))
        }
        return (tiles, plainIndex)
    }

    private static func orderedTexts(_ letter: String, variants: [String], key: CGRect, width: CGFloat) -> [String] {
        if variants.contains(letter) { return variants }
        let extendsLeft = key.minX + key.width * CGFloat(variants.count + 1) > width
        return extendsLeft ? variants.reversed() + [letter] : [letter] + variants
    }
}

extension LongPressStrip {
    nonisolated struct Tile: Sendable, Equatable {
        let text: String
        let frame: CGRect
    }
}
