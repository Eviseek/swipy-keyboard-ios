---
paths:
  - "swipy-keyboard-ios/**/*.swift"
  - "swipey-keyboard/**/*.swift"
---

# SwiftUI

## Structure
- `body` and every other property or function that returns a view is at most 30 lines. Split longer ones into private members below `body`. Make a separate `View` when the part has its own state or is reused.
- Views only lay out state. Filtering, sorting, and date or color math go in the view model, the model or an extension.
- Reusable views get data through `init` and report actions through closures. They don't use services.
- Move a view to `Library/Views/` only when a second screen uses it.

## Layout
- Every stack sets `spacing:`, even when it's 0. The system default varies by context.
- Prefer `.frame(maxWidth: .infinity, alignment:)` to `Spacer`. If you need a `Spacer`, set `minLength:`.
- Measure with `onGeometryChange`, not a `GeometryReader` in the background.

## Animation
- Use `.animation(_:value:)` low in the tree, not `withAnimation`.
- With Reduce Motion on, drop movement but keep color and opacity changes, so the feedback stays visible.

## Buttons and accessibility
- Async work goes through `AsyncButton`, not a `Task` in a `Button` action.
- Name closure arguments (`action:`, `retry:`). Trailing closures are for view content.
- Icon-only controls and keyboard keys need an `accessibilityLabel`.
