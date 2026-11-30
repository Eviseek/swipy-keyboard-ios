# Concurrency — Swift 6 default MainActor isolation

These rules assume **default `MainActor` isolation**: every type, function and extension without an annotation is `MainActor`, including SwiftUI `View`s and file-scope helpers.

Build settings that turn it on (confirm, don't assume): `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES` (includes `NonisolatedNonsendingByDefault`), language mode `.v6`.

## `nonisolated` and `Sendable`

`nonisolated` controls actor isolation; `Sendable` controls transfer across isolation. Cross-boundary value types need **both**. Mark a type `nonisolated` when nonisolated code uses it, for example when its `Equatable` / `Hashable` conformance is called off the main actor, or it is returned across boundaries (network, background work, tests).

Keep `Sendable` **explicit** on every model, DTO, error, and type stored or returned from networking, even though Swift 6 infers it:

```swift
nonisolated struct UserProfile: Codable, Sendable, Equatable, Identifiable { ... }
```

It documents intent, and a later non-Sendable property fails on the declaration instead of at a distant send site. SwiftFormat's `redundantSendable` would strip it, so it is disabled in `.swiftformat`.

**Extension gotcha:** a nested type inside an extension doesn't inherit the outer type's isolation. In default-MainActor mode it becomes `MainActor` and breaks equality on a `nonisolated` outer type. Declare it inside the struct body, or at file scope with explicit `nonisolated`.

## Escaping to background — `@concurrent`

`nonisolated async` is not enough: under `NonisolatedNonsendingByDefault` it runs on the **caller's** actor. Mark the function `@concurrent` to go off-main. Swift hops automatically on `await`:

```swift
func onAppear() async {
    let result = await parsePayload(raw)  // hops off MainActor (@concurrent)
    self.items = result                    // back on MainActor automatically
}

@concurrent func parsePayload(_ data: Data) async -> [Item] { ... }
```

Network/IO services off-load through their own suspension (`URLSession`), so awaiting them is fine. Reserve `@concurrent` for CPU-heavy or blocking work.

## Tasks

A plain `Task { }` in MainActor code is already MainActor: don't write `Task { @MainActor in }`.

**Default:** keep the `Task` on MainActor and `await` a `@concurrent` function, so only the heavy call leaves the main actor and the UI write needs no hop. Use `Task { @concurrent in }` only when the whole body must leave the main actor, and hop back for the UI write with `MainActor.run` (a cross-actor property write can't be a plain `await`):

```swift
Task { @concurrent in
    let data = try await heavyWork()
    await MainActor.run { self.items = data }
}
```

## Sendable closures

Closures in MainActor UI code (views, view models) don't need `@Sendable`. They stay MainActor, so `let action: () async -> Void` is correct and a MainActor method (`action: viewModel.onLoginTapped`) passes as-is. Add `@Sendable` only when a closure is stored in a `nonisolated` / `Sendable` type or crosses an isolation boundary:

```swift
nonisolated struct RetryPolicy: Sendable {
    let operation: @Sendable () async -> Void
}
```

## Tests and escape hatches

- See `testing.md`. The test target needs the same isolation build settings. `@Test` functions are MainActor; mark one `nonisolated` when it exercises Sendable boundaries or cross-context `Equatable`.
- Avoid `@unchecked Sendable`, `nonisolated(unsafe)` and `@preconcurrency`; prefer `nonisolated struct` and value types. If unavoidable, add a one-line comment saying why it is safe.

## Do not

- Add `@MainActor` to models, view models or views: it's the default.
- Write `Task { @MainActor in }` from MainActor code.
- Assume `nonisolated async` runs off-main.
- Mark UI helper views `nonisolated`.
