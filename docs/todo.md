# To do

Found while trying the first version on a device (2026-12-01). Not started.

# Bugs

## Held delete starts deleting about 1 second late

Holding the delete key does nothing for about a second, then the repeat starts. It should start deleting immediately.

- Found on a device (2026-12-03). The cause is not investigated yet.
- Where to start: `swipey-keyboard/Touch/TouchThresholds.swift` (`deleteRepeatDelay`, 500 ms), `swipey-keyboard/Touch/TouchClassifier.swift` (holding delete waits for that delay, and lifting after a repeat deletes nothing more), and `swipey-keyboard/Touch/TouchTracker.swift` (`repeatDelete(send:)`, the repeat loop).
- Open question: the configured delay is 500 ms, but the felt delay is about 1 s. Find out where the rest comes from before changing values.
- Expected: the first character goes on touch-down, then a short pause, then the repeat, as the system keyboard does. A tap must still delete exactly one character.
- Found 2026-12-03: iOS delayed touches near the screen edges (shift, delete) while checking for its own edge swipes, so they reached the keyboard late. `KeyboardViewController.viewDidAppear` now turns that off (`delaysTouchesBegan = false`), and the pressed color on delete shows at once. Recheck the held-delete timing on a device; what's left should be only `deleteRepeatDelay`.

# Features

## Caps lock on a double tap of shift

Today shift has two states, off and on (`swipey-keyboard/Keyboard/ShiftState.swift`), and a tap toggles them (`KeyboardViewModel`, `case .shift`). There is no way to type a whole word in capitals.

Behaviour:

- **One tap:** upper case for the next letter, then back to lower case (as today). One tap while it's on turns it off.
- **Double tap:** caps lock. Every letter is upper case until the user taps shift again.
- **Tap while locked:** back to lower case.

Notes:

- Add a third state (`ShiftState.locked`) instead of a separate `Bool`, so off/on/locked can't conflict (`screen-state.md` idea: one enum, not several flags).
- While locked, `refresh` must not reset shift: today it recomputes shift from the text after every edit (`SmartPunctuation.shouldShift`, `KeyboardViewModel.swift:185`), which would drop the lock after the first letter.
- The double-tap window must be a named threshold next to the others in `swipey-keyboard/Touch/TouchThresholds.swift` (about 300 ms, like the system keyboard), and the clock injectable for tests (`testing.md`).
- The shift key needs a distinct look for locked (filled icon or an underline, like the system `capslock.fill`), with an `accessibilityValue` for off / on / locked. Predictions in the bar should be all caps while locked, not just capitalised (`KeyboardViewModel.swift:213`).
- Open question: should a swipe-down correction of a word typed in caps lock keep it all caps? `CaseMatching` already shapes candidates to the typed word, so probably yes; check on a device.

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
