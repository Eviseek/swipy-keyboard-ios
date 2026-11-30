# Networking and persistence

**Both are optional.** An app may have no backend, no local database, or neither. A project that doesn't use one doesn't create that layer: no `Model/DB/`, no `Model/SwiftData/`, no service for it. These rules apply from the moment a project adds either.

Either way: everything that talks to the outside world (network, disk, keychain, defaults) sits behind a protocol in `Service/`. View models and stores never see `URLSession`, `ModelContext` or `UserDefaults`.

## Networking

```
view model / store → API service (protocol) → HTTP client → URLSession
                          ↓ maps DTO → app model, errors → AppError
```

- **API service:** one protocol per backend concern (`WorkoutService`) in `Service/`. Returns app models and throws `AppError`, never DTOs or `URLError`.
- **DTOs:** `Codable` structs in `Model/DB/` with the `DB` suffix, mapped in the service, so a schema change stays inside `DB/` and the mapper.
- **HTTP client:** a thin protocol over `URLSession` that builds the request, attaches auth and checks the status code.

```swift
protocol HTTPClient {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}
extension URLSession: HTTPClient {}
```

Tests give the service a fake client and never touch the network. A `URLProtocol` stub on a real `URLSession` tests more of the real stack, but its registration is global and leaks between tests. Use it only to test request-building code.

The client library is a project choice (plain `URLSession`, FTAPIKit, Apollo for GraphQL). It stays inside `Service/` and follows the layers above.

- `async`/`await` only. No completion handlers, no Combine.
- **Typed endpoints:** base URL, path, method and body in one type per request, not string URLs in services. Base URLs come from `.xcconfig` per environment.
- **One configured `JSONDecoder`** shared by all services. DTOs are `nonisolated`, `Sendable`, `Codable`. Decode big payloads in a `@concurrent` function, because decoding runs on the caller's actor (`concurrency.md`).
- **Errors** are mapped at the boundary: `URLError.notConnectedToInternet` → `.offline`, 401 → `.unauthorized`, 5xx → `.server`, `DecodingError` → `.unknown` (log the detail). See `screen-state.md`.
- Never swallow `CancellationError`.
- **Don't pre-check connectivity.** Make the request and handle the failure, since a check can be wrong and races with the request. `NWPathMonitor` is fine for a UI hint or to retry when the network returns.
- **Retry** only idempotent requests (GET), with a limit and backoff. Never retry a POST automatically.
- **Auth in one place:** the HTTP client attaches the token. Refresh is single-flight (one refresh for many concurrent 401s), typically an `actor`. If refresh fails, publish `.unauthorized` once, handled at app level.
- Tokens live in the Keychain, never `UserDefaults`, never logs. Don't log bodies or headers that can hold personal data.
- No ATS exceptions without a written reason in the code.
- **Testing:** view models and stores use a fake API service. The API service uses a fake `HTTPClient` returning fixture JSON from the test bundle, and tests the mapping, each status-code branch and a decoding failure.

## Persistence

Choose the lightest option that fits:

| Need | Use |
|---|---|
| A few settings or flags | `UserDefaults` behind a service. `@AppStorage` is fine in a view for a pure UI preference |
| Tokens, passwords | Keychain behind a service |
| Structured data: queries, relationships | SwiftData (iOS 17+). Core Data on a lower target or for what SwiftData can't do |
| Files, images, blobs | `FileManager`: Application Support for user data, Caches for anything re-downloadable |

- **Behind a service.** A persistence service hides `ModelContext` and `@Model` types. View models and stores never import SwiftData.
- **`@Model` classes don't leave the service.** They are reference types and not `Sendable`, so the service maps them to `Model/App/` value types, like DTOs.
- **One `ModelContainer`,** created at startup and handed to the persistence service by `Container`. Off-main work goes through a `@ModelActor`, and only value types cross out.
- **No `@Query` in views.** The store reads through the service (`shared-state.md`), so there is one owner and the view model stays testable. A single-screen prototype may use it, but must move to a store when a second screen needs the data.
- **Version the schema from the first release** (`VersionedSchema` + `SchemaMigrationPlan`). Adding it after users have data is much harder.
- **Keychain and `UserDefaults` are separate services** (`KeychainService`, `UserDefaultsService`), each with its own protocol and fake. The Keychain is encrypted and survives reinstall, `UserDefaults` is plain and does not. A view model that only needs a flag shouldn't be handed secret storage. Both are typed: one method or property per key, keys defined once.
- Re-creatable caches go in the Caches directory and are excluded from backup.
- **Logout:** `Container.resetUserData()` deletes persisted user data (database, files, keychain items) and resets the stores.

### Offline behaviour: decide per feature

| Strategy | When | How it fits |
|---|---|---|
| **Network only** (default) | Data must be current, or offline isn't required | The store loads from the API service. No persistence layer |
| **Cache then refresh** | Fast launch, or usable offline | The store shows persisted content, then refreshes from the API. A failed refresh keeps content (`screen-state.md`) |
| **Offline first** | Users create data offline | The database is the source of truth and a sync service pushes and pulls. A large design that needs its own spec first |

Start with network only and add persistence when a requirement demands it.

### Testing

- Persistence service: in-memory container (`ModelConfiguration(isStoredInMemoryOnly: true)`). Test mapping and each query.
- `UserDefaultsService`: a fresh `UserDefaults(suiteName:)` per test, removed afterwards.
- `KeychainService`: fake for view models and stores. Keep live tests to a few round-trips that delete their items.
- View models and stores: a fake persistence service.

## Do not

- Return DTOs, `@Model` objects or `URLError` out of `Service/`.
- Use `UserDefaults` for tokens or personal data.
- Call `URLSession.shared` or create a `ModelContext` outside a service.
- Retry non-idempotent requests automatically.
- Add persistence or a networking library to an app that doesn't need it.
