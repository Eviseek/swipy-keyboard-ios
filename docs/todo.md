# To do

Found while trying the first version on a device (2026-12-01). Not started.

# Typing and suggestions

## Prefer suggestions close to the typed length

Typing `id` offers `identification` instead of fixing it to `is`. A word much longer than what was typed is rarely what the user meant; words of the same or similar length should come first.

- Found on a device (2026-12-08) with the swipe-down correction of a finished word, not the suggestion bar while typing. The cause is not investigated yet.
- Where to start: `KeyboardCore/Sources/KeyboardCore/Suggestions/CandidateRanking.swift`. `corrections(…)` puts the completions ahead of close words (`closeWords`) unless `closeWordsFirst`, and `completions(typed:…)` orders those completions by frequency only. Find out which path `id` takes (is it a known word, `typedIsKnown`?) before changing the order. `WordList.completions(prefix:limit:)` picks prefix matches by frequency.
- Idea: score by length difference to the typed word (with a named weight in `RankingTuning`), so `is` (1 letter changed, same length) beats `identification` (12 letters longer). Keep real completions for longer typed prefixes, where finishing the word is the point.

## Remove the space before punctuation

Typing `how are you ` and then `?` gives `how are you ?`. The space before `?`, `!`, `.`, `,` (and probably `:`, `;`) should be removed: `how are you?`.

- Today `SmartPunctuation.edits(afterTyping:…)` (`KeyboardCore/Sources/KeyboardCore/Text/SmartPunctuation.swift`) moves the mark in front of the space only when the keyboard added that space itself (`afterAutoSpace`, after a swipe-typed word or a suggestion). A space the user typed is left in place.
- Expected: one space before the mark is deleted, the mark goes right after the word, and the usual space after it is added as today.
- Watch out for: web and email addresses (`isWebAddress`, address fields), numbers (`3 .5`?), several spaces in a row, a mark typed at the start of the text, and the `smartPunctuation` setting turning it all off.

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
