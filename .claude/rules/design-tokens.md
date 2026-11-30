# Design tokens

Every iOS project defines its design system as typed Swift tokens. **Never inline magic numbers in feature code**: a value that represents a design decision belongs in the design system.

## Spacing and corner radius

Define tokens in caseless `enum` namespaces, not as `CGFloat` extensions. A caseless enum can't be instantiated and keeps tokens out of `CGFloat` autocomplete. One enum per concern (`Spacing`, `CornerRadius`).

```swift
enum Spacing {
    static let space4: CGFloat = 4
    static let space8: CGFloat = 8
    static let space16: CGFloat = 16
    // ... up to the design system's largest step
}
```

```swift
.padding(Spacing.space16)
VStack(spacing: Spacing.space8) { ... }
```

- **Name layout tokens by value** (`space4`, `space16`, `radius8`), never by role or T-shirt size (`md`, `cardPadding`). The name matches the Figma value, needs no doc comment or lookup, and a new step (`space10`) never forces a rename. Only text styles are semantic (`text-styling.md`).
- The steps and values come from the project's design system. Add missing steps to the token enums before using them in feature code.

## Colors

Colors live in `Assets.xcassets/Colors/` as `.colorset` assets, organized by category, and are referenced through Xcode's generated symbols. No hardcoded hex, `Color(white:)` or `Color(red:green:blue:)` in feature code.

```
ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES
```

This generates type-safe `Color`/`UIColor` symbols with nothing checked into git, and typos are compile errors. Use the static member: `Color.tokenName`, or `.tokenName` where the type is inferred (`.foregroundStyle(.textPrimary)`). Not `Color(.tokenName)`.

## Typography

All text styling goes through `AppTextStyle` constants (`text-styling.md`). Never `.font(.system(size:))`.

## Image assets

Icons and images live in `Assets.xcassets/Icons/`.

**SVG first** for icons and flat artwork:

- Import a single SVG with `"preserves-vector-representation": true`. It renders at any scale, so no @1x/@2x/@3x variants.
- Don't commit PNG variants next to the SVG. If Figma exports both, keep only the SVG.
- `Contents.json` references only the SVG, with `"idiom": "universal"`:

```json
{
  "images": [{ "filename": "iconName.svg", "idiom": "universal" }],
  "info": { "author": "xcode", "version": 1 },
  "properties": { "preserves-vector-representation": true }
}
```

**PNGs** (@2x + @3x, no @1x: no supported iOS device has a 1x screen) only for raster artwork that can't be vector (photos, 3D illustrations, bitmapped textures) and pixel-art icons where anti-aliased SVG would look wrong. `Contents.json` lists the PNGs with `"scale": "2x"` / `"3x"` and no `preserves-vector-representation`.
