# Context-ranked word prediction Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rank suggestions by word frequency and the previous word from a built-in Czech/English word list, add next-word predictions, and make the bar tappable and in step with swipe-down cycling.

**Architecture:** A Python script turns Leipzig corpora into one memory-mapped binary file per language. `KeyboardCore` gets a `WordList` reader, a `PreviousWord` finder and a rewritten `CandidateRanking`. A new `WordListCandidateProvider` in the extension combines the list, the user's words and `UITextChecker`, and the view model drives a three-mode suggestion bar.

**Tech Stack:** Swift 6 (default MainActor), SwiftUI, iOS 17+, `KeyboardCore` Swift package, Python 3 (standard library only) for the data script.

**Spec:** `docs/superpowers/specs/2026-12-02-context-word-prediction-design.md`

**No tests (user's choice).** Each task is verified by building, and the core tasks also by a throwaway harness in the session scratchpad. The harness is never committed. The user does the final check on the device.

## Global Constraints

- Everything stays on the device. Nothing is downloaded at runtime.
- Each language file is at most ~8 MB, and is read memory-mapped (`Data(contentsOf:options: .alwaysMapped)`) without building Swift collections of the whole list.
- Under 5 ms per keystroke for bar lookups.
- Saved words lead from **3 typed letters**. Below that, they're scored together with the list's words, and saved words the list doesn't know get a modest fixed bonus.
- At most **2 of 3** bar slots go to saved words when other candidates exist.
- Saved-word ties: higher score, then the shorter word, then file order. Never alphabetical.
- Default MainActor isolation, no `@MainActor` annotations. Cross-boundary value types are `nonisolated` + `Sendable` (`.claude/rules/concurrency.md`).
- Every user-visible string goes in `Localizable.xcstrings` (repo root) with a symbolic key and a translator comment (`.claude/rules/localization.md`).
- Stacks set `spacing:` explicitly, use tokens from `Spacing`/`CornerRadius`, use `.textStyle`, and keep each view property ≤30 lines (`.claude/rules/ui-patterns.md`).
- The project uses file-system synchronized groups: a file placed in a target's folder joins that target. No `.pbxproj` edits needed.
- Build check (used by every task): `xcodebuild -project swipy-keyboard-ios.xcodeproj -scheme swipy-keyboard-ios -destination 'generic/platform=iOS Simulator' build -quiet`. Expected: exit 0, no new SwiftLint warnings in the files you touched.

## Review Focus

1. **Folding mismatch between Python and Swift.** If the script's folded form differs from Swift's `folding(options: [.caseInsensitive, .diacriticInsensitive], locale:)` for any letter (`ů`, `ř`, `Ř`, `ě`), prefix search silently misses words. Expected: `dek` finds `děkuju`, `pritel` finds `přítel`, `RIK` finds `říkat`. The checks are in Task 2, Step 3.
2. **Curly apostrophe.** iOS types `’` by default. Expected: `don’t` and `don't` fold the same, so English contractions are found. Both script and reader turn `’` into `'` before folding. The check is in Task 2, Step 3.
3. **Missing, truncated or wrong-version file.** Expected: no crash. The provider falls back to `UITextChecker` alone. The check is in Task 2, Step 3 (truncated data throws) and in Task 4, Step 3.
4. **Little or no context from the host** (`documentContextBeforeInput` nil, empty or cut mid-text). Expected: the previous word is the sentence start. An empty field shows sentence-start predictions, capitalized while shift is on. The check is in Task 3, Step 2.
5. **Host text changes during a cycle** (the user taps elsewhere in the text). Expected: the bar leaves Cycling at once and doesn't apply a stale tap. The check is in Task 6, Step 4.

---

### Task 1: Word list build script and data files

**Files:**
- Create: `scripts/build-wordlist.py`
- Create: `swipey-keyboard/Resources/WordLists/wordlist-cs.bin`, `swipey-keyboard/Resources/WordLists/wordlist-en.bin` (generated, committed)
- Modify: `.gitignore` (add `scripts/corpora/`)

**Interfaces:**
- Produces: the binary format below, which Task 2 reads. Both sides must match it exactly.

**Binary format v1 (little-endian):**

```
Header, 32 bytes
  0   4  magic "SWWL"
  4   u32 version = 1
  8   u32 wordCount N
  12  u32 recordsOffset        N records of 16 bytes, sorted by folded UTF-8 bytes (byte order)
  16  u32 stringsOffset        UTF-8 blob
  20  u32 followersOffset      u32 entries
  24  u32 sentenceStartFollowersStart  (index into followers, in entries)
  28  u32 sentenceStartFollowersCount
Record, 16 bytes
  u32 foldedOffset   (into strings)
  u32 displayOffset  (into strings)
  u8  foldedLength   (bytes)
  u8  displayLength  (bytes)
  u8  frequency      clamp(round(8 * ln(count)), 0, 255)
  u8  followerCount
  u32 followersStart (index into followers, in entries)
Follower entry, u32: (wordIndex << 8) | pairScore
  pairScore = clamp(round(8 * ln(1000 * count(prev, w) / count(prev))), 1, 255)
  sorted by pairScore descending
```

**Folding (must equal Swift's):** replace `’` with `'`, NFD, drop combining marks (Unicode category `Mn`), lowercase, NFC.

- [ ] **Step 1: Download the corpora.** Into `scripts/corpora/` (ignored), from `https://downloads.wortschatz-leipzig.de/corpora/`: one Czech and one English collection of about 1M sentences, news + web if available (for example `ces_news_2023_1M`, `ces_web_2019_1M`, `eng_news_2023_1M`, `eng-com_web-public_2018_1M`; check that the names exist). Record the exact names in the script's header comment.
- [ ] **Step 2: Write `scripts/build-wordlist.py`.** Usage: `python3 scripts/build-wordlist.py --lang cs --out swipey-keyboard/Resources/WordLists/wordlist-cs.bin scripts/corpora/<dir>/*-sentences.txt`, plus a `--query <prefix>` / `--followers <word>` debug mode that reads a built file.
  - Tokenize like `WordRanges`: runs of letters, with `'`, `’` or `-` allowed between letters. Drop tokens with digits.
  - Sentence-start marker: before each line's first word.
  - Display form: lowercase with the locale, unless at least 80% of the word's mid-sentence occurrences are capitalized; then keep the capitalized form (`Praha`).
  - Keep the top words (start: 150 000 for `cs`, 80 000 for `en`). For each word keep the top 16 followers, with each pair seen at least 3 times. Lower the counts until the file is ≤ 8 MB.
  - Header comment: source corpora, CC BY 4.0, and how to rerun.
- [ ] **Step 3: Generate both files and sanity-check them.**
  - Run: `ls -l swipey-keyboard/Resources/WordLists/`. Expected: each file is ≤ 8 MB.
  - Run: `python3 scripts/build-wordlist.py --query dek swipey-keyboard/Resources/WordLists/wordlist-cs.bin`. Expected: `děkuju` or `děkuji` among the first 3.
  - Run: `--followers dobrý` (cs). Expected: `den` among the first 5.
  - Run: `--followers new` (en). Expected: `york` or `York` among the first 5.
  - Run: `--query t` (en). Expected: `the` first.
- [ ] **Step 4: Commit.**
  ```bash
  git add .gitignore scripts/build-wordlist.py swipey-keyboard/Resources/WordLists
  git commit -m "Build Czech and English word lists from the Leipzig corpora"
  ```

### Task 2: `WordList` reader and `PreviousWord`

**Files:**
- Create: `KeyboardCore/Sources/KeyboardCore/Suggestions/WordList.swift`
- Create: `KeyboardCore/Sources/KeyboardCore/Suggestions/ScoredWord.swift`
- Create: `KeyboardCore/Sources/KeyboardCore/Suggestions/PreviousWord.swift`
- Create: `KeyboardCore/Sources/KeyboardCore/Text/Folding.swift`

**Interfaces:**
- Consumes: the format from Task 1.
- Produces:
  ```swift
  public nonisolated enum PreviousWord: Sendable, Equatable { case sentenceStart; case word(String) }
  public nonisolated struct ScoredWord: Sendable, Equatable { public let word: String; public let frequency: Int }
  public nonisolated final class WordList: Sendable {
      public init(contentsOf url: URL) throws      // throws WordList.LoadError on bad magic/version/size
      public func completions(prefix: String, limit: Int) -> [ScoredWord]   // best frequency first
      public func followers(of previous: PreviousWord) -> [(word: ScoredWord, pairScore: Int)]
      public func frequency(of word: String) -> Int?
      public func pairScore(previous: PreviousWord, word: String) -> Int?
  }
  nonisolated enum Folding { static func fold(_ word: String, locale: Locale) -> String }  // internal
  ```

- [ ] **Step 1: Implement `Folding.fold`.** Replace `’` with `'`, then `folding(options: [.caseInsensitive, .diacriticInsensitive], locale:)`. `CandidateRanking`'s private `fold` switches to it (Task 3).
- [ ] **Step 2: Implement `WordList`.** Store the mapped `Data` and the header values. Read fields with `loadUnaligned(fromByteOffset:as:)` plus `UInt32(littleEndian:)`.
  - `completions`: fold the prefix, binary-search the lower and upper bounds of the prefix range in the records (compare UTF-8 bytes), then scan that range and keep the best `limit` by frequency.
  - Looking up a word (`frequency`, `pairScore`, `followers(of: .word)`): fold it and find the matching folded records. Prefer the record whose display form, lowercased, equals the word lowercased. Otherwise take the most frequent record.
  - Keep the `Sendable` conformance safe: only `let` stored properties of `Sendable` types.
- [ ] **Step 3: Check it with a throwaway harness (never committed).** In the scratchpad, create a SwiftPM executable that depends on `KeyboardCore` by its absolute path and loads `wordlist-cs.bin` and `wordlist-en.bin`. Expected output:
  - cs `completions("dek", 3)` contains `děkuju` or `děkuji`
  - cs `completions("pritel", 3)` contains `přítel`
  - cs `completions("RIK", 5)` contains a word starting `řík`
  - en `completions("don’t", 1)` and `completions("don't", 1)` are equal and non-empty
  - en `completions("t", 3).first?.word == "the"`
  - `followers(of: .word("New"))` (en) has `York` in the top 5
  - `followers(of: .sentenceStart)` is non-empty
  - `try WordList(contentsOf: <a copy of the file truncated to 20 bytes>)` throws
  - timing: 1000 × `completions("a", 3)` averages < 5 ms

  Run with `swift run -c release`.
- [ ] **Step 4: Build check** (Global Constraints). Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Read the word list memory-mapped"` (the four new files).

### Task 3: Previous-word finder and context ranking

**Files:**
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/PreviousWord.swift` (add the finder)
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/CandidateRanking.swift` (rewrite)
- Create: `KeyboardCore/Sources/KeyboardCore/Suggestions/Candidate.swift`
- Create: `KeyboardCore/Sources/KeyboardCore/Suggestions/RankingTuning.swift`

**Interfaces:**
- Consumes: `PreviousWord`, `Folding` (Task 2).
- Produces:
  ```swift
  public extension PreviousWord {
      /// The word before the one starting `offset` characters from the cursor (≤ 0).
      static func find(in context: TextContext, beforeOffset offset: Int) -> PreviousWord
  }
  public nonisolated struct Candidate: Sendable, Equatable {
      public var word: String; public var frequency: Int?; public var pairScore: Int?; public var isUserWord: Bool
  }
  public nonisolated enum CandidateRanking {
      public static func completions(typed: String, candidates: [Candidate], locale: Locale) -> [String]
      public static func predictions(candidates: [Candidate]) -> [String]
      public static func corrections(typed: String, completions: [String], userWords: [Candidate], guesses: [Candidate], locale: Locale) -> [String]
  }
  nonisolated enum RankingTuning {
      static let ownWordsLeadFromLetters = 3
      static let maxOwnWordsInBar = 2
      static let barSlots = 3
      static let completionLimit = 8
      static let pairWeight = 1.5
      static let unknownOwnWordBonus = 40     // over frequency 0; tune so `t` still gives `the`
  }
  ```

- [ ] **Step 1: Implement `PreviousWord.find`.** Use `context.before` with the last `-offset` characters dropped. Skip trailing spaces.
  - If the next character back is `.`, `!`, `?` or a newline, return `.sentenceStart`.
  - Otherwise skip other punctuation (`,`, `:`, `;`, quotes) and take the last word using `WordRanges`.
  - If there's no word, return `.sentenceStart`.
- [ ] **Step 2: Check `find` in the Task 2 harness.** Expected:
  - `"dobrý d"` with offset `-1` → `.word("dobrý")`
  - `"Ahoj. D"` with offset `-1` → `.sentenceStart`
  - `"ano, d"` with offset `-1` → `.word("ano")`
  - `""` with offset `0` → `.sentenceStart`
  - `"\nd"` with offset `-1` → `.sentenceStart`
- [ ] **Step 3: Implement the ranking.** `score = (frequency ?? 0) + pairWeight × (pairScore ?? 0)`. A user word with `frequency == nil` gets `+ unknownOwnWordBonus`. Order: score descending, then shorter word, then input order.
  - `completions`:
    - With `typed.count >= ownWordsLeadFromLetters`: user words first (sorted by score), then the rest.
    - Below that: one merged order.
    - Then enforce the 2-of-3 cap: if more than `maxOwnWordsInBar` user words are in the first `barSlots` and a non-user word exists, move the best non-user word into slot 3.
    - Then case-shape and deduplicate as `merge` does today, and cut at `completionLimit`.
  - `predictions`: one merged order, with user words included only if they come with a `pairScore`. Apply the same cap. No case shaping (Task 5 capitalizes).
  - `corrections`: `completions` as given, then user words within the edit-distance limit (today's rule: 1 for ≤3 letters, 2 otherwise), then guesses, both by score. Deduplicate across all three; the typed word is excluded.
- [ ] **Step 4: Check it in the harness** with hand-built candidates. Expected:
  - `completions(typed: "t", [the(f 120), tralala(user, nil)])` → `["the", "tralala"]`
  - `completions(typed: "tra", [trail(f 60), tralala(user, nil)])` → `["tralala", "trail"]`
  - three user words + one list word, typed `"tra"` → slot 3 is the list word
  - `corrections(typed: "děku", completions: ["děkuju"], userWords: [], guesses: [deku, dělu])` → `["děkuju", "deku", "dělu"]`
- [ ] **Step 5: Build the package only:** `xcodebuild -scheme KeyboardCore -destination 'generic/platform=iOS Simulator' build -quiet`. Expected: PASS. The app build breaks at the old `CandidateRanking` calls in `TextCheckerCandidateProvider` until Task 4. Commit Tasks 3 and 4 together, so no commit breaks the app.

### Task 4: `WordListCandidateProvider`

**Files:**
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/CandidateProvider.swift`
- Rename and rewrite: `swipey-keyboard/Service/TextCheckerCandidateProvider.swift` → `swipey-keyboard/Service/WordListCandidateProvider.swift`
- Modify: `swipey-keyboard/Service/Fakes/FakeCandidateProvider.swift`
- Modify: `swipey-keyboard/KeyboardViewController.swift:53`
- Modify: `swipey-keyboard/Keyboard/KeyboardViewModel.swift`, `KeyboardViewModel+Suggestions.swift` (call sites only; pass `.sentenceStart` for now, real values come in Task 5)

**Interfaces:**
- Consumes: `WordList`, `CandidateRanking`, `Candidate`, `PreviousWord`.
- Produces:
  ```swift
  public protocol CandidateProvider {
      func completions(for partialWord: String, after previous: PreviousWord, language: Language) -> [String]
      func predictions(after previous: PreviousWord, language: Language) -> [String]
      func candidates(for word: String, after previous: PreviousWord, language: Language) -> [String]
      func reload()
  }
  final class WordListCandidateProvider: CandidateProvider { init(userDictionary: UserDictionaryStorage) }
  ```

- [ ] **Step 1: Change the protocol and the fake.** The fake gains `predictionWords: [String]` and ignores `previous`.
- [ ] **Step 2: Implement `WordListCandidateProvider`.**
  - Load lists lazily per language from `Bundle.main.url(forResource: "wordlist-\(code)", withExtension: "bin")`, with `cs`/`en` from a private switch over `Language`. Cache both successes and failures, so a bad file isn't retried on every keystroke.
  - Build `Candidate`s:
    - list words from `completions(prefix:limit: 50)` plus `pairScore` for the previous word;
    - user words with the list's `frequency`/`pairScore` if known;
    - `UITextChecker` completions (only if the list gave fewer than 3) and guesses, with list scores if known.
  - `candidates(for:)` calls `completions(for:after:)` for step 1 of the swipe order, then `CandidateRanking.corrections`.
  - `predictions` uses `followers(of:)`, plus user words that appear among the followers.
  - Keep the user-word cache and `reload()` as today.
- [ ] **Step 3: Check the fallback.** Temporarily point the Czech file name at a missing resource and run the keyboard in the simulator (`simulator-keyboard-verification` memory note). Expected: Czech completions still appear (from `UITextChecker`) and nothing crashes. Revert the change.
- [ ] **Step 4: Build check.** Expected: PASS.
- [ ] **Step 5: Commit (with Task 3's files).** `git commit -m "Rank suggestions from the word list by frequency and the previous word"`

### Task 5: View model: bar modes, previous word, tap and cycle jump

**Files:**
- Create: `swipey-keyboard/Keyboard/SuggestionBarContent.swift`
- Modify: `KeyboardCore/Sources/KeyboardCore/Suggestions/SuggestionCycler.swift`
- Modify: `swipey-keyboard/Keyboard/KeyboardViewModel.swift`, `KeyboardViewModel+Suggestions.swift`
- Modify: `KeyboardCore/Sources/KeyboardCore/Model/KeyboardSettings.swift` (the setting; the toggle is in Task 7)

**Interfaces:**
- Consumes: `CandidateProvider` (Task 4), `PreviousWord.find` (Task 3).
- Produces:
  ```swift
  nonisolated enum SuggestionBarContent: Sendable, Equatable {
      case completions([String])
      case predictions([String])
      case cycling(words: [String], position: Int)
  }
  // KeyboardViewModel
  private(set) var bar: SuggestionBarContent      // replaces barWords
  func onBarWordTapped(at index: Int)
  // SuggestionCycler
  public private(set) var words: [String]          // was private
  public mutating func jump(to index: Int) -> Outcome   // .none if out of range or no cycle
  // KeyboardSettings
  public var nextWordPredictions: Bool             // default true, decodeIfPresent
  ```

- [ ] **Step 1: Add the setting** to `KeyboardSettings` (init parameter, `CodingKeys`, decode with a default, encode).
- [ ] **Step 2: Cycler.** Make `words` readable and add `jump(to:)`, which sets `position` and returns `.replace(with: words[index])`.
- [ ] **Step 3: Bar content in `refresh(for:)`.** In priority order:
  1. A cycle is active (`!cycler.words.isEmpty` and `cycleContext?.isSamePlace(as: context) == true`): `.cycling(words: cycler.words, position: cycler.position)`.
  2. A word is being typed (today's `completions(for:)` guard): `.completions`, the first 3 of `candidateProvider.completions(for:after:language:)`. The previous word is `PreviousWord.find(in: context, beforeOffset: -word.count)`.
  3. `settings.nextWordPredictions`, the bar is visible, and `context.before` is empty or ends with whitespace: `.predictions`, the first 3 of `predictions(after: PreviousWord.find(in: context, beforeOffset: 0))`. Capitalize each word's first letter when `shift == .on`.
  4. Otherwise `.completions([])`.

  `nextSuggestion()` passes `PreviousWord.find(in: context, beforeOffset: word.startOffsetFromCursor)` to `candidates(for:after:language:)`.
- [ ] **Step 4: `onBarWordTapped(at:)`.** Read `editor.context()`. If the bar content no longer matches that context (rebuild it the way Step 3 does and compare), ignore the tap.
  - `.completions`: `performTyping([.deleteBackward(count: typed.count), .insert(word)])`, then type a space through the same smart-punctuation path as the space key. Extract `type(_ text: String)` from `type(_ key: KeySpec)` so both use it.
  - `.predictions`: insert the word, then the space, the same way.
  - `.cycling`: `apply(cycler.jump(to: index), to: focusedWord, in: context)`, as `nextSuggestion` does.
- [ ] **Step 5: Keep the view compiling.** Until Task 6, `KeyboardRootView.suggestionBar` passes `words: viewModel.bar.words`. `SuggestionBarContent.words` is a computed property returning the list in any mode.
- [ ] **Step 6: Build check.** Expected: PASS.
- [ ] **Step 7: Commit.** `git commit -m "Drive the suggestion bar from completions, predictions or the cycle"`

### Task 6: Tappable, scrolling suggestion bar

**Files:**
- Modify: `swipey-keyboard/Keyboard/SuggestionBarView.swift`
- Modify: `swipey-keyboard/Keyboard/KeyboardRootView.swift:33-36`
- Modify: `Localizable.xcstrings` (accessibility strings)

**Interfaces:**
- Consumes: `SuggestionBarContent`, `onBarWordTapped(at:)` (Task 5).
- Produces: `SuggestionBarView(content: SuggestionBarContent, theme: Theme, onSelect: (Int) -> Void)`.

- [ ] **Step 1: Completions and predictions.** Three equal slots as today. Each filled slot is a `Button(action:)` calling `onSelect(index)`, with the word as its label (`Text(verbatim:)`, since it's user content). Empty slots stay hidden from accessibility.
- [ ] **Step 2: Cycling.** A horizontal `ScrollView` with `HStack(spacing: Spacing.space4)` of buttons, one per word, each at least one-third of the bar's width.
  - The current word has an accent-colored background (`Color(theme.accent)`, `CornerRadius` token) and the `.isSelected` accessibility trait.
  - Scroll to it with `.scrollPosition(id:anchor: .center)`, animated by `.animation(reduceMotion ? nil : .default, value: position)`.
  - Use `.scrollBounceBehavior(.basedOnSize)`.
- [ ] **Step 3: Previews.** One `#Preview` per mode: completions; predictions; cycling with 6 words at position 3.
- [ ] **Step 4: Check in the simulator** (memory note `simulator-keyboard-verification`). Taps need the user's device. The device check list for the user:
  1. type `dobrý ` → the bar shows predictions including `den`, and tapping it inserts `den `;
  2. type `děku`, tap a bar word → it replaces `děku` and adds a space;
  3. type `děku `, swipe down → the bar switches to the cycle list, `děkuju` is highlighted, and further swipes scroll the bar;
  4. tap elsewhere in the text during a cycle → the bar leaves Cycling.
- [ ] **Step 5: Build check.** Expected: PASS.
- [ ] **Step 6: Commit.** `git commit -m "Make the suggestion bar tappable and follow swipe cycling"`

### Task 7: Settings toggle, credits, docs

**Files:**
- Modify: `swipy-keyboard-ios/Scenes/Settings/SettingsView.swift` (typing section, plus a new credits section at the end)
- Modify: `Localizable.xcstrings`
- Modify: `design.md` (the "Suggestion bar content" bullet and the "Czech spell-checker spike" note)

**Interfaces:**
- Consumes: `KeyboardSettings.nextWordPredictions` (Task 5).

- [ ] **Step 1: Toggle.** `Toggle(isOn: $viewModel.settings.nextWordPredictions) { Text(.settingsNextWordPredictions) }` under the suggestion bar toggle, with `.disabled(!viewModel.settings.suggestionBarVisible)`.
  - `settingsNextWordPredictions`: "Suggest the next word". Comment: "Settings switch: show likely next words in the suggestion bar after a space."
- [ ] **Step 2: Credits.** Add a section whose footer is `Text(.settingsWordListCredit)`.
  - `settingsWordListCredit`: "Word frequencies from the Leipzig Corpora Collection, licensed CC BY 4.0." Comment: "Credit for the built-in word list, at the bottom of settings."
- [ ] **Step 3: `design.md`.**
  - Replace "After a space the bar is empty in v1… no list position is highlighted in it" with a pointer to the spec's section 7.
  - Add to the spike note: on the user's device (2026-12-02), Czech guesses work, including adding diacritics.
- [ ] **Step 4: Build check.** Expected: PASS.
- [ ] **Step 5: Measure memory.** Run the keyboard on the simulator with both languages used (switch language once) and read the extension's memory in Xcode's debug gauge. Write the number down for the PR.
- [ ] **Step 6: Commit.** `git commit -m "Add the next-word setting and word list credits"`
