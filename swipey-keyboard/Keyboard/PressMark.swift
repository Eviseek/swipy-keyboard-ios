import CoreGraphics

/// One press of a character key, shown as a popup above it.
nonisolated struct PressMark: Sendable, Equatable, Identifiable {
    /// Counts up, so pressing the same key twice makes two marks.
    let id: Int
    let text: String
    let frame: CGRect
}
