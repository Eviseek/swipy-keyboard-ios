# Text styling

Typography lives as `AppTextStyle` constants in the design system. No raw font sizes, weights or line heights anywhere else.

## Rules

- Name the type `AppTextStyle`, not `TextStyle`, which clashes with SwiftUI's `Font.TextStyle`.
- Every `AppTextStyle` scales with Dynamic Type. Build custom fonts with `Font.custom(_:size:relativeTo:)`; plain `size:` does not scale.
- Token names are semantic: role + size step + weight where it varies (`headingLG`, `bodySMRegular`, `bodyXSSemibold`). Never point values (`size28`, `font14`).
- Put line height, letter spacing and text case into the `AppTextStyle` when the design system specifies them.
- Apply with `.textStyle(_:)`; never `.font(.system(size:))` in a view.
- Exception: a fixed `.font(.custom:size:)` only for a label the design explicitly wants non-scaling, with a comment saying why.

```swift
Text("Welcome")
    .textStyle(.headingLG)
```

## Style with a foreground color

Use the combined overload instead of separate `.font` and `.foregroundStyle`, so a style and its color are set together:

```swift
Text("Caption")
    .textStyle(.bodySMRegular, foregroundStyle: .textSecondary)
```

For styled runs inside one `Text`, use `.textStyleText(_:)` / `.textStyleText(_:foregroundStyle:)`, which return `Text`. Combine runs with string interpolation (`Text("\(first) \(second)")`), not `+`, deprecated since iOS 26.
