/// What the host text field asks of the keyboard.
public nonisolated struct FieldTraits: Sendable, Equatable {
    public var keyboardType: KeyboardType
    public var autocapitalization: Autocapitalization

    public init(keyboardType: KeyboardType = .other, autocapitalization: Autocapitalization = .sentences) {
        self.keyboardType = keyboardType
        self.autocapitalization = autocapitalization
    }

    /// Web addresses and emails get no smart punctuation and no capitals.
    public var isAddress: Bool {
        keyboardType != .other
    }
}

public extension FieldTraits {
    nonisolated enum KeyboardType: Sendable, Equatable {
        case url
        case email
        case other
    }

    nonisolated enum Autocapitalization: Sendable, Equatable {
        case none
        case words
        case sentences
        case allCharacters
    }
}
