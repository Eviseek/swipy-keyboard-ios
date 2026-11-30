/// The word the user is in the middle of typing: it ends at the cursor.
public nonisolated enum TypingWord {
    public static func current(in context: TextContext) -> String? {
        let characters = Array(context.before) + Array(context.after)
        let cursor = context.before.count
        let word = WordRanges.find(in: characters).first { $0.upperBound == cursor }
        return word.map { String(characters[$0]) }
    }
}
