---
paths:
  - "**/*.swift"
  - "**/*.xcstrings"
---

# Localization

- Every string a user sees or hears, including accessibility labels, is in `Localizable.xcstrings`. It sits in the repo root because the app and the extension share it.
- Use symbolic keys named by screen and role (`settingsCommaKey`, `commonSave`) through Xcode's generated symbols: `Text(.settingsCommaKey)`. A typo is then a compile error.
- Every entry has a comment for translators.
- Never join translated pieces. Use placeholders, and the catalog's plural variants.
- View models expose `LocalizedStringResource`, not a resolved `String`.
- Not localized, shown with `Text(verbatim:)`: key letters, language names, the user's words and debug screens.
