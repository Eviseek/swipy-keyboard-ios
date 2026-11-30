# UI patterns

## Dynamic Type — `@ScaledMetric` for non-text elements

`AppTextStyle` scales text (see `text-styling.md`); icons and fixed-size elements don't. Show local `ImageResource` assets through one shared image view that applies Dynamic Type scaling and decorative/functional accessibility. Opt out of scaling only where it would break a fixed-size container.

Where a raw `Image` is unavoidable, multiply every hardcoded `width`/`height` by one `@ScaledMetric private var scale: CGFloat = 1` per view, and size it with `.resizable().scaledToFit().frame(width:height:)`, not `.font(.system(size:))`.

Remote images go through one shared image view, never `AsyncImage` in feature code, so caching, placeholder and error look are defined once.

## Async buttons with loading state

A button that runs async work takes `action: () async -> Void` and owns the in-flight state: it guards re-entry, disables itself and swaps the label for a spinner. Build it once as a shared button. Pass the async view model method (`action: viewModel.onLoginTapped`); don't wrap it in a `Task` at the call site or hide it behind a synchronous shim.

## Scroll behavior

- Default to `.scrollBounceBehavior(.basedOnSize)` on `ScrollView`s whose content may not fill the screen. Omit it where the screen always scrolls or `.refreshable` needs the bounce.
- The tab bar and home indicator are already in the safe area. Use `.safeAreaPadding(.bottom, Spacing.space*)` only to add room beyond that (for example under a custom floating bar), and `.padding(.bottom, Spacing.space*)` for spacing the design asks for inside the content. Don't stack both on one edge without a reason.

## Animation

Animate visibility toggles (expand/collapse, error appearance) with `.animation(_:value:)` on the view, not `withAnimation { }` around the state change. It then runs whoever changed the value. Attach it as low in the tree as possible, since it animates every change in its subtree. Don't animate bulk data loads or list reloads.

```swift
VStack(spacing: Spacing.space8) {
    if viewModel.isExpanded { detailView }
}
.animation(.default, value: viewModel.isExpanded)
```

**State toggles** (favorite, selection, expand) get both `.animation(_:value:)` and a visible response on the element (scale bounce, fill or color change). A custom toggle that swaps instantly is not acceptable (the system `Toggle` has its own feedback).

**Reduce Motion:** custom animations don't turn themselves off, so read the environment value and drop or soften movement (springs, scale bounces, slides, parallax). Prefer a fade or nothing, and keep a non-motion cue (color, fill, icon) so the change stays visible.

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion

.animation(reduceMotion ? nil : .default, value: viewModel.isExpanded)
```

## No fixed frames on whole views

No `.frame(width:height:)` on the root of a reusable view: it kills adaptability across screen sizes and Dynamic Type. Constrain internal elements and let the view size itself (`.frame(maxWidth: .infinity)`). A fixed-width element (a carousel card) is set at the call site, with a comment saying why.

## Reusable views are "dummy" — data in, events out

Reusable views only render: data arrives through `init`, actions leave through closures. No services, fetching or transforming. `@State` is for transient UI state (search query, scroll offset, animation flags), never domain data; if the parent controls a value, take a `Binding`. Style variants and show/hide flags are init parameters.

## Password reveal — keep both fields in the tree

Keep the `SecureField` and the `TextField` mounted and switch with `.opacity` + `.allowsHitTesting`. Swapping with `if`/`else` dismisses and re-presents the keyboard. Hit-testing doesn't move the first responder, so the eye toggle clears the local `@FocusState` and re-sets it on the next tick. Build it once as a shared view.

## Sheets and Dynamic Type

Sheets with dynamic content measure their own height and feed it into `.presentationDetents`, so they grow with text size and longer localized copy. A numeric detent breaks at large sizes.

```swift
@State private var contentHeight: CGFloat = 0

VStack(spacing: Spacing.space8) { ... }
    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
    .presentationDetents(detents)

