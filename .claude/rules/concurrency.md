---
paths:
  - "**/*.swift"
---

# Concurrency

Every target and `KeyboardCore` use Swift 6 with default `MainActor` isolation and approachable concurrency.

- Don't write `@MainActor` or `Task { @MainActor in }`: it's already the default.
- Mark value types that cross isolation (models, errors, layout and text types) `nonisolated` and explicitly `Sendable`. With the explicit `Sendable`, a bad property fails at the declaration, not at a distant call site.
- A type nested in an extension doesn't inherit `nonisolated` from the outer type. Repeat it there, or declare the type in the main body.
- `nonisolated async` still runs on the caller's actor. Use `@concurrent` for CPU-heavy work that must leave the main actor.
- Delays run on an injected `Clock`, as in `KeyboardViewModel`, so they can be tested without waiting.
- Avoid `@unchecked Sendable`, `nonisolated(unsafe)` and `@preconcurrency`. If one is unavoidable, say why it's safe in a comment.
