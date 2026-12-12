# To do

Found while trying the first version on a device (2026-12-01). Not started.

# Typing and suggestions

## Swipe left after a split deletes only half

Type a word, a space, then swipe down: the correction can split one word into two (a missing-space split, `MissingSpace.splits`), for example `helloworld ` → `hello world `. If the split is wrong and the user swipes left to undo it, only `world` is deleted and `hello` stays. Both words should go, since they came from one correction.

- Found 2026-12-08. Not investigated yet.
- Where to start: `.swipeLeft` in `KeyboardViewModel+Touches.swift` calls `TextActions.deleteWord(in:)`, which only sees the text and deletes one word. The view model has to remember that the last edit was a split suggestion (the `SuggestionCycler` already tracks what swipe down inserted), and swipe left then deletes the whole replacement.
- Open question: should swipe left after a split delete both words, or restore the word as it was typed (`helloworld`)? Swipe up already steps back through the suggestions, so deleting both is probably right for swipe left.
- When does it stop counting? Any typing, cursor move or other edit afterwards should end it, as `cycler.reset()` does today.

## Swipe left stuck at the start of a line

Swiping left deletes words back to the start of the line and then stops: another swipe does nothing, so the user can't get back to the previous line. The delete key goes on into the previous line, and swipe left should do the same: delete the line break, then the words before it.

- **Needs investigation:** found 2026-12-08, but on a later try the same day swipe left did go back into the previous line. It doesn't happen every time, so find the steps that reproduce it before changing code. Note the app, the text and the cursor position the next time it gets stuck. Questions to answer first: does it happen in every app (Notes, Messages, a web field), or only some? Is the line above empty or full of words? Only on a device, or in the simulator too?
- Where to start: `.swipeLeft` in `KeyboardViewModel+Touches.swift` calls `TextActions.deleteWord(in:)`. On paper `deletePreviousWord` already deletes a line break (`deleteBackward(count: 1)` for anything that is not a word or a space), but it returns nothing when `context.before` is empty. A suspect to check, not a confirmed cause: the host app's `documentContextBeforeInput` may stop at the line break and report nothing before it, while the delete key works because it deletes without reading the context. Log `context.before` at the start of a line to find out.

## Second letter capitalized when typing fast

Typing quickly at the start of a sentence sometimes gives `HEllo` instead of `Hello`: shift should apply to the first letter only, but the second letter comes out as a capital too.

- Found on a device (2026-12-08). The cause is not investigated yet. Questions to answer first: does it happen only at a sentence start (auto-shift) or also after a manual shift tap? Only on a device, or in the simulator too? With caps lock never touched?
- Where to start: `KeyboardViewModel.refresh(for:)` sets `shift` from `SmartPunctuation.shouldShift(for:traits:)`, and the double-tap caps lock (`onShiftTapped`, `shiftDoubleTapTask`) is new. Check when shift turns off after a letter, and whether a second touch that starts before the first one lifts (fast typing overlaps touches) still reads the old shift state.

## Rank swipe-down fixes by how likely the mistake is

Swipe down ranks one-typo words by word frequency alone, so every one-letter change counts the same: `mas` → `má` (a letter deleted) is treated as just as likely as `mas` → `máš` (only accents skipped). Score each candidate as **word frequency + how likely this kind of mistake is** (the "noisy channel" model that spell checkers use), so the right fix comes out of one formula.

- Follows the length-ranking fix (2026-12-12), which merges completions and one-typo words by score and puts accent-only fixes first as a special case. This would replace that special case.
- Mistake kinds, from most to least likely: accents skipped only (`mas` → `máš`, cost about 0); a neighbouring key (`nevi` → `není`, `v` and `n` are neighbours); two letters swapped (`teh` → `the`); a missing or extra letter (`hoe` → `home`); a key far away. Each gets a named cost in `RankingTuning`.
- Frequency is already on a log scale (`scripts/build-wordlist.py` stores `8 × ln(count)`), so a cost can be counted in the same points: a cost of 8 means "this mistake is about 2.7× less likely".
- Where to start: `CloseWords.variants(of:)` produces deletions, substitutions, insertions and swaps but drops which kind each variant is. It has to return the edit kind (and, for a substitution, which two letters), so `CloseWords.find` can subtract the cost. Neighbour keys need data per layout (English QWERTY, Czech).
- Cases to check it against: `wat` → `what` before `was`, `dobr` → `dobře` before `době`, `mas` → `máš`, `hoe` → `how`, `id` → `is` or `it`. Tune the costs on a device.
- Later, if needed: a small hand-made override list for cases the formula gets wrong, and learning from the suggestion the user picks after swiping down (needs saved data in the app group and Full Access).

