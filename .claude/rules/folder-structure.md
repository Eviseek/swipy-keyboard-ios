# Folder structure

The default architecture is **MVVM**: a SwiftUI `View` renders state, a view model owns that state and the screen's logic, and services do the work that touches the outside world. The folders below follow that split. Organize by role first (scenes, services, models, shared UI) and, inside `Scenes/`, by feature. A new file has exactly one obvious home; if you have to think about where it goes, the structure is missing a rule.

## Deployment target

The target differs per project. These rules assume iOS 17+ (`@Observable`) and mark APIs that need newer.

## Layout

```
<Repo>/
├── <App>/                        app target
│   ├── App/
│   │   ├── <App>App.swift        @main entry point
│   │   ├── AppDelegate.swift
│   │   └── Container.swift       dependency injection: builds and owns the services and stores, `Container.preview` for previews, `resetUserData()` on logout
│   ├── Scenes/                   one folder per screen (View + ViewModel), or per flow of screens
│   │   ├── Login/                single-screen scene: LoginView, LoginViewModel
│   │   └── Workouts/             flow: hosts a NavigationStack
│   │       ├── WorkoutsFlowView.swift
│   │       ├── WorkoutsRoute.swift
│   │       ├── WorkoutList/      one folder per screen in the flow
│   │       └── WorkoutDetail/
│   ├── Library/                  shared, feature-agnostic code
│   │   ├── Constants/            design tokens (spacing, radius, fonts)
│   │   ├── Extensions/           one file per extended type: Date+Extensions.swift
│   │   ├── ViewModifiers/
│   │   └── Views/                shared reusable views
│   ├── Model/
│   │   ├── App/                  domain models used by the UI
│   │   ├── DB/                   backend / persistence DTOs (`…DB` suffix), only if the app has a backend
│   │   ├── SwiftData/            SwiftData @Model types, only if the app uses SwiftData
│   │   ├── Enums/
│   │   └── Errors/
│   ├── Service/                  protocol + implementation per external concern
│   │   └── Fakes/                fakes for previews and tests, `#if DEBUG` (see testing.md)
│   └── Resources/                Assets.xcassets, Localizable.xcstrings, InfoPlist.xcstrings, Fonts, config plists
├── <App>Tests/                   unit tests, mirrors the app folders (see testing.md)
├── <App>UITests/                 UI tests
├── <Extension>/                  one sibling folder per extra target (widget, Live Activity)
├── <App>.xcodeproj
├── docs/
├── scripts/
├── fastlane/
├── .github/workflows/            CI
└── .swiftlint.yml, .swiftformat, Brewfile, Gemfile, README.md
```

## MVVM roles

| Layer | Lives in | Does | Must not |
|---|---|---|---|
| View | `Scenes/<Name>/`, `Library/Views/` | Renders state, forwards user actions to the view model | Fetch data, transform domain data, call services |
| View model | `Scenes/<Name>/` | Holds screen state, handles actions, calls services, maps results to display state | `import SwiftUI` or build views. The view maps state to `Color`, `Image` and `Font` |
| Model | `Model/` | Plain data and errors | Contain logic that talks to the outside world |
| Service | `Service/` | Talks to the network, database, system APIs, or holds pure logic shared by several scenes | Know about views or view models |

Dependencies point one way: View → view model → service → model. Nothing points back up.

## Scenes

One folder per screen, named after the screen, holding everything only that screen uses:

```
Scenes/Login/
├── LoginView.swift               the screen's View
└── LoginViewModel.swift          the @Observable view model
```

- Files are `<Scene>View` and `<Scene>ViewModel`. Add small supporting files (`ChallengeEndedBanner.swift`) next to them.
- The view model receives its services through `init`, so tests and previews can pass fakes. It never creates services itself.
- **The view owns its view model with `@State`**, set in `init`. Otherwise it is recreated whenever the parent re-renders and its state is lost:

  ```swift
  @State private var viewModel: WorkoutDetailViewModel

  init(viewModel: WorkoutDetailViewModel) {
      _viewModel = State(initialValue: viewModel)
  }
  ```

  The argument is rebuilt on every parent re-render and only the first instance is kept, so a view model's `init` must be cheap: no network calls, no started tasks. Load in `.task { }`.
- **`Container` is passed through `init`, never through the environment or a global.** Only flow views (the `NavigationStack` host, or the root) receive it and build each scene's view model from it: `WorkoutListViewModel(workoutService: container.workoutService)`. A view model receives only the services it uses, never the `Container`, or its real dependencies are hidden and a test can't tell what to fake.
- `Container.init` takes services as protocol types (`Container(workoutService: FakeWorkoutService())`). Provide `Container.preview` with fakes for `#Preview`.
- A view used by one scene only stays in that scene's folder. Move it to `Library/Views/` when a second scene needs it, not before. Moving early creates shared code with no real second user, and its API gets guessed instead of shaped by real use.
- A scene's `View` is the screen. It is not one of the reusable views in `Library/Views/` (see `ui-patterns.md`).
- A scene never reaches into another scene's view model. Logic two screens both need goes into a service. Data two screens both show or change goes into a store, which is a service that owns observable state (see `shared-state.md`).
- Navigation between scenes is state owned by the view that hosts the `NavigationStack`, not by the scenes. Screens that share one stack form a **flow** folder: the host view (`<Flow>FlowView.swift`), its route enum (`<Flow>Route.swift`) and one subfolder per screen. Scene folders nest only inside a flow folder, one level deep. See `navigation.md`.

