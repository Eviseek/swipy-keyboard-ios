public nonisolated enum KeyRole: Sendable, Equatable {
    /// Any key that types its own character, including digits and symbols.
    case letter(String)
    case shift
    case delete
    case space
    case returnKey
    case layerSwitch(to: LayoutLayer)
    case emoji
    case globe
    case comma
    case period
}

public nonisolated struct KeySpec: Sendable, Equatable {
    public var role: KeyRole
    /// Long-press alternatives, without the plain character.
    public var variants: [String]

    public init(role: KeyRole, variants: [String] = []) {
        self.role = role
        self.variants = variants
    }

    /// The text the key inserts, or `nil` for keys that do something else.
    public var typedText: String? {
        switch role {
        case .letter(let text): text
        case .comma: ","
        case .period: "."
        case .space: " "
        case .returnKey: "\n"
        case .shift, .delete, .layerSwitch, .emoji, .globe: nil
        }
    }
}
