/// The text around the cursor, as far as the host app reveals it.
public nonisolated struct TextContext: Sendable, Equatable {
    public var before: String
    public var after: String

    public init(before: String = "", after: String = "") {
        self.before = before
        self.after = after
    }
}