## Library

Code that knows nothing about a specific feature.

- `Constants/` holds the design tokens from `design-tokens.md` and the app's font definitions.
- `Extensions/` has one file per extended type, named `<Type>+Extensions.swift`. Don't collect unrelated helpers in a `Utils.swift`.
- `Views/` holds reusable views (data in, events out). Once views for one feature pile up, group them in a subfolder named after the feature (`Views/Challenges/`). Keep single-purpose views at the top level.
- `Library` must not depend on `Scenes`, `Service` or `Container`. If a "shared" view needs a service, it is not shared, it belongs to a scene.

## Model

Keep the three representations of the same thing in separate folders, so a backend schema change stays inside `DB/`:

- `App/`: what the UI works with. Plain value types, `nonisolated`, `Sendable`, `Equatable`.
- `DB/`: what the backend or persistence layer stores, suffixed `DB`. Mapped to and from the `App/` model at the service boundary.
- `SwiftData/`: `@Model` classes, which are reference types and stay inside the persistence service (see `networking-persistence.md`).

`DB/` and `SwiftData/` exist only when the project has a backend or a SwiftData store. Don't create empty folders for layers the app doesn't use.

## Service

- One service per external concern (auth, persistence, network monitor, user defaults), declared as a protocol with a separate implementation so view models and tests can substitute it.
- A service can hold pure logic that two or more scenes share (validation, formatting, pricing rules). It needs no fake in tests.
- Services are created only in `Container` and handed to view models through `init`.
- Services are `MainActor` by default (`concurrency.md`). They leave it by awaiting (`URLSession`) or calling a `@concurrent` function, not by being `nonisolated`. A dedicated `actor` (token refresh, `@ModelActor`) is the exception, and only value types cross out of it.
- Services contain no SwiftUI. If a service file needs `import SwiftUI`, the code belongs somewhere else.

## Where does it go?

| I'm adding… | It goes in |
|---|---|
| A new screen | `Scenes/<Name>/` with `<Name>View` and `<Name>ViewModel` |
| A group of screens sharing one `NavigationStack` | `Scenes/<Flow>/` with `<Flow>FlowView`, `<Flow>Route`, and a subfolder per screen |
| A view only one screen uses | that screen's folder |
| A screen's loading / empty / error state | `state: ViewState<…>` on the view model, rendered by `ContentStateView` (see `screen-state.md`) |
| Data that two or more screens show or change | a store in `Service/` (protocol + live implementation), created in `Container` (see `shared-state.md`) |
| An error type | `Model/Errors/`, with `LocalizedError` text in an extension next to it (see `screen-state.md`) |
| A string or plural | `Resources/Localizable.xcstrings`, as a symbolic key (see `localization.md`) |
| A view two or more screens use | `Library/Views/` |
| A spacing, radius or font token | `Library/Constants/` |
| An extension on `Date`, `String`, … | `Library/Extensions/<Type>+Extensions.swift` |
| A struct decoded from the backend | `Model/DB/<Name>DB.swift`, plus a mapped `Model/App/<Name>.swift` |
| A new navigation destination | a case in the owning stack's route enum, mapped in that stack's `navigationDestination` (see `navigation.md`) |
| A new backend, SDK or system API wrapper (see `networking-persistence.md`) | `Service/` (protocol + implementation), registered in `Container` |
| An image or color | `Resources/Assets.xcassets` (see `design-tokens.md`) |
| A widget or Live Activity | its own sibling target folder, not inside the app folder |

## Rules

- Folders mirror Xcode groups. Don't create a group without a folder or the other way around.
- Never add a `Misc`, `Helpers` or `Common` folder. Name the role or the feature.
- One primary type per file, and the file is named after it.
- Don't nest deeper than the layout above (flow → screen is the deepest allowed) unless a folder holds more than about seven files.
