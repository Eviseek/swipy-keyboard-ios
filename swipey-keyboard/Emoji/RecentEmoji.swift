/// The recently used emoji. The shown order never changes for an emoji already in the list,
/// so the list doesn't shift under the finger; a new emoji goes first. When the list is full,
/// the emoji used longest ago drops off, so a favourite stays even though it never moves forward.
nonisolated struct RecentEmoji: Sendable, Equatable {
    /// As many as the panel shows without scrolling: 4 rows of 7.
    static let limit = 28

    /// In the order the panel shows them.
    private(set) var emoji: [String]
    /// The same emoji, most recently used first.
    private(set) var useOrder: [String]

    /// Keeps only known emoji in the use order. Emoji missing from it (lists saved before the use
    /// order existed) count as used longest ago, in their shown order.
    init(emoji: [String] = [], useOrder: [String] = []) {
        self.emoji = emoji
        let known = useOrder.filter(emoji.contains)
        self.useOrder = known + emoji.filter { !known.contains($0) }
    }

    mutating func use(_ item: String) {
        useOrder = [item] + useOrder.filter { $0 != item }
        guard !emoji.contains(item) else { return }
        // `while`, so a list saved under a bigger limit shrinks to fit.
        while emoji.count >= Self.limit, let oldest = useOrder.last(where: emoji.contains) {
            emoji.removeAll { $0 == oldest }
            useOrder.removeAll { $0 == oldest }
        }
        emoji.insert(item, at: 0)
    }
}
