# Testing

View models take services through `init`, services are protocols, and async view model methods can be awaited directly. These rules keep logic testable without UI.

## What to test

- **Test:** view models (state after each action, error handling, service calls), services with logic, mappers (`…DB` → app model), route and deep-link parsing.
- **Don't test:** layout and styling (use `#Preview`), trivial getters, framework behaviour.
- One test per behaviour, no duplicates. No coverage percentage target: it rewards trivial tests.

## Framework and layout

- Swift Testing (`@Test`, `#expect`, `#require`) for unit tests. XCTest only for UI (`XCUIApplication`) and performance tests. Don't mix both in one file.
- `<App>Tests/` mirrors the app folders, with one `<Type>Tests.swift` per type holding one `@Suite`. `<App>UITests/` covers a few critical flows only, since UI tests are slow and break on unrelated changes.
- Fakes live in the app target under `Service/Fakes/`, in `#if DEBUG`, so previews and tests share them (`@testable import`).
- The test target uses the same build settings as the app (see `concurrency.md`), so `@Test` functions are MainActor like the code they test.

## Fakes, not mocks

Swift has no runtime mocking, and mocking libraries add a dependency. Write a small fake per service protocol that returns a configurable result, records calls, and has no logic of its own. Pure-logic services need no fake.

```swift
#if DEBUG
final class FakeAuthService: AuthService {
    var result: Result<Void, AuthError> = .success(())
    private(set) var loginCallCount = 0

    func login(email: String, password: String) async throws {
        loginCallCount += 1
        try result.get()
    }
}
#endif
```

## Writing a test

```swift
@Suite struct LoginViewModelTests {
    @Test func failedLoginShowsError() async {
        let auth = FakeAuthService()
        auth.result = .failure(.invalidCredentials)
        let sut = LoginViewModel(authService: auth)

        await sut.onLoginTapped()

        #expect(sut.error == .invalidCredentials)
        #expect(auth.loginCallCount == 1)
    }
}
```

- Arrange, act, assert, separated by blank lines. The object under test is `sut`.
- Name the test after the behaviour (`failedLoginShowsError`), not the method.
- Same logic with different inputs is one `@Test(arguments:)`. Repeated setup goes into a `makeSUT()` helper.
- Unwrap with `try #require(x)`, not `!`: a failed `#require` reports a readable failure, a `!` crashes the run.

## Async and deterministic code

- Await the view model's async method directly. Don't start unstructured `Task { }` inside an action, because the test can't await it.
- Never wait with `Task.sleep`. Await the call, or use `confirmation` for event closures such as `onFinished`.
- Inject the outside world: a `Clock` for delays, `() -> Date` for "now", `() -> UUID` for generated ids. No `Date()` or `Task.sleep(for:)` in view models or services.
- No real network, keychain or shared `UserDefaults` in unit tests: use a fake, an in-memory `ModelContainer`, or a `UserDefaults(suiteName:)` cleared per test.

## Previews and UI tests

- Every scene has a `#Preview` per state (loading, content, error, empty), built with `Container.preview`. They are the fast check for layout and Dynamic Type. Snapshot libraries are optional and need team agreement.
- `.accessibilityIdentifier` only on elements a UI test needs, never as a substitute for `accessibilityLabel`.

## Do not

- Inspect a view hierarchy to test a view.
- Use `sleep`, real timers or real network calls in unit tests.
- Add test-only paths (`if isTesting`) to production types. Inject a fake.
- Share mutable state between tests. Create fresh fakes per test.
