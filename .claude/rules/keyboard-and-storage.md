---
paths:
  - "swipey-keyboard/**/*.swift"
  - "KeyboardCore/**/*.swift"
---

# Keyboard extension and storage

## Limits
- **No network calls** in the extension or `KeyboardCore`. The setup screen promises that nothing typed leaves the device, and iOS doesn't enforce it with Full Access on.
- iOS kills extensions that use too much memory. Keep the word lists memory-mapped (`WordList`); never load one into Swift collections.
- Without Full Access the App Group can't be reached. Typing must still work with default settings.
- `documentContextBeforeInput` can be `nil` or cut short by the host app. A gesture with no context does nothing, except deleting (swipe left, or holding delete), which sends one plain delete like the delete key.

## Where code goes
- Text rules, ranking and layouts are pure functions in `KeyboardCore`, which has no UIKit or SwiftUI. They return `[TextEdit]`; only `ProxyTextEditor` touches `textDocumentProxy`.
- `TouchClassifier` is the only place that decides what a touch means. Touches come from UIKit (`TouchSurface`), because `DragGesture` follows one finger and loses letters in two-thumb typing.
- Count text in `Character`s, so emoji and accents are never cut in half.

## Shared files
- The app and the extension are separate processes sharing JSON files in the App Group. Each file has one writer: the app writes `theme.json` and `settings.json`, the extension writes `keyboard-state.json`.
- Both write `user-dictionary.json`, so re-read it right before each change.
- New fields decode with a default (`decodeIfPresent`), or an update resets the user's saved data.
