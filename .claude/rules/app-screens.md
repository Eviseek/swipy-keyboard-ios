---
paths:
  - "swipy-keyboard-ios/**/*.swift"
---

# App screens

- A screen is a folder in `Scenes/` with `<Name>View` and `<Name>ViewModel`.
- The view owns its view model with `@State`, set in `init`. SwiftUI may run that `init` many times, so keep it cheap and load in `.task`.
- View models are `@Observable`, don't import SwiftUI, and get only the storage protocols they use. `RootView` builds them from `Container`; never pass the `Container` to a view model.
- A screen that loads data exposes one `ViewState`, shown by `ContentStateView`. Don't add `isLoading` or `hasError` next to it.
- A failed action sets the view model's `error`, shown with `.errorAlert`. The content stays on screen.
- Map errors to `AppError` and never show a system error's text.
- Reload data the keyboard can change when the app becomes active, as `WordListView` does.
- Every screen has a `#Preview` per state, built with `Container.preview` or the `Fake…Storage` types.
