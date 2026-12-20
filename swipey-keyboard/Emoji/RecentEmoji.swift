/// The most recently used emoji, newest first. An emoji already in the list keeps its place,
/// so the list never shifts under the finger.
nonisolated enum RecentEmoji {
    /// As many as the panel shows without scrolling: 4 rows of 7.
    static let limit = 28

    static func adding(_ emoji: String, to recent: [String]) -> [String] {
        guard !recent.contains(emoji) else { return recent }
        return Array(([emoji] + recent).prefix(limit))
    }
}
