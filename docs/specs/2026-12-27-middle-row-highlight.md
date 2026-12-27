# Highlight the middle row during a swipe

## Goal

When the user swipes on the keyboard, the middle row (`asdf…`) briefly changes shade and fades back. It suggests the middle row as the natural place to swipe, while swipes keep working from everywhere they work today. The user can pick the highlight color in the Themes screen.

## Behaviour

1. The highlight starts the moment a touch becomes a swipe (the finger has traveled `swipeDistance`), while the finger is still down. Touch-down and ordinary taps never show it.
2. Swipes in any direction trigger it when they start on one of the three rows above the bottom row. A swipe that starts on the bottom row, including the space bar, never does, even if the finger moves up into the other rows.
3. Holding the space bar to move the cursor, long-pressing a key and holding delete don't trigger it.
4. It is one band behind the second row of keys, the full width of the keyboard, edge to edge. Key letters and the accent color of a pressed key draw on top of it.
5. It takes about 0.15 s to ease in and about 0.85 s to ease out, 1 second in total. This doesn't depend on how long the finger stays down.
6. A new swipe during that second starts it again from the shade currently on screen, without a jump.
7. It works the same on the letters, numbers and symbols layers.
8. The color is a new `Theme` color with its own value in the light and dark default themes, slightly darker than the light background and slightly lighter than the dark one.
9. Each theme section in the Themes screen has a color picker for it, and the theme sample shows the color.
10. What swipes do doesn't change. In particular, repeated swipes up or down still step through the suggestions.

## Edge cases

| Case | Expected result |
| --- | --- |
| A flick so fast that the swipe is only recognised on lift | The highlight still shows, once. |
| The finger swipes out and returns to its start, so no action happens | The highlight shows; nothing is typed or deleted. |
| A swipe up or down that starts on the bottom row | It still steps through the suggestions, with no highlight. |
| A swipe that starts above the bottom row and ends on it | The highlight shows: only the start counts. |
| Two fingers swipe at once above the bottom row | One band; the later swipe restarts it. |
| The layer or language changes during the highlight | The band finishes its fade behind the new keys. |
| The emoji panel opens, or the keyboard closes, during the highlight | The highlight is gone when the keys are shown again. |
| A theme saved before this color existed | It loads with its other colors unchanged, and the highlight is derived from its background. |
| Reduce Motion is on | The highlight still shows: it is a color change, not movement. |
| VoiceOver is on | The band is not an element and is not announced. |

## Out of scope

- A setting to turn the highlight off.
- Changing where swipes start or what they do.
- Including the highlight color in the Themes screen's contrast warning.
- Haptics or sound.

## Implementation notes

Constraints found in the code, for the plan to respect:

- `TouchClassifier` stays the only place that decides a touch is a swipe. It has to report the start of a swipe as well as its result, and `ended(at:)` calls `moved(to:)` and drops what it returns, which is where a fast flick would be lost. It already knows whether a touch started on the bottom row (`isInBottomRow(touch.start)`).
- `KeyboardViewModel.onTouch` resets the suggestion cycler for every event except up, down and left swipes. A "swipe began" event must not reset it, or requirement 10 breaks.
- The timer runs on the view model's injected `Clock`, like `showLanguageName()`. Durations go in `KeyboardMetrics`.
- The theme color follows `bottomRow`: decode it with `decodeIfPresent` and derive a fallback from the background.
- The picker's label is a new key in `Localizable.xcstrings`, with a translator comment and every language the catalog has.

## Verification

- Build: `xcodebuild -project swipy-keyboard-ios.xcodeproj -scheme swipy-keyboard-ios -destination 'generic/platform=iOS Simulator' -quiet build` prints nothing.
- Simulator screenshots: the Themes screen shows the new picker and sample in light and dark. A SwiftUI preview or a temporary forced state shows the band behind the right row.
- Check on a device:
  1. Type quickly with two thumbs: the row never flashes.
  2. Swipe left, right, up and down from each of the top three rows: the middle row lights up while the finger is moving, then fades.
  3. Swipe several times quickly: the highlight restarts smoothly.
  4. Swipe down repeatedly: suggestions still advance one by one.
  5. Swipe on the space bar: the language switches with no highlight. Hold and drag on it: the cursor moves with no highlight. Swipe up and down from other bottom-row keys: suggestions change with no highlight.
  6. Swipe on the numbers layer: the second row lights up.
  7. Change the color in the app, save, and reopen the keyboard: the new color is used.
  8. Update over a version with a customised theme: the custom colors are still there.

## Open questions

None.
