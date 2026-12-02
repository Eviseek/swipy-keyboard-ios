# Context-ranked word prediction (design)

Date: 2026-12-02. Status: draft for the user's approval.

## Intent

The words the keyboard offers should be the ones the user meant. Today they often aren't:

- The suggestion bar lists the user's own words first in **alphabetical** order, for any prefix match (`CandidateRanking.completions`, `own…sorted()`). With `tralala` saved, typing `t` puts `tralala` before `the`.
- `UITextChecker` doesn't know how common a word is, ignores the previous word, and never learns.
- Bar words can't be tapped, and swipe-down cycles a different list (spelling guesses), so the word seen in the bar may not be reachable at all.

The user wants to **try** a built-in, context-aware word list first (this design). If it leaves a lot of room to improve, a later step adds learning from the user's own typing on the device (option 3 in the conversation). This design must not block that step.

## Goals

1. Rank candidates by **context**: how common the word is, and how likely it is after the previous word.
2. The user's own words come **first when they make sense** (they qualify, see Ranking), ordered by context among themselves, never alphabetically.
3. **Next-word predictions** after a space, in the bar. Can be turned off in the app's settings.
4. **Tap** a bar word to use it.
5. **Swipe-down follows the bar:** the cycle list for a word is the same ranked list the bar showed for it, and while cycling, the bar shows that list, scrolls to the current word and highlights it.
6. Czech and English.

## Non-goals

- Learning from the user's typing (later step, option 3).
- Context beyond the one previous word (no trigrams).
- Our own fuzzy spelling search over the word list; `UITextChecker` keeps producing spelling guesses.
- The diacritics/missing-space repair from `docs/todo.md`. This design builds the word list it will need, nothing more.
- Auto-correct. Nothing changes in the text without a tap or a swipe (`design.md`).

## Anti-goals (failure even if it works)

- The extension killed for memory (limit roughly 50–70 MB).
- Visible lag on a keystroke.
- Any typed text leaving the device. The word list ships in the bundle; nothing is downloaded.
- A saved word the user rarely uses crowding out common words in every slot.

## Constraints

- Keyboard extension: data must be memory-mapped (`Data(contentsOf:options: .alwaysMapped)`), not parsed into Swift dictionaries.
- Logic in `KeyboardCore` (pure, testable), the file reading behind the `CandidateProvider` protocol in `swipey-keyboard/Service/`, per the project rules (`folder-structure.md`, `networking-persistence.md`).
- Default MainActor isolation, Swift 6 (`concurrency.md`).
- All new user-visible strings in `Localizable.xcstrings` with symbolic keys (`localization.md`).
- Data license: credit in the containing app.

## Approaches considered

- **A. Word list only re-orders `UITextChecker`'s candidates.** Smallest change, but the right word can only win if Apple already returned it, and Apple ignores the previous word. Would make the "is option 3 needed?" test misleading.
- **B. Word list finds and ranks candidates (chosen by the user).** Own prefix search for completions and next-word lookups, scored by frequency and previous word; `UITextChecker` as a fallback and as the source of spelling guesses. More work (file format, lookup), but context can actually bring the right word forward, and it's the base the diacritics item needs.

Data source (user picked "built-in list", option 2, over learning from typing and over both): built-in list now, learning later if needed.

## Decided by the user

- Built-in word list with word frequencies and word pairs, Czech and English (option 2). Learning from typing (option 3) only if this leaves a lot of room to improve.
- Approach B.
- Own words first when they make sense, ordered by context, not alphabetically.
- Next-word predictions after a space, with a setting to turn them off.
- Bar words are tappable **and** swipe-down follows the bar's order.
- While swiping, the bar scrolls to show where in the list the user is.
- Saved words lead only from 3 typed letters on; below that they're ranked together with the list ("1b").

## Facts checked

- `UITextChecker` returns Czech guesses on the user's device, including adding diacritics (`design.md`'s simulator spike was a simulator gap). No own fuzzy spelling search is needed. The builder updates the "Czech spell-checker spike" note in `design.md` with this.
- Limitation seen on the device: guesses treat an unfinished word as a typo (`děku` → `deku`, `dělu`, not `děkuju`). Fixed by the swipe-down order in section 5.

## Design

### 1. Data: source and build script

