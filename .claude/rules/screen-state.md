# Screen state and errors

A screen that loads data is in exactly one state, modelled as one enum, not several booleans.

## State enum

```swift
nonisolated enum ViewState<Content: Sendable & Equatable>: Sendable, Equatable {
    case loading
    case content(Content)
    case empty
    case failed(AppError)
}
```

- The view model exposes `private(set) var state: ViewState<[Workout]> = .loading`. No `.idle`: it would show one empty frame before `.task` runs.
- No `isLoading`, `hasError` or `errorMessage` beside it. Two booleans give four combinations and only three mean something.
- `.empty` is not `.failed`: different copy, different action.
- `ViewState` lives in `Model/Enums/`. `Content` is `Equatable` so tests can compare states.
- For data shared by several screens, the `ViewState` lives in the store and view models derive theirs as a computed property (see `shared-state.md`).

## Three kinds of state

| Kind | Example | Where it lives |
|---|---|---|
| Screen: is the data there? | list loading, loaded, failed | `state: ViewState<…>` |
| Action: is something I triggered running? | submit, delete | the shared async button (`ui-patterns.md`) |
| Form: is the input valid? | email format | one optional error per field on the view model |

A failed action shows an alert and leaves the screen as it was. It never replaces loaded content with a full-screen error.

## Loading

```swift
func load() async {
    do {
        let workouts = try await workoutService.workouts()
        state = workouts.isEmpty ? .empty : .content(workouts)
    } catch {
        if Task.isCancelled { return }
        if case .content = state {
            alert = .error(AppError(error))   // a refresh failed: keep the content
        } else {
            state = .failed(AppError(error))
        }
    }
}
```

`alert` is an optional `Identifiable` item on the view model (see `navigation.md`).

- Call it from `.task { await viewModel.load() }`, which is cancelled when the view disappears. Use `.task(id:)` to reload on input change.
- Cancellation is not an error. `Task.isCancelled` covers `CancellationError` and `URLError.cancelled`.
- `.refreshable` reuses `load()` and never switches to `.loading`, or the list vanishes under the pull indicator.
- Retry is the same method.
- For `.loading`, use `.redacted(reason: .placeholder)` when the content shape is known, otherwise a `ProgressView`.

## Errors

1. **Service:** catches low-level errors (`URLError`, `DecodingError`, SwiftData) and throws a domain error. Nothing outside `Service/` sees a `URLError`.
2. **Domain errors** are plain enums in `Model/Errors/`:
   - `AppError`: `nonisolated enum AppError: Error, Sendable, Equatable` with app-wide cases (`offline`, `unauthorized`, `server`, `unknown`). `AppError(error)` maps any thrown error, with `unknown` as the fallback.
   - Feature errors (`AuthError.invalidCredentials`) only when a screen must react differently.
3. **View model:** puts the error into `state` or an alert. The view shows the text.

User-facing text comes from `LocalizedError` (`errorDescription`, `recoverySuggestion`), implemented in an extension next to the enum (`AppError+LocalizedError.swift`) with `String(localized:)` (see `localization.md`). Never show a system error's `localizedDescription` (`The operation couldn't be completed. (NSURLErrorDomain error -1009.)`). Map it to an `AppError` first.

| Situation | Presentation |
|---|---|
| Initial load failed | Full-screen `.failed` with Retry |
| Refresh failed, content showing | Alert, content stays |
| Action failed (save, delete) | Alert, optional item on the view model (`navigation.md`) |
| Invalid form field | Inline text under the field |
| Session expired (`unauthorized`) | Handled once at app level |

Offer Retry only where trying again can help (`offline`, `server`).

## One shared view

Build one `ContentStateView` in `Library/Views/` for every loading screen. It follows "data in, events out" (`ui-patterns.md`): a `ViewState`, a `retry` closure (`() async -> Void`, shown with the shared async button) and a content builder. A screen with its own empty copy passes it in as a parameter.

```swift
ContentStateView(state: viewModel.state, retry: viewModel.load) { workouts in
    WorkoutList(workouts: workouts)
}
```

When a screen moves from `.loading` to `.failed` or `.content`, VoiceOver says nothing by default. Post an `AccessibilityNotification.Announcement` for the error and move focus to the failed view's title.

## Testing

- `await sut.load()`, then `#expect(sut.state == .content(workouts))`. Cover content, empty, and failed (fake service throws).
- To assert `.loading`, use a fake that suspends until the test resumes it.
- Test `AppError(error)` as a pure mapper with `@Test(arguments:)`, and that a cancelled load leaves `state` unchanged.

## Do not

- Add `isLoading` / `hasError` booleans beside `state`.
- Show cancellation as an error.
- Replace loaded content with a full-screen error after a failed refresh or action.
- Show a system error's `localizedDescription`.
- Let a `URLError` or `DecodingError` leave `Service/`.