# Animation and UI

## 1. Highlight the middle row during a swipe

While any swipe is in progress, the middle letter row (`asdf…`) turns slightly lighter or darker, depending on the theme. Swipes still work from anywhere; the highlight only suggests the middle row as the natural place to swipe.

- Starts when a touch becomes a swipe (`TouchClassifier` switches to `.swiping` once the finger travels past `swipeDistance`), not on touch-down, so ordinary typing never flashes it.
- Lasts 1 second as one smooth animation: the row eases into the highlight color and then back to its original color. It isn't tied to how long the finger stays down. A new swipe during that second restarts it.
- The 1-second timer must be injectable (a `Clock`), like the language-name fade on the space bar (`KeyboardViewModel.showLanguageName()`).
- Today the classifier reports a swipe only on lift. It will need a "swipe began" event (or the view model an `isSwiping` state) so the view can react while the finger is still moving.
- Theme color (like `bottomRow` in `Theme`), not a computed tint. Animate with `.animation(_:value:)`. A color fade isn't movement, so it can stay with Reduce Motion on; shorten it if it feels distracting.
- Question to settle (open): should the space-bar drag (cursor move) and space swipes (language switch) also show it, or only the swipes on the letter rows?

## 2. Revisit where the long-press strip sits

On a device (2026-12-03) the long-press strip (diacritics, or the row of letters) showed much higher than expected. The strip's own code (`LongPressStripView`, `LongPressStrip`) didn't change; the tap popup now rises to the same height as the strip's selected tile.

- Suspect first: the popup height setting in the app (`KeyboardSettings.popupVerticalOffset`, the slider in `SettingsView`). It moves the strip, and since the pressed-key work it moves the tap popup too. Check its value on the device and retest at 0.
- Then check letters with diacritics (Czech `a`, `e`, `c`) and keys without them (the row strip) separately; they are placed differently (`LongPressStrip.variantTiles` sits over the top row, the row strip over its own row).
- Decide whether the tap popup should follow the slider at all; it was meant for the strip.

# Emoji

## Keep recent emoji in place

Tapping an emoji in the recent list moves it to the front at once, so the whole list shifts under the finger and the next tap hits a different emoji. Recent emoji should stay where they are while the user picks from them.

- Found 2026-12-12. Wanted behaviour:
  - Using an emoji that is already in the recent list doesn't move it at all, now or later.
  - An emoji that is not in the list yet goes to the front, but only after the user closes the emoji panel, never while it is open.
  - The recent list doesn't scroll: it holds as many emoji as fit in the panel. Once it is full, adding a new emoji drops the last one.
- Where to start: `RecentEmoji.adding(_:to:)` puts the emoji first and removes its old place, and `KeyboardViewModel.remember(_:)` (`KeyboardViewModel+Emoji.swift`) calls it on every tap and updates `recentEmoji` right away, which the panel shows. Instead, collect new emoji while the panel is open (skip ones already in the list) and add them when it closes. `RecentEmoji.limit` (24) is a fixed count, and the grid in `EmojiPanelView` is a `ScrollView` with an adaptive `LazyVGrid`.
- Open questions: what counts as closing the panel: switching back to letters, the keyboard going away, or both? Should it still be saved if the keyboard is dismissed while the panel is open? If several new emoji are used in one visit, which goes first: the last one used (newest first, as today)? How many fit without scrolling depends on the panel height and the number of columns (screen width, Dynamic Type), so is the limit a fixed number that fits the smallest screen, or worked out from the layout?
