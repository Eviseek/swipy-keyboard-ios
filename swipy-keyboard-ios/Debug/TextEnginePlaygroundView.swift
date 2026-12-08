#if DEBUG
import KeyboardCore
import SwiftUI

/// One example per rule in the spec. `|` marks the cursor.
private struct ExampleList: View {
    let inputs: [String]
    let output: (TextContext) -> String

    var body: some View {
        List(inputs, id: \.self) { input in
            VStack(alignment: .leading, spacing: Spacing.space4) {
                Text(verbatim: "“\(input)”")
                Text(verbatim: "→ \(output(TextContext(marked: input)))")
            }
        }
    }
}

private extension TextContext {
    init(marked: String) {
        let parts = marked.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
        self.init(before: String(parts.first ?? ""), after: parts.count > 1 ? String(parts[1]) : "")
    }

    var marked: String { "“\(before)|\(after)”" }
}

#Preview("Focused word") {
    ExampleList(inputs: ["good |", "very good|", "go|od", "good |next", "good, |", "|good", "hello 😀 |", "hello 25 |"]) { context in
        WordFocus.focused(in: context)?.text ?? "nothing"
    }
}

#Preview("Replace focused word") {
    ExampleList(inputs: ["vivez |", "vivez, |", "go|od morning", "go|od", "hi👋🏽 |"]) { context in
        context.applying(TextActions.replaceFocusedWord(with: "vibez", in: context)).marked
    }
}

#Preview("Swipe left") {
    ExampleList(inputs: [
        "good. |", "good, |", "good? |", "good |", "good  |", "good.|", "good|",
        "one go|od two", "go|od", "hi 👨‍👩‍👧 |", "čeština |", "don't |", "",
    ]) { context in
        context.applying(TextActions.deleteWord(in: context)).marked
    }
}

#Preview("Swipe right") {
    ExampleList(inputs: ["good |", "good|", "good. |", "good.. |", ""]) { context in
        context.applying(TextActions.addDot(in: context)).marked
    }
}

#Preview("Smart punctuation") {
    // The last character before the cursor is the one just typed.
    ExampleList(inputs: [
        "Hello,|", "you?|", "fine.|", "www.|", "www.google.|", "https://google.|", "eva@gmail.|",
        "good  |", "good.  |",
        // A space typed before the mark is removed, except in the cases below it.
        "how are you ?|", "yes ,|", "done !| next", "(really) ?|",
        "you  ?|", " ?|", "3 .|", "3 ,|", "line\n ?|", "www.google .|",
    ]) { context in
        let typed = String(context.before.suffix(1))
        let edits = SmartPunctuation.edits(
            afterTyping: typed, in: context, settings: KeyboardSettings(), traits: FieldTraits()
        )
        return context.applying(edits).marked
    }
}

#Preview("Typed after an auto-space") {
    ExampleList(inputs: ["3. 1|", "wait. .|", "what? !|"]) { context in
        let edits = SmartPunctuation.edits(
            afterTyping: String(context.before.suffix(1)), in: context,
            settings: KeyboardSettings(), traits: FieldTraits(), afterAutoSpace: true
        )
        return context.applying(edits).marked
    }
}

#Preview("Auto-capitalization") {
    ExampleList(inputs: ["|", "fine. |", "fine.|", "Hello, |", "line\n|"]) { context in
        SmartPunctuation.shouldShift(for: context, traits: FieldTraits()) ? "capital" : "lowercase"
    }
}

#Preview("Capitalization of candidates") {
    ExampleList(inputs: ["vivez|", "Vivez|", "VIVEZ|"]) { context in
        ["vibez", "Praha", "NASA"].map { candidate in
            CaseMatching.apply(
                shapeOf: context.before, to: candidate,
                isUserWord: candidate == "vibez", locale: Language.english.locale
            )
        }.joined(separator: ", ")
    }
}
#endif
