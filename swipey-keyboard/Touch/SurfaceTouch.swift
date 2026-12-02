import CoreGraphics

/// One finger's update, as `TouchSurface` reports it.
nonisolated struct SurfaceTouch: Sendable {
    typealias ID = ObjectIdentifier

    nonisolated enum Phase: Sendable {
        case began
        case moved
        case ended
        case cancelled
    }

    /// Stays the same from `began` to `ended` for one finger.
    let id: ID
    let phase: Phase
    let location: CGPoint
}
