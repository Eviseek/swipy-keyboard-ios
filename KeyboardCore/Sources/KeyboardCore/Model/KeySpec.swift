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
    /// Long-press alternatives. Usually without the plain character, which the strip puts
    /// first (or last, near the trailing edge). When the list includes it, the strip shows
    /// the list in this order instead.
    public var variants: [String]

    /// The variants other than the key's own character, e.g. for VoiceOver actions.
    public var alternatives: [String] {
        variants.filter { $0 != typedText }
    }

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