private var detents: Set<PresentationDetent> {
    contentHeight > 0 ? [.height(contentHeight)] : [.medium]
}
```

`onGeometryChange(for:of:action:)` is iOS 16+ (the variant whose action receives old and new values needs iOS 18); no `GeometryReader` background hack. Keep a fallback detent until the first layout pass, because a sheet needs a valid detent and `[.height(0)]` is not one.

## `@Observable` bindings — use `$viewModel.property`

`@Observable` projects every stored `var` as a `Binding` through `$viewModel.x`. Hand-roll `Binding(get:set:)` only when the getter/setter do real work (transform, gate, side effect); passthrough is always `$`.

## Subviews — `private var` below `body`, 30 lines at most

In every view, pull non-trivial subtrees out of `body` into `private var` computed properties declared below it, so `body` reads as an outline. Extract a separate `View` struct instead when the subtree has its own state, is reused, or is expensive to re-evaluate, because a struct gets its own diffing.

**Each view property stays at 30 lines or fewer**: `body`, every computed `var` and every `func`, counted from the signature to the closing brace. Past that, split it into named sub-properties (or sub-views) so each one reads on a single screen and its name says what it is. This is a soft rule: when splitting would make the code harder to follow (a long `switch` over states, a toolbar that reads best in one piece), break it and say why in a one-line comment. The default is 30.

## No calculations in views

A view lays out state; it doesn't compute. Calendar and date math (`Calendar.current`, components between two dates) and color math (contrast, luminance) go into extensions (`Library/Extensions/<Type>+Extensions.swift`). Screen logic such as matching, filtering, sorting and assembling a string from several values goes into the model or the view model. The view reads the result by name. Showing a value stays in the view: `Text(value, format: .number)` and `.formatted()` render a number or a date (see `localization.md`), but the math that produces it does not.

```swift
// Not in the view:
private func daysRemaining(from now: Date) -> Int {
    Calendar.current.dateComponents([.day], from: now, to: targetDate).day ?? 0
}

// Instead: an extension on Date, and the view reads the result
Text(now.countdown(until: targetDate).days, format: .number)
```

An extension doesn't make the calculation cheaper to run. It makes it reusable (the widget calls the same function), callable with fixed values from a preview, and changeable in one place instead of being copied into every view that needs it. This extends "Reusable views are dummy" (no transforming) to every view.

## Stack spacing and `Spacer`

**Every stack sets its spacing explicitly, even when it is zero:** `VStack(alignment: .leading, spacing: Spacing.space8)`, `HStack(spacing: 0)`. This covers `HStack`, `VStack`, `LazyHStack` and `LazyVStack`. Without `spacing:` the system picks an adaptive default that depends on the platform and on the neighbouring views, so the layout can shift without any code change, and a reader can't tell whether zero was intended. Use a `Spacing` token; a literal `0` is fine.

**Use `Spacer` sparingly, and always set `minLength:`** (`Spacer(minLength: 0)` or a `Spacing` token). Often alignment does the job without one: `.frame(maxWidth: .infinity, alignment: .leading)` pins a child to an edge. A `Spacer` without `minLength` reserves a system-chosen minimum gap that you didn't ask for, which is how stray extra space creeps into rows. Remember that the stack's own `spacing` also applies on each side of a `Spacer`, so the smallest gap around it is `2 × spacing + minLength`.

## Closures and buttons

- Name closure parameters at the call site: `ItemCarouselView(items: items, action: viewModel.onItemSelected)`. A trailing closure hides which of several closures it is. Trailing is fine on stdlib API with one closure (`.map { }`, `.task { }`), and for a `@ViewBuilder` content closure as long as every other closure is named: `ContentStateView(state: state, retry: retry) { items in … }`.
- Sync method → plain `Button`; async method → the shared async button above. `Button` can't take an async method without a `Task` at the call site.
- Pass a no-argument method directly: `Button(action: viewModel.onSubmitTapped) { Text("Submit") }`. Use the `label:` form only when the action needs an argument from the surrounding scope: `Button { viewModel.onItemTapped(item) } label: { ... }`. The trailing action closure is allowed there because `label:` tells the two apart.

## Small rules

- **Padding:** combine consecutive `.padding()` modifiers that share a value: `.padding([.horizontal, .bottom], Spacing.space32)`.
- **`ForEach`:** when `if`/`else` branches differ only in data source, extract the source into a computed property and use one `ForEach`.
- **`Spacer`** pushes siblings apart along the stack's axis. To position one child, use `.frame(maxWidth:alignment:)` / `.frame(maxHeight:alignment:)`. The `minLength:` rule is in "Stack spacing and `Spacer`".
- **Accessibility labels:** a control that hides its text during a state change (a button swapping its label for a `ProgressView`) needs an explicit `accessibilityLabel`. So does every icon-only button; the glyph is not a label.