- Source: [Leipzig Corpora Collection](https://wortschatz.uni-leipzig.de/en/download), Czech and English, about 1 million sentences each, mixing news and web text so the language isn't only newspaper style. CC BY 4.0. The exact corpora are the builder's call; record which ones (name and year) in the script and the credits.
- `scripts/build-wordlist.py` (Python 3, standard library only) reads the corpus sentence files and writes one binary file per language. The raw corpus is downloaded by hand into an ignored folder (`scripts/corpora/`, in `.gitignore`); only the script and the generated files are committed.
- Counting:
  - Tokenize words the same way the keyboard does (`WordRanges`: letters including diacritics, apostrophes and hyphens inside a word). Words with digits are dropped.
  - Lowercase with the language's locale. Words that appear mostly capitalized in the middle of sentences (proper names like `Praha`, `London`) keep their capital in the stored form; the case rule is the builder's call, documented in the script.
  - Unigrams: keep the most common words until the file size budget is hit (start: 150 000 for Czech, which has many word forms, 80 000 for English).
  - Bigrams: pairs within a sentence, plus a sentence-start marker as the "previous word" of the first word. Keep, for each previous word, its most likely followers (start: top 16), dropping pairs seen fewer than 3 times.
- Budget: **each language file at most ~8 MB**. Tune the counts above to fit.

### 2. File format (builder's details, these properties required)

- One file per language in the extension bundle: `wordlist-cs.bin`, `wordlist-en.bin`. Little-endian, with a header holding a magic number and a version.
- Words sorted by their **folded** form (lowercase, no diacritics) so a prefix search is a binary search, and `pritel` finds `přítel`, as `CandidateRanking.fold` does today.
- Per word: its display form (with diacritics and stored case) and a frequency score (a small integer, for example a log-scale bucket).
- Per word: its followers as (word index, score), already sorted by score.
- Read memory-mapped, without building Swift collections of the whole list.

### 3. Lookup (`KeyboardCore`)

A `WordList` type over the mapped `Data`, with:

- `completions(prefix:limit:)`: words whose folded form starts with the folded prefix, best by score first.
- `followers(of:)`: the followers of a word, with scores.
- `score(of:)`: the frequency of a word, `nil` if unknown.

A prefix like `a` matches thousands of words, so the lookup must not score every match. Keep the best N while scanning, or pre-sort, as the builder decides. Target: **under 5 ms per keystroke** on the user's phone.

### 4. Context: the previous word

A new pure function in `KeyboardCore/Text/` returns the word before the target word from `TextContext.before`:

- The word being typed (bar) or the focused word (swipe) is the target. The previous word is the word right before it.
- If a sentence end (`.`, `!`, `?`) or a line break comes between them, or there is no word before it, the previous word is the sentence-start marker.
- Other punctuation (`,`, `:`) between them: still use the word. That's the builder's call if the data says otherwise.

### 5. Ranking (`KeyboardCore/Suggestions/CandidateRanking`)

One scoring function for every list:

`score = frequency score + weight × pair score(previous word → candidate)`

The pair score is 0 when the pair isn't in the list. The weight is a tuned constant: start so that a known pair beats a much more common unrelated word.

**When the user's own words go first (decided by the user, "1b"):**

- With **3 or more typed letters**, saved words whose folded form starts with the typed letters go **before** the list's words, ordered among themselves by the score above. (`tra` → `tralala` first.)
- With **fewer than 3 letters**, saved words are scored together with the list's words, in one order. A saved word the list doesn't know gets a modest fixed bonus over the lowest frequency score: it can show up, but it doesn't beat `the` after `t`. (The bonus value is the builder's, tuned so the `tralala`/`t` example holds.)
- Ties between saved words the list doesn't know: shorter word first, then the order in the file. Never alphabetical as the main order. (Claude's call.)
- In the bar, at most **2 of the 3 slots** go to saved words when other candidates exist, so a rarely used saved word never takes every slot. (Claude's call.)
- The threshold of 3 letters is one constant, easy to change after trying it.

Which words come into each list:

| List | Saved words included when | Other candidates |
|---|---|---|
| Bar while typing (`dobr`) | folded form starts with the typed letters (ranked per the rule above) | `WordList.completions`, then `UITextChecker` completions if fewer than 3 |
| Bar after a space (next word) | the list knows them as a follower of the previous word (including the sentence-start marker). Saved words the list doesn't know never appear here, or every saved word would fill the bar at each sentence start. (Claude's call) | `WordList.followers` |
| Swipe-down on a finished word | see the order below | |

