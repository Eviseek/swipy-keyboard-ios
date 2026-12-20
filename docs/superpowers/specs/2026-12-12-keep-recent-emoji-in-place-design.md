# Keep recent emoji in place, and resize the emoji panel

## Why

Tapping an emoji in the recent list moves it to the front at once, so the list shifts under the finger and the next tap hits a different emoji. While we're in the panel, its sizing moves closer to the system emoji keyboard (measured from a screenshot of it on a 402 pt wide iPhone: about 35 pt wide emoji on a 54 pt grid, 7 columns, 4 rows).

## Goals

- An emoji already in the recent list never moves when used, now or later.
- A new emoji goes to the front, but only after the panel closes, never while it is open.
- The recent list holds 28 emoji (4 rows × 7) and drops the oldest past that.
- Every category grid shows 7 columns and 4 rows at a time, with bigger emoji.
- Category tabs look like the system ones.

## Non-goals

- Changing how the list is stored (`KeyboardState.recentEmoji`, Full Access behaviour stays as it is).
- A system-style globe/mic row below the panel: a third-party keyboard can't draw it.
- Making the keyboard taller while the emoji panel shows.

## Approaches

1. **The view model keeps two versions (picked).** Each tap computes and saves the new list; the list the panel shows (`recentEmoji`) only takes the saved list when the panel closes. The rule lives in the view model and `RecentEmoji`, testable without UI.
2. **The panel snapshots `recent` into `@State` when it opens.** Less code, but domain logic would sit in a view, against "reusable views are dummy", and it can't be unit tested.

Option 1 was proposed as Claude's call and accepted along with this design.

## Design

### Order and timing

- `RecentEmoji.adding(_:to:)`: an emoji already in the list leaves the list unchanged. A new one goes first; the list is cut to `limit`, now 28.
- `KeyboardViewModel.remember(_:)`: computes the new list from the saved one (not from the shown one), saves it right away, and does **not** update `recentEmoji`.
- The shown list (`recentEmoji`) refreshes from the saved list when the panel closes: the letters key in the panel (`.layerSwitch` in `onTap`), and on the next `onAppear` (which already reloads it). So a dismissed keyboard loses nothing.
- Several new emoji in one visit: the last one used goes first (each is added to the front in turn).

### Grid sizing (recent list and every category)

- Emoji font: 32 pt (`AppTextStyle.emoji`, was 30). Renders about 36 pt, close to the system's ~35 pt.
- Exactly 7 equal columns (`GridItem(.flexible())` × 7) instead of the adaptive grid.
- 4 rows share the grid's height evenly: about 53 pt each with the suggestion bar on (keyboard 256 pt), about 43 pt with it off (216 pt). The grid keeps its 4 pt spacing. Builder's call how to measure the height (`onGeometryChange`, no `GeometryReader` background hack).
- Categories still scroll (they hold more than 28). The recent list fits without scrolling in portrait; in landscape the panel is shorter and it scrolls.

### Tabs

- Selected tab: a filled circle behind the icon, icon stays in the foreground color (today: accent-colored icon, no background). The circle color comes from the theme so user themes keep working; Claude's call: use the existing `bottomRow` color rather than add a theme field.
- Icon size and weight closer to the system's thin outline symbols (about 22 pt, light/regular weight), as an `AppTextStyle` token.
- Keep our placement: letters key, globe (when shown), categories, delete.

## Left to the builder

- Exact icon text-style values and circle size, checked against the screenshot in the simulator.
- Check both suggestion-bar settings and landscape in the simulator.
- Update the to-do item (remove it once done).
