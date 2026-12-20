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

## Tune the swipe-down typo costs

Swipe down now scores one-typo words as word frequency minus the cost of their kind of typo (`RankingTuning`: `neighborKeyCost`, `swappedLettersCost`, `missedLetterCost`, `extraNearLetterCost`, `extraLetterCost`, `farKeyCost`; neighbours come from `KeyNeighbors`). The values were picked on a handful of words with a probe against the bundled lists (2026-12-12), not on a device.

- Try them on a device and note words that come out wrong, with the word before them: the previous word's pair score (`RankingTuning.pairWeight`) can outweigh a typo cost (at a sentence start `He …` gets 36 points, so `hoe` → `how` only just wins).
- Known open case: `wat` gives `at` before `what` (the `w` counts as a finger brushing the key next to `a`). Decide whether that is acceptable.
- Accent-only fixes (`mas` → `máš`) still lead as a special case in `CandidateRanking.corrections(…)`. Costs alone can't replace it: `má` (87, an extra `s` next to `a`) still beats `máš` (53).
- `KeyNeighbors` merges the neighbours of all of a language's layouts (Czech QWERTY and QWERTZ differ in `y` and `z`). Pass the chosen layout in if that turns out to matter.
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

## Recent tab looks empty in the first visit

On the very first use the recent list is empty, so the panel opens on Smileys. If the user picks an emoji and then taps the Recent tab in the same visit, the grid is blank: new emoji only join the shown list when the panel closes (so the list never shifts under the finger). A blank grid with no explanation looks broken.

- Found in review, 2026-12-20. Not started.
- Options: a short empty-state message in the Recent tab (a String Catalog key), or hide the Recent tab while the shown list is empty.
- Where to start: `EmojiPanelView.emoji` (the `.recent` case shows `recent`), and `KeyboardViewModel.recentEmoji`, which catches up with `latestRecentEmoji` when the panel closes.
