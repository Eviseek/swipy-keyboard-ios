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
    /// or to its left when they would leave the screen.
    private static func variantTiles(
        _ letter: String,
        variants: [String],
        key: CGRect,
        width: CGFloat
    ) -> (tiles: [Tile], plainIndex: Int) {
        let extendsLeft = key.minX + key.width * CGFloat(variants.count + 1) > width
        let texts = extendsLeft ? variants.reversed() + [letter] : [letter] + variants
        let plainIndex = extendsLeft ? variants.count : 0
        let startX = key.minX - key.width * CGFloat(plainIndex)
        let tiles = texts.enumerated().map { index, text in
            // Variant strips sit over the top row of the keyboard.
            let x = startX + key.width * CGFloat(index)
            return Tile(text: text, frame: CGRect(x: x, y: 0, width: key.width, height: key.height))
        }
        return (tiles, plainIndex)
    }
}

extension LongPressStrip {
    nonisolated struct Tile: Sendable, Equatable {
        let text: String
        let frame: CGRect
    }
}
