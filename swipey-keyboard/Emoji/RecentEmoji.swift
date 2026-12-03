/// The most recently used emoji, newest first.
nonisolated enum RecentEmoji {
    static let limit = 24

    static func adding(_ emoji: String, to recent: [String]) -> [String] {
        Array(([emoji] + recent.filter { $0 != emoji }).prefix(limit))
    }
}
