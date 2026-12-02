/// A tab of the emoji panel.
nonisolated enum EmojiCategory: String, CaseIterable, Sendable, Identifiable {
    case recent
    case smileys
    case people
    case nature
    case food
    case activity
    case travel
    case objects
    case symbols

    var id: Self { self }
}
