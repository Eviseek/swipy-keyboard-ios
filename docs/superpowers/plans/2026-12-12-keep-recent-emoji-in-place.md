# Keep Recent Emoji in Place Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Recent emoji stop moving under the finger, and the emoji panel gets a 7 × 4 grid with bigger emoji and system-style tabs.

**Architecture:** `RecentEmoji.adding` keeps existing emoji in place. The view model saves every tap but refreshes the shown `recentEmoji` only when the panel closes (letters key, or `onAppear`). `EmojiPanelView` measures its grid height and splits it into 4 rows of 7 fixed columns.

**Tech Stack:** Swift 6, SwiftUI, keyboard extension target `swipey-keyboard`.

**Spec:** `docs/superpowers/specs/2026-12-12-keep-recent-emoji-in-place-design.md`

## Global Constraints

- No tests (user's choice). Build check (every task): `xcodebuild -project swipy-keyboard-ios.xcodeproj -scheme swipy-keyboard-ios -destination 'generic/platform=iOS Simulator' build -quiet` → exit 0, no new SwiftLint warnings in touched files.
- Recent limit 28 (4 rows × 7). Emoji font 32 pt. Exactly 7 columns. 4 rows visible. Grid spacing `Spacing.space4`.
- Keyboard text doesn't scale with Dynamic Type (`AppTextStyle` comment): new sizes go into `AppTextStyle` / `KeyboardMetrics`, no literals in views.
- Every stack sets `spacing:`; no `GeometryReader` background hack (`onGeometryChange`).

## Review Focus

- Tapping the same new emoji twice in one visit: it goes to the front once, not duplicated (covered by `adding` keeping existing entries).
- Keyboard dismissed while the panel is open: emoji used in that visit appear in the recent list next time (save happens per tap; `onAppear` reloads).
- Recent list empty on first open: the panel still opens on Smileys (`recent.isEmpty`), and the shown list is still empty after tapping, until it closes.
- Suggestion bar off (216 pt keyboard): 4 rows of 32 pt emoji don't clip or overlap (check in simulator, Task 3).
- Landscape (compact rows, 160 pt keyboard): grid stays usable, rows not crushed below the emoji size; it scrolls instead.

---

### Task 1: Recent order and update timing

**Files:**
- Modify: `swipey-keyboard/Emoji/RecentEmoji.swift`
- Modify: `swipey-keyboard/Keyboard/KeyboardViewModel+Emoji.swift`
- Modify: `swipey-keyboard/Keyboard/KeyboardViewModel.swift:176-181` (`.layerSwitch` case in `onTap`)

**Interfaces:**
- Produces: `RecentEmoji.limit == 28`; `RecentEmoji.adding(_:to:) -> [String]` (unchanged signature).

- [ ] **Step 1: Change `RecentEmoji`**

`limit = 28`. `adding`: if `recent.contains(emoji)`, return `recent` unchanged; otherwise `[emoji] + recent`, cut to `limit`. Update the doc comment ("newest first; a used emoji keeps its place").

- [ ] **Step 2: Change `remember(_:)`**

Load `stateStorage.load()`, set `state.recentEmoji = RecentEmoji.adding(emoji, to: state.recentEmoji)`, save. Don't assign `recentEmoji`. Comment why: the panel's list must stay still while it's open.

- [ ] **Step 3: Refresh the shown list when the panel closes**

Add `private func closeEmojiPanel()` in `KeyboardViewModel+Emoji.swift` (internal if the main file needs it): `showsEmoji = false; recentEmoji = stateStorage.load().recentEmoji`. Call it from the `.layerSwitch` case instead of `showsEmoji = false`. `onAppear` already reloads `recentEmoji` from storage, so leave it.

- [ ] **Step 4: Build**

Run the build check. Expected: exit 0.

- [ ] **Step 5: Commit**

```bash
git add swipey-keyboard/Emoji/RecentEmoji.swift swipey-keyboard/Keyboard/KeyboardViewModel+Emoji.swift swipey-keyboard/Keyboard/KeyboardViewModel.swift
git commit -m "Keep recent emoji in place while the panel is open"
```

### Task 2: 7 × 4 grid with 32 pt emoji

**Files:**
- Modify: `swipey-keyboard/Library/Constants/AppTextStyle.swift` (`emoji` → 32)
- Modify: `swipey-keyboard/Library/Constants/KeyboardMetrics.swift` (replace `emojiCell` with `emojiColumns = 7`, `emojiVisibleRows: CGFloat = 4`)
- Modify: `swipey-keyboard/Emoji/EmojiPanelView.swift` (`grid`)

**Interfaces:**
- Produces: `KeyboardMetrics.emojiColumns: Int = 7`, `KeyboardMetrics.emojiVisibleRows: CGFloat = 4`.

- [ ] **Step 1: Tokens**

`AppTextStyle.emoji` = `.system(size: 32)`. Add the two metrics; remove `emojiCell` once nothing uses it.

- [ ] **Step 2: Grid**

- Columns: `Array(repeating: GridItem(.flexible(), spacing: Spacing.space4), count: KeyboardMetrics.emojiColumns)`.
- `@State private var gridHeight: CGFloat = 0`, set by `.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { gridHeight = $0 }` on the `ScrollView`.
- Row height: `(gridHeight - Spacing.space4 * (emojiVisibleRows - 1)) / emojiVisibleRows`, floored at a minimum that fits the glyph (about 38 pt rendered at 32) so landscape scrolls instead of clipping. This is layout math, so put it in a small `private var rowHeight: CGFloat` on the view with that comment; it's the one place it's used.
- Cell: `.frame(maxWidth: .infinity)` and `.frame(height: rowHeight)`.

- [ ] **Step 3: Build**

Run the build check. Expected: exit 0.

- [ ] **Step 4: Commit**

```bash
git add swipey-keyboard/Library/Constants swipey-keyboard/Emoji/EmojiPanelView.swift
git commit -m "Show the emoji panel as a 7 by 4 grid with bigger emoji"
```

### Task 3: System-style category tabs, check in simulator, close the to-do

**Files:**
- Modify: `swipey-keyboard/Library/Constants/AppTextStyle.swift` (add `emojiTab`)
- Modify: `swipey-keyboard/Library/Constants/KeyboardMetrics.swift` (add `emojiTabSelection: CGFloat`)
- Modify: `swipey-keyboard/Emoji/EmojiPanelView.swift` (`categoryButton`)
- Modify: `docs/todo.md` (remove "Keep recent emoji in place"; remove the `# Emoji` heading if it's empty)

- [ ] **Step 1: Tokens**

`AppTextStyle.emojiTab = AppTextStyle(font: .system(size: 22, weight: .light))`. `KeyboardMetrics.emojiTabSelection = 36` (circle diameter).

- [ ] **Step 2: Tab look**

Icon uses `.textStyle(.emojiTab)` and always `theme.foreground`. Selected tab: `Circle().fill(Color(theme.bottomRow))` behind it at `emojiTabSelection`, only when selected. Keep `.isSelected` trait and the label.

- [ ] **Step 3: Build**

Run the build check. Expected: exit 0.

- [ ] **Step 4: Simulator check**

Show the keyboard in a spare simulator (see memory note: `AppleKeyboards` defaults, temporary auto-focused field, don't commit it). Taps can't be automated, so either open the panel via a temporary `showsEmoji = true` default or ask the user to tap. Screenshot: suggestion bar on and off, Recent and Smileys, portrait and landscape. Expected: 7 columns, 4 rows, no clipped emoji, selected tab circle visible in light and dark. Tune `emojiTab` / `emojiTabSelection` against the user's screenshot if needed. Revert the temporary changes.

- [ ] **Step 5: To-do and commit**

```bash
git add swipey-keyboard/Library/Constants swipey-keyboard/Emoji/EmojiPanelView.swift docs/todo.md
git commit -m "Restyle the emoji tabs and close the recent-emoji to-do item"
```

The recent order itself (tap doesn't move, new emoji appears after closing) needs the user's device, since simulator taps don't work.
