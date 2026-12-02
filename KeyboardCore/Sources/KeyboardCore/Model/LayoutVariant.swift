/// The letter arrangement of a layout. Which ones a language offers is `Language.layoutVariants`.
public nonisolated enum LayoutVariant: String, Sendable, Codable, Equatable, CaseIterable {
    case qwerty
    case qwertz
}
