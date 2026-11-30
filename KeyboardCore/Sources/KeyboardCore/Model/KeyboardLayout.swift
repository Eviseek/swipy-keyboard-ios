public nonisolated struct KeyboardLayout: Sendable, Equatable {
    public var rows: [[KeySpec]]

    public init(rows: [[KeySpec]]) {
        self.rows = rows
    }
}
