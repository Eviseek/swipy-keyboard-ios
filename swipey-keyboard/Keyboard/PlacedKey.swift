import CoreGraphics
import KeyboardCore

/// A key with the cell it occupies. Cells touch each other, so there are no dead gaps.
nonisolated struct PlacedKey: Sendable, Equatable {
    let spec: KeySpec
    let frame: CGRect
}
