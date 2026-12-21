---
paths:
  - "KeyboardCore/**/*.swift"
  - "**/*Tests/**/*.swift"
---

# Testing

There is no test target yet, and tests are written only when the user asks.

- Use Swift Testing (`@Test`, `#expect`, `#require`). Pure functions in `KeyboardCore` come first; one test with `arguments:` covers a table of typed and expected text.
- Use the existing `Fake…` types instead of a mocking library. They live in the app code inside `#if DEBUG`, so previews share them.
- Never wait with a real `Task.sleep`. Inject the clock.
