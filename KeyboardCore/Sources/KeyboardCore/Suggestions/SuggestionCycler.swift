/// Remembers where in the candidate list the swipes have got to.
public nonisolated struct SuggestionCycler: Sendable, Equatable {
    /// 0 is the word as typed.
    public var position = 0
    /// The typed word followed by its replacements. Empty when no cycle is running.
    public private(set) var words: [String] = []

    public init() {}

    /// The word the cycler last put into the text.
    public var currentWord: String? {
        words.indices.contains(position) ? words[position] : nil
    }

    /// - Parameter candidates: the typed word followed by its replacements. Only read at position 0.
    public mutating func down(candidates: [String]) -> Outcome {
        if position == 0 { words = candidates }
        guard position + 1 < words.count else { return .none } // No wrap-around.
        position += 1
        return .replace(with: words[position])
    }

    public mutating func up() -> Outcome {
        guard position > 0 else { return .addToDictionary }
        position -= 1
        return .replace(with: words[position])
    }

    /// Jumps straight to a word of the running cycle.
    public mutating func jump(to index: Int) -> Outcome {
        guard words.indices.contains(index) else { return .none }
        position = index
        return .replace(with: words[index])
    }

    public mutating func reset() {
        position = 0
        words = []
    }
}

public extension SuggestionCycler {
    nonisolated enum Outcome: Sendable, Equatable {
        case replace(with: String)
        case addToDictionary
        case none
    }
}
