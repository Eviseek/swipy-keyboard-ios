# Shared state

When two or more screens show or change the same data (a favorite toggled on the detail screen must update the list), that data has **one owner**: a store. Screens read from it and ask it to change. They never keep their own copy.

## Why a store

| Approach | Problem |
|---|---|
| Reload on `onAppear` | Extra requests, flicker, stale while both screens are visible (split view, sheets) |
| Callbacks between screens | Screens must know each other, which breaks the scene rule in `folder-structure.md` |
| `AsyncStream` from services | Every consumer needs its own stream and plumbing to turn events into state |
| **`@Observable` store** | One more type, and it must be reset on logout. Views update automatically, and it is easy to fake |

Observation already tracks reads, so a view model that reads store properties re-renders when they change, with no publishers and no Combine.

Create a store when **two or more places** show or mutate the same data, or the data must survive navigation. Data used by one screen stays in its view model. Extract a store when the second user appears, not before.

## Shape

A store is a service: protocol and live implementation in `Service/`, created once in `Container`, injected through `init`. No `shared` singletons.

```swift
protocol WorkoutStore: AnyObject, Observable {
    var state: ViewState<[Workout]> { get }
    func load() async throws
    func toggleFavorite(id: Workout.ID) async throws
}

@Observable final class LiveWorkoutStore: WorkoutStore {
    private(set) var state: ViewState<[Workout]> = .loading
    private let service: WorkoutService

    init(service: WorkoutService) { self.service = service }

    func load() async throws {
        do {
            let workouts = try await service.workouts()
            state = workouts.isEmpty ? .empty : .content(workouts)
        } catch {
            if Task.isCancelled { return }
            let appError = AppError(error)
            guard case .content = state else { state = .failed(appError); return }
            throw appError   // a refresh failed: content stays, the caller shows an alert
        }
    }
}
```

- The chain is view model → store → service (network or database). The store holds state and rules, the lower service only talks to the outside world.
- The store is the only writer: `private(set)` properties, changes through methods.
- `load()` sets `.failed` when there is no content to keep, and throws only when a refresh fails over existing content (same rule as `screen-state.md`). User-triggered actions throw too.
- No `@MainActor`: it is the default (`concurrency.md`).

## Reading it in a view model

Read through **computed properties**. Copying store data into a stored property makes it stale as soon as another screen changes the store.

```swift
@Observable final class WorkoutDetailViewModel {
    private let id: Workout.ID
    private let store: WorkoutStore

    var workout: Workout? {
        guard case .content(let workouts) = store.state else { return nil }
        return workouts.first { $0.id == id }
    }
}
```

This is why routes carry ids (`navigation.md`): the detail screen looks the entity up and is always current. If it disappears, `workout` becomes `nil` and the view shows a not-found state or pops through its event closure. A list screen derives its `ViewState` (filter, sort, search) the same way. Screen-only state like a search query stays stored on the view model.

## Optimistic updates

For predictable results (favorite, mark done, reorder), update the store first, call the service, and roll back if it throws:

```swift
func toggleFavorite(id: Workout.ID) async throws {
    guard let original = workout(id: id) else { return }
    let updated = original.togglingFavorite()
    replace(updated)
    do {
        try await service.setFavorite(id: id, isFavorite: updated.isFavorite)
    } catch {
        replace(original)
        throw AppError(error)
    }
}

private func workout(id: Workout.ID) -> Workout? {
    guard case .content(let workouts) = state else { return nil }
    return workouts.first { $0.id == id }
}

private func replace(_ workout: Workout) {
    guard case .content(let workouts) = state else { return }
    state = .content(workouts.map { $0.id == workout.id ? workout : $0 })
}
```

Rollback restores only that entity. Restoring a saved copy of the whole list would wipe changes made to other items meanwhile. The UI reacts instantly (the feedback `ui-patterns.md` asks for), at the cost of rollback code. When the server decides the result (payments, creating items), wait for the response before updating. The shared async button prevents re-entry. If an action can also start elsewhere, ignore a second call for the same id while the first runs.

## Logout and persistence

- A store holding user data has a `reset()`. `Container.resetUserData()` calls them all when the session ends.
- If the data lives in a database, the store reads and writes it, not the view (`networking-persistence.md`).

## Testing

- **Store:** build it with a fake service. Test `load()` for `.content`, `.empty`, `.failed`, and that `toggleFavorite` updates immediately and **rolls back and rethrows** when the fake throws.
- **View model:** give it a `FakeWorkoutStore` (an `@Observable` class in `Service/Fakes/` with a settable `state` that records calls).
- For "both screens update", create one store and two view models, act on the first, assert the second.

## Do not

- Copy store data into a stored property on a view model.
- Write to a store's properties from a view model. Call its methods.
- Create a store for data only one screen uses, or a `shared` singleton store.
- Forget `reset()` on a store that holds user data.
