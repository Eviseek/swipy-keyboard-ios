# Split a Word With a Skipped Space — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Swiping down on `dnesje` offers `dnes je`, further swipes keep cycling through the same list, and swiping down on `dovre` offers `dobře` (Task 3).

**Architecture:** A pure function in `KeyboardCore` tries every split point of the swiped word against the bundled `WordList` and the user's saved words, and scores the splits. `CandidateRanking.corrections` places them first or last. The swipe cycle learns to treat a multi-word replacement as one span, so the next swipe replaces `dnes je` as a whole and swipe up can restore `dnesje`.

**Tech Stack:** Swift 6 (default MainActor isolation), SwiftUI, iOS 17+, `KeyboardCore` Swift package.

**Spec:** `docs/superpowers/specs/2026-12-03-split-missing-space-design.md`

## Global Constraints

- Only in the swipe-down list (`CandidateProvider.candidates(for:after:language:)`), never in the bar while typing.
- Only a skipped space: insert one space between two letters. No letters are added, removed or replaced (`dnesxje` gets no split).
- One split only (two words), best 2 splits kept.
- Both halves must be known: found in the word list or the user's saved words. Display form comes from the list (gives accents: `mastoho` → `máš toho`).
- Score: frequency(left) + frequency(right) + pairWeight × pairScore(left → right), weights from `RankingTuning`.
- Typed word not a known word → splits first in the swipe list; known word → splits after all other candidates.
- Typed capitalization kept: `Dnesje` → `Dnes je`.
- The rule dropping spell-checker guesses that contain a space stays.
- Default MainActor isolation: no `@MainActor`; value types crossing into `KeyboardCore` are `nonisolated` + `Sendable`.
- No tests (user's choice). Build check (every task): `xcodebuild -project swipy-keyboard-ios.xcodeproj -scheme swipy-keyboard-ios -destination 'generic/platform=iOS Simulator' build -quiet` → exit 0, no new SwiftLint warnings in touched files.

## Review Focus

1. A short typed word with junk splits (`dnesje` → `dne sje`, `dnesj e`): single letters and rare fragments must not outrank the real split; the frequency floor (Task 1) is what stops them.
2. Swipe down twice after a split: the second swipe must replace the whole `dnes je`, not just `je`, and swipe up back to position 0 must restore `dnesje` exactly.
3. A real word (`nebo`, `kdeto`): its normal corrections come first; any split sits at the end.
4. A word with trailing punctuation (`dnesje.`) and a word in the middle of text: the span logic must keep the punctuation and the following text untouched.
5. Typing anything, moving the cursor, or tapping elsewhere after a split must end the cycle as before (the extended span applies only while the cycle continues).

---

### Task 1: Find and rank splits in KeyboardCore

**Files:**
- Create: `KeyboardCore/Sources/KeyboardCore/Suggestions/MissingSpace.swift`
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/WordList.swift` (public lookup)
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/RankingTuning.swift`
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/CandidateRanking.swift` (`corrections`)
- Modify: `swipey-keyboard/Service/WordListCandidateProvider.swift` (`candidates(for:after:language:)`)

**Interfaces:**
- Produces:
  - `WordList.word(_ word: String) -> ScoredWord?` (public): the record `recordIndex(of:)` already picks, as a `ScoredWord` (display form + frequency). `frequency(of:)` stays.
  - `MissingSpace.splits(of word: String, list: WordList?, ownWords: [String], locale: Locale) -> [String]` (public, `nonisolated enum MissingSpace`): best `RankingTuning.splitLimit` splits, best first, each `"left right"` in display form, case-shaped to `word` with `CaseMatching.apply(shapeOf: word, to:, isUserWord: false, locale:)`.
  - `CandidateRanking.corrections(typed:completions:userWords:guesses:splits:typedIsKnown:locale:)`: two new parameters, `splits: [String]` and `typedIsKnown: Bool`.
- Consumes: `Folding.fold`, `PreviousWord.word(_:)`, `WordList.pairScore(previous:word:)`, `RankingTuning.pairWeight`, `RankingTuning.unknownOwnWordBonus`.

- [ ] **Step 1: Add tuning values to `RankingTuning`**
  - `static let splitLimit = 2`
  - `static let splitMinFrequency = 40` — doc comment: a half from the word list needs at least this frequency, so rare fragments (`sje`, single letters used as abbreviations) don't form splits. About 150 occurrences in the corpora.

- [ ] **Step 2: Add `WordList.word(_:)`** next to `frequency(of:)`: `recordIndex(of: word).map(scoredWord(at:))`.

- [ ] **Step 3: Implement `MissingSpace.splits`**
  - Only words of at least 2 letters; split points are between two characters that are both letters (never next to an apostrophe, hyphen or digit).
  - Each half resolves as: list entry via `list?.word(half)` with `frequency >= splitMinFrequency` → (display, frequency); else a saved word whose `Folding.fold` equals the half's fold → (saved word as written, `unknownOwnWordBonus`); else the split is dropped.
  - Score `Double(left.frequency + right.frequency) + pairWeight * Double(list?.pairScore(previous: .word(left.display), word: right.display) ?? 0)`.
  - Sort by score descending, ties by split position ascending; dedupe by `Folding.caseKey`; prefix `splitLimit`; join with one space; case-shape the joined string.

- [ ] **Step 4: Extend `CandidateRanking.corrections`**
  - New result: when `typedIsKnown` is false, `splits + current result`; when true, `current result + splits`. Splits are not passed through `shapeAndDeduplicate` (they contain a space on purpose); the final `seen` dedupe by `caseKey` still covers them.
  - Update the doc comment: "…then spell-checker guesses; word splits go first for an unknown word, last for a known one."

- [ ] **Step 5: Wire it in `WordListCandidateProvider.candidates(for:after:language:)`**
  - `splits: MissingSpace.splits(of: word, list: list, ownWords: words(language), locale: language.locale)`
  - `typedIsKnown: list?.frequency(of: word) != nil || words(language).contains { Folding.fold($0, locale: language.locale) == Folding.fold(word, locale: language.locale) }`
  - `completions(for:after:language:)` (the bar) is unchanged.

- [ ] **Step 6: Build check** (Global Constraints). Expected exit 0.

- [ ] **Step 7: Commit**

```bash
git add KeyboardCore/Sources/KeyboardCore/Suggestions swipey-keyboard/Service/WordListCandidateProvider.swift
git commit -m "Offer two words when swiping down on a word with a skipped space"
```

### Task 2: Keep cycling after a multi-word replacement

Today, after `dnes je` replaces `dnesje`, `WordFocus.focused` returns `je`, so `KeyboardViewModel.focusedWord(in:)` sees `je != cycler.currentWord` and resets the cycle; the next swipe would act on `je` alone.

**Files:**
- Modify: `KeyboardCore/Sources/KeyboardCore/Text/WordFocus.swift`
- Modify: `KeyboardCore/Sources/KeyboardCore/Text/TextActions.swift`
- Modify: `swipey-keyboard/Keyboard/KeyboardViewModel+Suggestions.swift`

**Interfaces:**
- Consumes: Task 1 (splits appear in `cycler.words`).
- Produces:
  - `WordFocus.focused(in context: TextContext, spanning expected: String?) -> FocusedWord?`: as `focused(in:)`; additionally, when `expected` contains a space and the characters ending at the focused word's end equal `expected`, it returns one `FocusedWord` covering all of `expected` (`text = expected`, start moved back by `expected.count - length`, `length = expected.count`, same `endsWithSpace` and `trailingMarkCount`). Otherwise the plain focused word. `focused(in:)` stays and calls it with `nil`.
  - `TextActions.replace(_ word: FocusedWord, with replacement: String) -> [TextEdit]`: the body of today's `replaceFocusedWord` for a given word. `replaceFocusedWord(with:in:)` delegates to it.

- [ ] **Step 1: Add `WordFocus.focused(in:spanning:)`** as described; compare with `==` on `Character` sequences (no folding: the text holds exactly what the cycle inserted).

- [ ] **Step 2: Add `TextActions.replace(_:with:)`** and make `replaceFocusedWord(with:in:)` call it.

- [ ] **Step 3: Use the span in `KeyboardViewModel+Suggestions.swift`**
  - `focusedWord(in:)`: look up `WordFocus.focused(in: context, spanning: cycleContext?.isSamePlace(as: context) == true ? cycler.currentWord : nil)`; the existing `continues` check then compares the spanned text with `cycler.currentWord`.
  - `apply(_:to:in:)`: build edits with `TextActions.replace(word, with: replacement)` using the `word` it already receives, instead of re-focusing inside `replaceFocusedWord`.
  - `onBarWordTapped(at:)`, `.cycling` case: use the same spanned lookup as `focusedWord(in:)` (extract one private helper so both read the span the same way).

- [ ] **Step 4: Build check** (Global Constraints). Expected exit 0.

- [ ] **Step 5: Commit**

```bash
git add KeyboardCore/Sources/KeyboardCore/Text swipey-keyboard/Keyboard/KeyboardViewModel+Suggestions.swift
git commit -m "Keep the swipe cycle going after a two-word replacement"
```

- [ ] **Step 6: Device checks for the user** (simulator taps are not automatable): in Czech, type `dnesje ` and swipe down → `dnes je`; swipe down again → the next candidate replaces both words; swipe up back to the start → `dnesje`. Type `Dnesje ` → `Dnes je`. Type `mastoho ` → `máš toho`. Type `nebo ` and swipe down → normal corrections first. Type `dnesxje ` → no split.

### Task 3: One-typo words from the word list

Spec section "Addition: one-typo words from the word list".

**Files:**
- Create: `KeyboardCore/Sources/KeyboardCore/Suggestions/CloseWords.swift`
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/WordList.swift`
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/RankingTuning.swift`
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/CandidateRanking.swift` (`corrections`)
- Modify: `swipey-keyboard/Service/WordListCandidateProvider.swift` (`candidates(for:after:language:)`)

**Interfaces:**
- Consumes: Task 1's `corrections(typed:completions:userWords:guesses:splits:typedIsKnown:locale:)`.
- Produces:
  - `WordList.words(matchingFolded folded: String) -> [ScoredWord]` (public): every record whose folded key equals `folded` (`lowerBound ..< upperBound` with `prefixOnly: false`), so `dobre` gives both `dobře` and `dobré`.
  - `CloseWords.find(near word: String, list: WordList?, previous: PreviousWord, locale: Locale) -> [String]` (public, `nonisolated enum CloseWords`): best `RankingTuning.closeWordLimit`, best first, case-shaped to `word` with `CaseMatching.apply(shapeOf:to:isUserWord: false, locale:)`.
  - `corrections` gains `closeWords: [String]` and `closeWordsFirst: Bool`.

- [ ] **Step 1: Tuning values in `RankingTuning`:** `closeWordLimit = 3`, `closeWordMinLetters = 3`, `closeWordMinFrequency = 40`.

- [ ] **Step 2: Add `WordList.words(matchingFolded:)`.**

- [ ] **Step 3: Implement `CloseWords.find`**
  - Return `[]` when `list` is nil or the folded word has fewer than `closeWordMinLetters` characters.
  - Variants of the folded word at distance exactly 1 over the alphabet `abcdefghijklmnopqrstuvwxyz`: each deletion, each substitution, each insertion (including at both ends), each swap of two neighbours. Collect in a `Set`, remove the folded word itself.
  - For each variant, `list.words(matchingFolded:)`; keep words with `frequency >= closeWordMinFrequency`.
  - Score `Double(frequency) + pairWeight * Double(list.pairScore(previous: previous, word: $0.word) ?? 0)`; sort by score descending, ties by word ascending (deterministic); case-shape; dedupe by `Folding.caseKey`; prefix `closeWordLimit`.

- [ ] **Step 4: Extend `CandidateRanking.corrections`** with `closeWords` and `closeWordsFirst`. Final order before the existing `seen` dedupe:
  - typed unknown: `splits + (closeWordsFirst ? closeWords + completions : completions + closeWords) + rest`
  - typed known: `(closeWordsFirst ? closeWords + completions : completions + closeWords) + rest + splits`
  - `rest` is today's saved close words + spell-checker guesses. Close words skip `shapeAndDeduplicate` like splits (already shaped).

- [ ] **Step 5: Wire it in `WordListCandidateProvider.candidates(for:after:language:)`**
  - `closeWords: CloseWords.find(near: word, list: list, previous: previous, locale: language.locale)`
  - `closeWordsFirst: list?.completions(prefix: word, limit: 1).isEmpty ?? true`

- [ ] **Step 6: Build check** (Global Constraints). Expected exit 0.

- [ ] **Step 7: Commit**

```bash
git add KeyboardCore/Sources/KeyboardCore/Suggestions swipey-keyboard/Service/WordListCandidateProvider.swift
git commit -m "Offer common words one typo away when swiping down"
```

- [ ] **Step 8: Device checks for the user:** type `mam se velmi dovre ` and swipe down → `dobře` first. Type `dobr` and swipe down → completions (`dobře`, `dobré`) before one-typo words. Type `dobbre ` → `dobře`. Type `je ` and swipe down → no one-typo words (too short).
