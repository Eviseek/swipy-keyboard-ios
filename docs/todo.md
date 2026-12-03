# To do

Found while trying the first version on a device (2026-12-01). Not started.

# Bugs

## Held delete starts deleting about 1 second late

Holding the delete key does nothing for about a second, then the repeat starts. It should start deleting immediately.

- Found on a device (2026-12-03). The cause is not investigated yet.
- Where to start: `swipey-keyboard/Touch/TouchThresholds.swift` (`deleteRepeatDelay`, 500 ms), `swipey-keyboard/Touch/TouchClassifier.swift` (holding delete waits for that delay, and lifting after a repeat deletes nothing more), and `swipey-keyboard/Touch/TouchTracker.swift` (`repeatDelete(send:)`, the repeat loop).
- Open question: the configured delay is 500 ms, but the felt delay is about 1 s. Find out where the rest comes from before changing values.
- Expected: the first character goes on touch-down, then a short pause, then the repeat, as the system keyboard does. A tap must still delete exactly one character.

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

## 1. Smooth long-press strip selection

Holding a key and sliding between the options jumps: the selected tile snaps up and its neighbour snaps down.

- Where: `swipey-keyboard/Keyboard/LongPressStripView.swift` (tile lift in `top(of:distance:)`).
- Animate the change of `strip.selected` with `.animation(_:value:)` on the strip, per `ui-patterns.md`, so the lift and color glide between tiles.
- Respect Reduce Motion: drop the movement, keep the color change.

## 2. Bottom row in a slightly different color

The row with the space bar should stand apart from the letter rows: a touch lighter or darker than the other keys, depending on the theme.

- Add a theme color for bottom-row keys (light and dark), not a computed tint in the view (`design-tokens.md`, "No calculations in views").
- Themes the user creates in the app need the new color too.

## 3. Fade the language name on the space bar

The language label (`◁ English ▷`) is shown at full strength all the time.

- At rest: foreground at 20–30% opacity.
- Right after switching language with a swipe: full opacity for 1 second, then fade back.
- Where: `KeyFace` for `.space`, and the language switch in `KeyboardViewModel.switchLanguage()`. The view model exposes a "just switched" state; the view animates the opacity.
- The timer must be injectable (a `Clock`), per `testing.md`.

## 4. Long-press options on the period key

Long-pressing `.` should open the same strip as the diacritics, with: `!` `@` `#` `,` `.` `?`

- `.` is the default (selected when the strip opens).
- Add them as the period key's `variants` in `KeyboardCore/Sources/KeyboardCore/Layouts/LayoutData.swift`. `TouchClassifier` already gives a long press to every character key, so no touch changes should be needed.
- Check that the strip picks the default by position, not by being the first tile.
- Typing one of these must still go through smart punctuation (auto-space after `?` and `!`).

## 5. Highlight the middle row during a swipe

While any swipe is in progress, the middle letter row (`asdf…`) turns slightly lighter or darker, depending on the theme. Swipes still work from anywhere; the highlight only suggests the middle row as the natural place to swipe.

- Starts when a touch becomes a swipe (`TouchClassifier` switches to `.swiping` once the finger travels past `swipeDistance`), not on touch-down, so ordinary typing never flashes it.
- Lasts 1 second as one smooth animation: the row eases into the highlight color and then back to its original color. It isn't tied to how long the finger stays down. A new swipe during that second restarts it.
- The 1-second timer must be injectable (a `Clock`), as in item 3.
- Today the classifier reports a swipe only on lift. It will need a "swipe began" event (or the view model an `isSwiping` state) so the view can react while the finger is still moving.
- Theme color, not a computed tint (same as item 2). Animate with `.animation(_:value:)`. A color fade isn't movement, so it can stay with Reduce Motion on; shorten it if it feels distracting.
- Question to settle (open): should the space-bar drag (cursor move) and space swipes (language switch) also show it, or only the swipes on the letter rows?

## 6. Pressed state for every key, not only characters

Today only character keys react to a press: their popup appears above the key (`PressMark`, `PressFeedbackView`). Shift, delete, space, return, the layer switch (`123`), emoji and globe show nothing.

- Every key fills with the theme's highlight color while a finger is on it, and returns to its normal color when the finger lifts.
- Non-character keys get only this fill, no popup above. Character keys keep their popup.
- Where: `KeyboardViewModel.onPress(_:)` builds a mark only for character keys; it needs a "pressed key" state for every key, which `KeyView` reads to switch its background.
- Works with several fingers (two-thumb typing): each key down is lit, and a key that fires early because another finger landed stops being lit at that moment.
- A held delete stays lit for the whole repeat.
- Fade back with `.animation(_:value:)`. A color change, so fine with Reduce Motion on.
