import KeyboardCore

extension KeyboardViewModel {
    /// Swipe down: the next candidate for the focused word.
    func nextSuggestion() {
        let context = editor.context()
        guard let word = focusedWord(in: context) else { return }
        // The list is only needed when a new cycle starts.
        let previous = PreviousWord.find(in: context, beforeOffset: word.startOffsetFromCursor)
        let candidates = cycler.position == 0
            ? [word.text] + candidateProvider.candidates(for: word.text, after: previous, language: language)
            : []
        apply(cycler.down(candidates: candidates), to: word, in: context)
    }

    /// Swipe up: back toward the typed word, and beyond it into the user dictionary.
    func previousSuggestion() {
        let context = editor.context()
        guard let word = focusedWord(in: context) else { return }
        apply(cycler.up(), to: word, in: context)
    }

    /// Swipe left: the word before the cursor, or every word of a split the last swipe put in.
    func deleteWordOrReplacement() {
        let context = editor.context()
        let replacement = cycleContext?.isSamePlace(as: context) == true ? cycler.currentWord : nil
        if let replacement, TextActions.hasMarksAfterMultiWordReplacement(replacement, in: context) {
            // This swipe only drops a mark. The cycle goes on, so the next one still knows the words belong together.
            let edits = TextActions.deleteWord(in: context)
            cycleContext = context.applying(edits)
            perform(edits)
            return
        }
        // Before the edit, so the bar is rebuilt without the finished cycle.
        cycler.reset()
        let edits = replacement.flatMap { TextActions.deleteMultiWordReplacement($0, in: context) }
        perform(edits ?? TextActions.deleteWord(in: context))
    }

    /// A tap on a suggestion slot. Ignored when the bar was built for text that has since changed.
    func onBarWordTapped(at index: Int) {
        let context = editor.context()
        let current = barContent(for: context)
        guard current == bar, current.words.indices.contains(index) else { return }
        let word = current.words[index]
        switch current {
        case .completions:
            guard let typed = TypingWord.current(in: context) else { return }
            performTyping([.deleteBackward(count: typed.count), .insert(word)])
            type(" ")
        case .predictions:
            performTyping([.insert(word)])
            type(" ")
        case .cycling:
            guard let focused = cycleFocusedWord(in: context) else { return }
            apply(cycler.jump(to: index), to: focused, in: context)
        }
    }

    /// Also restarts the cycle if the text or cursor changed since the last swipe.
    private func focusedWord(in context: TextContext) -> FocusedWord? {
        let word = cycleFocusedWord(in: context)
        let continues = word?.text == cycler.currentWord && cycleContext?.isSamePlace(as: context) == true
        if !continues { cycler.reset() }
        return word
    }

    /// While the cycle continues, a multi-word replacement counts as one word.
    private func cycleFocusedWord(in context: TextContext) -> FocusedWord? {
        let expected = cycleContext?.isSamePlace(as: context) == true ? cycler.currentWord : nil
        return WordFocus.focused(in: context, spanning: expected)
    }

    private func apply(_ outcome: SuggestionCycler.Outcome, to word: FocusedWord, in context: TextContext) {
        switch outcome {
        case .replace(let replacement):
            let edits = TextActions.replace(word, with: replacement)
            cycleContext = context.applying(edits)
            perform(edits)
        case .addToDictionary:
            addToDictionary(word.text)
        case .none:
            break
        }
    }
}
