/// A color as plain numbers (0...1), because SwiftUI's `Color` is not `Codable`.
public nonisolated struct RGBAColor: Sendable, Codable, Equatable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }
}