**Swipe-down list order (Claude's call), so the first swipe-down gives the bar's first word:**

1. Exactly the list the bar shows for that word as a word being typed (same function, same previous word, same cap on saved words).
2. Then saved words within the edit-distance limit (1 for ≤3 letters, 2 otherwise) that weren't in step 1, by score.
3. Then `UITextChecker` guesses, by score.

Example from the device: `děku` → today the guesses are `deku`, `dělu`, because the spell checker treats an unfinished word as a typo. With step 1, `děkuju` / `děkuji` (completions, ranked by frequency) come first. This is a test case.

- Case shaping, deduplication, dropping the typed word itself and multi-word guesses: as today (`CaseMatching`, `merge`).

### 6. Provider

`TextCheckerCandidateProvider` becomes the place that combines the word list, the user's words and `UITextChecker` (rename it to reflect that, for example `WordListCandidateProvider`). The `CandidateProvider` protocol gains the previous word and a next-word method:

```swift
func candidates(for word: String, after previous: PreviousWord, language: Language) -> [String]
func completions(for partialWord: String, after previous: PreviousWord, language: Language) -> [String]
func predictions(after previous: PreviousWord, language: Language) -> [String]
```

(`PreviousWord`: a word or the sentence start. Names are the builder's.) The word lists load lazily, once per language, and stay mapped. If a file is missing or unreadable, the provider falls back to `UITextChecker` alone, with no crash.

### 7. Suggestion bar

Three modes, decided by the view model. The view only renders:

| Mode | When | Shows | Tap |
|---|---|---|---|
| Completions | a word is being typed (as today: `typingContext` matches) | top 3 completions | replaces the typed word with the tapped one and adds a space (smart punctuation applies as for a typed space) |
| Predictions | right after a space or at an empty sentence start, setting on | top 3 next words | inserts the word and a space |
| Cycling | after a swipe up/down, until the cycle resets | the whole cycle list, scrollable, current word highlighted with the accent color and scrolled into view | replaces the focused word with the tapped one; the cycle position jumps there |

- **Claude's call for the clash between modes:** after a space, the bar shows next-word predictions while the swipe-down target is the word before the space. The first swipe-down switches the bar to Cycling for that word, so the bar always shows what a swipe acts on. When the cycle resets (typing, deleting, cursor moves), the bar returns to Completions/Predictions.
- In Cycling, position 0 (the word as typed) is also shown, so swiping back up is visible.
- The bar becomes tappable: each word is a `Button` with an accessibility label. The keys' `TouchSurface` doesn't cover the bar, so no touch-classifier changes.
- Scrolling in Cycling: a horizontal `ScrollView` with `scrollPosition(id:)`, animated with `.animation(_:value:)` on the position, no animation with Reduce Motion (`ui-patterns.md`).
- **Updates `design.md`:** "After a space the bar is empty in v1" and "swipe cycling does not drive the bar and no list position is highlighted in it" are replaced by this section.

### 8. Setting

- `KeyboardSettings.nextWordPredictions: Bool`, default `true`, decoded with `decodeIfPresent` like the other keys so old settings files keep loading.
- A toggle in `SettingsView`'s typing section, under the suggestion bar toggle, disabled while the bar is hidden. New strings: `settingsNextWordPredictions` (+ translator comment).
- With the bar hidden, no lookups run for the bar at all; swipe-down still ranks with context.

### 9. Credits

A credits line in the containing app (settings footer or an About row, builder's call) naming the Leipzig Corpora Collection and CC BY 4.0, localized.

### 10. Trying it out

The user judges the result on a device. To make that judgment concrete:

- Check the extension's memory with both languages loaded (Xcode memory gauge) and note it in the PR.
- A short list of sample sentences in Czech and English to type, with what the bar showed before and after, goes into the PR description.

## Left to the builder

The exact corpora, the case rule for proper names, the binary layout, the top-N search technique, the weight constant and the counts that fit the 8 MB budget, type and method names, and where the credits line sits.

## Open for later

- Learning from typing (option 3): word and pair counts on the device, an off switch and a "clear" button in the app. The scoring function in section 5 should take extra score sources without restructuring.
- Diacritics/missing-space repair (`docs/todo.md`) reuses the folded index from section 2.
