# Navigation

**Navigation is state.** What is on screen is described by plain data (a path of routes, an optional sheet item, a selected tab), and the UI is a function of it. The state lives in an `@Observable` type or `@State`, and no coordinators or `UINavigationController` are needed.

## Containers

- Push navigation uses `NavigationStack`; multi-column iPad/Mac layouts use `NavigationSplitView`. Never `NavigationView`.
- Each tab has its own `NavigationStack`, so switching tabs keeps every stack. Pushed views never create one.
- Tab selection is a binding to an enum, not an `Int`: `TabView(selection:)` with `Tab(value:)` (iOS 18+), or `.tabItem { }` with `.tag(enumCase)` on a lower target.

## Push navigation: routes as data

Every destination is a case of a `Hashable` route enum, mapped to a view once, at the stack.

```swift
enum WorkoutsRoute: Hashable, Codable {
    case workout(id: String)
    case exercise(id: String)
}

struct WorkoutsFlowView: View {
    let container: Container
    @State private var path: [WorkoutsRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            WorkoutListView(viewModel: WorkoutListViewModel(workoutService: container.workoutService))
                .navigationDestination(for: WorkoutsRoute.self) { route in
                    switch route {
                    case .workout(let id):
                        WorkoutDetailView(viewModel: WorkoutDetailViewModel(id: id, workoutService: container.workoutService))
                    case .exercise(let id):
                        ExerciseDetailView(viewModel: ExerciseDetailViewModel(id: id, exerciseService: container.exerciseService))
                    }
                }
        }
    }
}
```

- **Value-based links:** `NavigationLink(value:)` with `.navigationDestination(for:)`. Not `NavigationLink(destination:)` or `isActive` / `tag` / `selection`.
- **One place maps route to view:** `.navigationDestination` once per route type, on the stack's root content, never inside a lazy container (`List`, `LazyVStack`, `LazyVGrid`), which builds children only when visible and can miss the destination.
- **Routes carry identifiers, not models:** `.workout(id:)`, not `.workout(Workout)`. Ids are small, restorable (`Codable`) and never stale: the destination's view model loads the current data, or reads it from a store when screens share it (`shared-state.md`).
- **Routes are data, not views.** Only the `navigationDestination` closure builds a `View`.
- **Path type:** a typed array (`[Route]`) for one route type; `NavigationPath` only when one stack mixes unrelated types.

## Who owns the path

The view that owns the `NavigationStack` owns the path (`@State`, or a property of an `@Observable` type when logic must change it). Deeper scenes don't edit it. A screen triggers navigation in this order:

1. **`NavigationLink(value:)` in the view.** No view model involved; covers most cases.
2. **Logic decides (after an async save, after login):** the view model exposes the outcome and the owner reacts. Pass an event closure (`onFinished: (Route) -> Void`) and let the stack owner append to `path`. It's the "data in, events out" rule from `ui-patterns.md`, so the scene stays reusable and previewable.
3. **Shared router in the environment,** only when passing closures through many levels is the bigger problem. It hides a dependency and lets any view push anything, so treat it as a deliberate exception.

A view model never builds a `View` and never holds another scene's view model.

## Sheets, full-screen covers and alerts

- Drive presentation from an optional item: `.sheet(item: $viewModel.sheet)`, where `sheet` is an `Identifiable` enum (`case newWorkout, filters`). No `Bool` per sheet: several can be true at once, an optional item can't.
- The state lives in the view model of the presenting screen. Dismiss by setting it to `nil`, or from inside with `@Environment(\.dismiss)`.
- A sheet that needs its own push navigation contains its own `NavigationStack`.
- Alerts and confirmation dialogs work the same way: state in the view model, content in the view.

## Deep links and state restoration

Both are "set the path". Convert the URL to routes in `onOpenURL` and assign `path = [...]`. To restore after relaunch, keep routes `Codable` and store the path (`NavigationPath.CodableRepresentation` for mixed paths, or the array itself).

## Do not

- Use `NavigationView`, `isActive` or `tag` links.
- Put `.navigationDestination` in a lazy container.
- Nest a `NavigationStack` in a pushed view.
- Pass whole models through routes.
- Let one view model call into another scene's view model to navigate.
