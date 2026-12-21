---
paths:
  - "swipy-keyboard-ios/**/*.swift"
  - "swipey-keyboard/**/*.swift"
---

# Design tokens

- No magic numbers in views. Use `Spacing`, `CornerRadius` and `AppTextStyle`; keyboard sizes and animation times go in `KeyboardMetrics`.
- The app and the extension each have their own token files in `Library/Constants/`. Add a missing step to the target that needs it.
- Name spacing and radius tokens by value (`space8`, `radius6`), and text styles by role (`keyCharacter`).
- Style text with `.textStyle(_:)`, never `.font(...)` in a view.
- App text scales with Dynamic Type. Keyboard text has a fixed size on purpose, because the keys do too.
- Keyboard colors come from the user's `Theme`, not from asset colors. A new theme color needs a fallback when decoding, so saved themes still load.
