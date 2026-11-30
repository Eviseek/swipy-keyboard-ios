# SwiftLint

`.swiftlint.yml` is the source of truth. The build phase runs SwiftFormat first, which rewrites files in place, then SwiftLint, which only reports. CI repeats both. Rewriting source from a build phase needs `ENABLE_USER_SCRIPT_SANDBOXING = NO`, otherwise Xcode blocks the write. Read the config when a rule surprises you rather than relying on memory.

- `force_cast`, `force_try`, `force_unwrapping` are configured as warnings but treated as errors in review, tests included. In tests, unwrap with `try #require(x)` and mark the test `throws` instead of using `!` or `try!` (see `testing.md`).
- Disable a rule only at the line: `// swiftlint:disable:this <rule>` or `:next`. No file-level disable blocks outside generated files. When a rule fights you, restructure the code first.
- `custom_rules` encode past PR pitfalls; each message names the rule file and section that explains the why. Don't silence them, fix the pattern.
- `unused_import` runs only in the separate analyzer pass (`swiftlint analyze`); `unused_declaration` is intentionally off (false positives from `#if DEBUG` mocks and protocol-typed DI).