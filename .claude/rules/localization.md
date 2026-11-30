# Localization

Every string a user can see or hear goes through the String Catalog, from the first commit, even for a one-language app. Adding it later means finding every hardcoded string by hand.

(Examples in other files write `Text("Submit")` for brevity. Real code uses a catalog key.)

## Source of truth

- `Resources/Localizable.xcstrings` is the one catalog. Permission texts and the app name go in `Resources/InfoPlist.xcstrings`.
- The development language is English. Supported languages are set in project settings, not in code.
- If a sync tool fills the catalog, it owns the translated values: don't hand-edit them. The tool is a project choice, and the committed file is always the `.xcstrings`.
- Extension targets that show text need the catalog in their target membership.

## Keys

Use **symbolic keys** with Xcode's generated symbols, not the English sentence.

```swift
Text(.loginTitle)                       // LocalizedStringResource symbol
let message = String(localized: .loginErrorInvalidCredentials)
```

| | Symbolic (`loginTitle`) | English text as key |
|---|---|---|
| Typo | Compile error | Silently shows the key |
| Copy change | Key stays | Key changes, translations orphaned |
| Same word, two meanings ("Open") | Two keys | One key, one wrong translation |
| Readability | Needs a lookup | Self-describing |

This is the same idea as color tokens in `design-tokens.md`: typos are compile errors. Symbol generation is an Xcode build setting (check `STRING_CATALOG_GENERATE_SYMBOLS` in your Xcode version). Without it, keep the key names and use `String(localized: "loginTitle")`.

- Keys are `lowerCamelCase`, named by **role** and prefixed by scene or feature: `loginTitle`, `workoutDetailEmptyTitle`. Shared strings use `common`: `commonCancel`. Never name a key after its English text.
- Every entry has a **comment** for translators: where it appears and what placeholders mean.

## Building sentences

- Never concatenate translated fragments (`"Hello " + name`). Word order differs by language. Use one entry with a placeholder: `"Hello, %@!"`. With several placeholders, use positional ones (`%1$@`, `%2$@`) so translations can reorder.
- Plurals go in the catalog ("Vary by plural"), never `count == 1 ? … : …`. Many languages have more than two forms.
- Numbers, dates, currencies and units use `FormatStyle` (`Text(date, format: .dateTime)`, `count.formatted()`), not `String(format:)` or a fixed-pattern `DateFormatter`.

## View models and errors

View models don't `import SwiftUI`, but can still produce text:

- Expose a `LocalizedStringResource` and let the view render it (`Text(resource)`). It resolves at display time, follows the current locale, and is `Sendable`.
- Use `String(localized:)` only where a `String` is needed (for example `LocalizedError`, see `screen-state.md`).
- Never store a resolved `String` and show it later: it stays in the language it was created in.

## Not localized

Log messages, analytics event names, `accessibilityIdentifier`s, API values, raw values and internal identifiers. Everything a user sees or hears is localized, including `accessibilityLabel`, `accessibilityHint`, alerts and buttons.

## Layout

- `leading` / `trailing`, never `left` / `right`. No text in images. Check directional icons in right-to-left.
- No fixed width or height on localized text: translations are often 30 to 40 percent longer (`ui-patterns.md`).

## Testing and checking

- Tests compare `LocalizedStringResource` values, or resolve with an explicit locale (`String(localized:locale:)` with `Locale(identifier: "en")`), so they pass on any device language.
- Previews of text-heavy screens use `.environment(\.locale, …)` and `.environment(\.layoutDirection, .rightToLeft)`.
- Run the double-length and right-to-left pseudolanguages (scheme options) to find truncation and mirroring bugs early.
- Before release, review the catalog for stale or untranslated entries in every shipped language.

## Do not

- Hardcode a user-visible string in a view, view model or service.
- Concatenate translated fragments, or branch on a count to pick a plural.
- Format numbers or dates by hand.
- Use the English text as the key.
- Store a resolved `String` and display it later.
