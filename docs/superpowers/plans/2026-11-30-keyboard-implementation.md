# Gesture Keyboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the iOS keyboard (containing app + keyboard extension) described in the design doc: Fleksy-style swipe gestures, Czech/English, user dictionary, themes.

**Architecture:** Three targets. `Swipekey` (containing app, MVVM per the project rules), `SwipekeyKeyboard` (keyboard extension; SwiftUI view hosted in a `UIInputViewController`), and `KeyboardCore` (local Swift package shared by both). All text logic is pure functions over a `TextContext` value that return `[TextEdit]`; the extension is the only code that touches `textDocumentProxy`. One touch surface (`DragGesture(minimumDistance: 0)`) classifies every touch.

**Tech Stack:** Swift 6 (default MainActor isolation), SwiftUI, UIKit only for `UIInputViewController`, `UITextChecker`, App Group files (JSON), iOS 17.

**Spec:** `/Users/evachlpikova/Documents/Keyboard/design.md` (read it first; this plan only records decisions the spec leaves open). "Swipekey" is a working name, renameable.

## Global Constraints

- Deployment target iOS 17. No network and no Full Access in v1 (`RequestsOpenAccess = NO`); no haptics.
- Build settings in all targets and the package: language mode Swift 6, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`. Package: `.defaultIsolation(MainActor.self)`. Value types crossing boundaries are `nonisolated` and explicitly `Sendable` (`.claude/rules/concurrency.md`).
- Follow the project rules in `/Users/evachlpikova/Documents/Keyboard/.claude/rules/` (folder structure, screen-state, shared-state, ui-patterns, design-tokens, text-styling, localization, navigation, swiftlint). Notable: `Container` passed through `init`; view models `@Observable`, no `import SwiftUI`, owned via `@State`; `Spacing`/`CornerRadius` caseless enums; explicit stack `spacing:`; `Spacer(minLength:)`; view properties at most 30 lines; named closure arguments; symbolic localization keys with translator comments; no calculations in views.
- Exception to the color rule: theme colors are user data (`RGBAColor`, stored in the App Group), not asset colors. The app's own chrome still uses asset colors. Key letters and language names are not localized; every other user-visible string is.
- Shared data lives in the App Group `group.com.<your-bundle-prefix>.swipekey` as JSON files, written only by the containing app except the user dictionary, which the extension also writes (swipe-up add).
- Tests: none (user's standing preference: ask first, default no). Verification is `#Preview` per state and manual device checks. Pure logic stays in `KeyboardCore` so tests can be added later without refactoring. Commit only when the user says so.
- Extension memory limit about 50 MB: no word list loaded fully into memory (memory-mapped file or on-demand lookups).

## Review Focus

Behaviors the spec implies but no task exercises, most likely to bite first. Each gets a device check in the owning task.
1. `documentContextBeforeInput` is nil or empty (Safari URL bar, some host apps): every gesture does nothing, nothing crashes. (Task 5)
2. Grapheme clusters: emoji and Czech combining diacritics in a word: delete counts use `Character`, not UTF-16 units, so a swipe never leaves half a character. (Tasks 4, 5)
3. The keyboard's own edits trigger text-change callbacks: the list position and focus must not reset from them, and must reset on user typing or cursor moves. (Task 6)
4. URL, email, secure and numeric host fields: smart punctuation off in URL/email; secure fields never show the keyboard; number pads untouched. (Task 4)
5. Memory: Czech word list under the extension limit during a long session; check with Instruments before the task is done. (Task 6)

---

## File Structure

```
Keyboard/                               repo root
├── Swipekey/                           containing app (rules: folder-structure.md)
│   ├── App/        SwipekeyApp.swift, Container.swift
│   ├── Scenes/     Onboarding/, Settings/, Themes/, WordList/
│   ├── Library/    Constants/ (Spacing, CornerRadius), Extensions/, Views/ (ContentStateView, AsyncButton)
│   ├── Service/    Fakes/ (#if DEBUG)
│   └── Resources/  Assets.xcassets, Localizable.xcstrings, InfoPlist.xcstrings
├── SwipekeyKeyboard/                   keyboard extension target
│   ├── KeyboardViewController.swift    UIInputViewController host
│   ├── Keyboard/   KeyboardRootView, KeyboardViewModel, KeyView, SuggestionBarView, LongPressStripView, PressFeedbackView, EmojiPanelView
│   ├── Touch/      TouchClassifier.swift, TouchEvent.swift
│   └── Service/    ProxyTextEditor.swift (applies [TextEdit] to textDocumentProxy), TextCheckerCandidateProvider.swift
└── KeyboardCore/                       local Swift package, no UIKit/SwiftUI
    └── Sources/KeyboardCore/
        ├── Model/      RGBAColor, Theme, ThemeSetting, KeyboardSettings, Language, KeyboardLayout, KeySpec
        ├── Layouts/    LayoutProvider.swift + per-layout data
        ├── Text/       TextContext, TextEdit, WordFocus, TextActions, SmartPunctuation, CaseMatching
        ├── Suggestions/ CandidateProvider.swift, SuggestionCycler.swift
        └── Storage/    ThemeStorage, SettingsStorage, UserDictionaryStorage (+ AppGroup file implementations)
```

---

### Task 0: Project skeleton (YOU, in Xcode, about 30 minutes)

Claude cannot create the Xcode project or sign it; this needs Xcode and your developer account.

**Files:** create the Xcode project `Swipekey` in `/Users/evachlpikova/Documents/Keyboard/`.

**Interfaces:**
- Produces: targets `Swipekey`, `SwipekeyKeyboard`, local package `KeyboardCore` (empty library), App Group capability on both targets.

- [ ] **Step 1:** New iOS App `Swipekey` (SwiftUI, iOS 17 target). Add target "Custom Keyboard Extension" named `SwipekeyKeyboard`. Set `RequestsOpenAccess` to NO in its Info.plist.
- [ ] **Step 2:** File > New > Package: `KeyboardCore` in the repo root; add it as a dependency of both targets.
- [ ] **Step 3:** Apply the build settings from Global Constraints to all three. Add the App Group capability to both targets with the same group id.
- [ ] **Step 4:** Add `Localizable.xcstrings` to the app and extension targets. Set `STRING_CATALOG_GENERATE_SYMBOLS` and `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` to YES.
- [ ] **Step 5: Verify:** run on your iPhone, add the keyboard in Settings > General > Keyboard, switch to it in any text field: the default extension keyboard appears. Tell Claude the exact App Group id.

### Task 1: KeyboardCore models and storage (the contract)

**Files:** create everything under `KeyboardCore/Sources/KeyboardCore/Model/` and `Storage/`.

**Interfaces:**
- Produces (all `nonisolated`, `Sendable`, `Codable`, `Equatable`):
  - `struct RGBAColor { red, green, blue, alpha: Double }`
  - `struct Theme { background, foreground, accent: RGBAColor }`, `static let defaultLight`, `defaultDark`
  - `struct ThemeSetting { light: Theme; dark: Theme? }`, `func theme(isDark: Bool) -> Theme` (dark falls back to light)
  - `enum Language: String { czech, english }`
  - `enum CzechLayoutVariant: String { qwerty, qwertz }`
  - `struct KeyboardSettings { activeLanguage: Language; czechVariant: CzechLayoutVariant; smartPunctuation: Bool; commaKey: Bool; suggestionBarVisible: Bool; popupVerticalOffset: Double }` with defaults from the spec (smart punctuation on, comma key off, bar visible, offset 0)
  - Protocols `ThemeStorage { func load() -> ThemeSetting; func save(_: ThemeSetting) throws }`, `SettingsStorage { load() -> KeyboardSettings; save(_:) throws }`, `UserDictionaryStorage { func words(language: Language) -> [String]; func add(_ word: String, language: Language) throws; func remove(_ word: String, language: Language) throws }`. Words stored lowercased with the language's locale; lookup ignores case.
  - Implementation `AppGroupFileStorage` (one type conforming to all three, JSON files in the App Group container, initialized with the group id) and in-memory `Fake…Storage` types for previews (`#if DEBUG`).

- [ ] **Step 1:** Implement the model types and the three protocols exactly as above.
- [ ] **Step 2:** Implement `AppGroupFileStorage`: missing file returns defaults; a corrupt file returns defaults and is not overwritten until the next save.
- [ ] **Step 3: Verify:** package builds for iOS; in a scratch `#Preview`, save a `ThemeSetting`, reload it, and see it equal.

### Task 2: Containing app shell

**Files:** `Swipekey/App/SwipekeyApp.swift`, `Container.swift`; `Library/Constants/Spacing.swift`, `CornerRadius.swift`; `Library/Views/ContentStateView.swift`, `AsyncButton.swift`; `Model/Enums/ViewState.swift`, `Model/Errors/AppError.swift` (+ `LocalizedError` extension); `Service/Fakes/`.

**Interfaces:**
- Consumes: Task 1 storage protocols.
- Produces: `final class Container { let themeStorage: ThemeStorage; let settingsStorage: SettingsStorage; let userDictionary: UserDictionaryStorage; init(themeStorage:settingsStorage:userDictionary:); static let preview: Container }`; `ViewState<Content>` and `AppError` as in `screen-state.md`; a root `TabView` with enum selection and one `NavigationStack` per tab, with placeholder scenes Settings, Themes, WordList.

- [ ] **Step 1:** Implement the above per the rules files (tokens, `ContentStateView(state:retry:content:)`, `AsyncButton(action:label:)`).
- [ ] **Step 2: Verify:** app launches, three tabs show placeholder screens, previews render with `Container.preview`.

### Task 3: Keyboard shell and layouts

**Files:** `KeyboardCore/.../Model/KeyboardLayout.swift`, `Layouts/LayoutProvider.swift`; extension `KeyboardViewController.swift`, `Keyboard/KeyboardRootView.swift`, `KeyboardViewModel.swift`, `KeyView.swift`, `Touch/TouchClassifier.swift` (taps only for now).

**Interfaces:**
- Consumes: Task 1 settings/theme storage.
- Produces:
  - `enum KeyRole: Sendable, Equatable { letter(String), shift, delete, space, returnKey, numbers, emoji, globe, comma, period }`
  - `struct KeySpec { role: KeyRole; variants: [String] }`, `struct KeyboardLayout { rows: [[KeySpec]] }`
  - `enum LayoutLayer { letters, numbers, symbols }`
  - `LayoutProvider.layout(language: Language, czechVariant: CzechLayoutVariant, layer: LayoutLayer, shifted: Bool, commaKey: Bool) -> KeyboardLayout`: English QWERTY; Czech QWERTY and QWERTZ with the Czech variants from the spec (`á`, `č`, `ď`, `é`/`ě`, `í`, `ň`, `ó`, `ř`, `š`, `ť`, `ú`/`ů`, `ý`, `ž`); numbers and symbols layers; bottom row `123, emoji, space, period, return` (+ comma only if enabled).
  - `@Observable final class KeyboardViewModel` with `theme: Theme`, `layout: KeyboardLayout`, `onTap(_ key: KeySpec)`; `TouchClassifier` resolves a touch location to a key from layout frames and reports `.tap(KeySpec)`.
  - `protocol TextEditing { func apply(_ edits: [TextEdit]) ; func context() -> TextContext }` implemented by `ProxyTextEditor` (Task 4 defines `TextEdit`/`TextContext`; here it only inserts and deletes).
- Behaviors: the whole keyboard is one touch surface; a key fires on lift, never on a swipe. Globe key only when `needsInputModeSwitchKey` is true. Space bar label `◁ <Language name> ▷`. Theme from the trait collection's dark mode via `ThemeSetting.theme(isDark:)`.

- [ ] **Step 1:** Implement layouts and `LayoutProvider` (data only).
- [ ] **Step 2:** Implement view model, root view (subviews 30 lines or fewer), `KeyView`, the controller hosting the view, and the tap-only classifier.
- [ ] **Step 3: Verify on device:** type English and Czech text in Notes; shift, delete, space, return, `123` layers, emoji key placeholder, dark mode switch recolors the keys.

### Task 4: Text engine (pure logic in KeyboardCore)

**Files:** `KeyboardCore/.../Text/TextContext.swift`, `TextEdit.swift`, `WordFocus.swift`, `TextActions.swift`, `SmartPunctuation.swift`, `CaseMatching.swift`; extension `Service/ProxyTextEditor.swift`.

**Interfaces:**
- Produces:
  - `struct TextContext { before: String; after: String }`
  - `enum TextEdit { moveCursor(by: Int), deleteBackward(count: Int), insert(String) }` (counts in `Character`s; the proxy applier converts)
  - `struct FocusedWord { text: String; startOffsetFromCursor: Int; length: Int; endsWithSpace: Bool }`; `WordFocus.focused(in: TextContext) -> FocusedWord?` implementing the three focus rules in the spec (after a space; end of word, no space gives the previous word; strictly inside a word).
  - `TextActions.deleteWord(in: TextContext) -> [TextEdit]` (all the swipe-left cases in the spec, including mid-word and double space), `TextActions.addDot(in: TextContext) -> [TextEdit]` (including `.. ` extension), `TextActions.replaceFocusedWord(with: String, in: TextContext) -> [TextEdit]` (ends with the cursor after the word and its space; never inserts a space when none follows).
  - `struct FieldTraits { keyboardType: URL/email/other; autocapitalization: none/words/sentences/allCharacters }`
  - `SmartPunctuation.edits(afterTyping: String, in: TextContext, settings: KeyboardSettings, traits: FieldTraits) -> [TextEdit]`: auto-space after `. ? !` and `,`, double-space period, digit-removes-space, web-address suppression (`www`, `www.`, `mailto:`, `://`, `@`), URL/email off. `SmartPunctuation.shouldShift(for: TextContext, traits: FieldTraits) -> Bool` (nil or empty context counts as sentence start, `autocapitalizationType` always respected).
  - `CaseMatching.apply(shapeOf typed: String, to candidate: String, isUserWord: Bool, locale: Locale) -> String` per the spec's capitalization section.
- `ProxyTextEditor` applies edits via `adjustTextPosition(byCharacterOffset:)`, `deleteBackward()`, `insertText(_:)` and reads context from both `documentContextBeforeInput` and `documentContextAfterInput`.

- [ ] **Step 1:** Implement the pure types and functions from the spec's rules; one `#Preview`-driven scratch view in the package demo target listing example inputs and resulting strings for every case in the spec's "Focused word", "Horizontal swipes", "Smart punctuation" and "Capitalization" sections.
- [ ] **Step 2:** Implement `ProxyTextEditor` and wire smart punctuation and auto-capitalization into key taps.
- [ ] **Step 3: Verify on device:** type `Hello, how are you? I am fine.` and see automatic spaces and capitals; type `www.google.com` and `eva@gmail.com` with no stray spaces; double space makes `. `; URL field in Safari has smart punctuation off; a word with an emoji deletes whole.

### Task 5: Touch gestures

**Files:** extend `Touch/TouchClassifier.swift`; add `Touch/TouchEvent.swift`; `KeyboardViewModel` gesture handlers.

**Interfaces:**
- Consumes: Tasks 3 and 4.
- Produces: `enum TouchEvent { tap(KeySpec), swipeLeft, swipeRight, swipeUp, swipeDown, spaceSwipeLeft, spaceSwipeRight, spaceDrag(offsetCharacters: Int), longPressBegan(KeySpec), longPressMoved(xPosition: Double), longPressEnded }`. Rules: movement past a distance threshold cancels a pending long press and turns the touch into a swipe; direction decides vertical versus horizontal; a swipe starting on the space bar horizontally is the language swipe; up/down work from any row. Thresholds are constants in one `TouchThresholds` struct tuned on device.
- Behaviors: swipe left and right call `TextActions.deleteWord`/`addDot`; space-bar horizontal swipe switches `activeLanguage` (saved to settings, layout and label update); space-bar long press then drag moves the cursor.

- [ ] **Step 1:** Implement the classifier and event routing.
- [ ] **Step 2: Verify on device:** every horizontal swipe case in the spec's "Horizontal swipes" section; a swipe never types the letter it started on; nil-context field (Safari URL bar) swipes do nothing and do not crash; language switch persists after the keyboard is dismissed and reopened.

### Task 6: Suggestions, cycling and user dictionary

**Files:** `KeyboardCore/.../Suggestions/CandidateProvider.swift`, `SuggestionCycler.swift`; extension `Service/TextCheckerCandidateProvider.swift`, `Keyboard/SuggestionBarView.swift`.

**Interfaces:**
- Consumes: Tasks 1, 4, 5.
- Produces:
  - `protocol CandidateProvider { func candidates(for word: String, language: Language) -> [String] }` returning user words first, then spell-checker guesses.
  - `struct SuggestionCycler { var position: Int; mutating func down(candidates: [String]) -> Outcome; mutating func up() -> Outcome; mutating func reset() }` with `enum Outcome { replace(with: String); addToDictionary; none }`: position 0 is the typed word; down stops at the end (no wrap); up at 0 gives `addToDictionary`.
  - `TextCheckerCandidateProvider` (`UITextChecker`, per `Language`) in the extension.
- Behaviors: the cycler resets on user typing, deleting, or cursor movement but not on the keyboard's own edits (compare expected context after each own edit). Swipe up/down acts on the focused word (Task 4 rules). Suggestion bar shows up to three completions of the word being typed only, empty after a space, hideable via settings. Added words are stored lowercase; case matching applied when offered.
- **Czech spike first:** check `UITextChecker.availableLanguages` for Czech on the device. If missing, bundle an open-licensed compact Czech list as a memory-mapped file and extend the provider; report the decision to the user before continuing.

- [ ] **Step 1:** Czech spike as above; note the result in the design doc.
- [ ] **Step 2:** Implement the provider, cycler, wiring and the bar.
- [ ] **Step 3: Verify on device:** type `vivez `, swipe down repeatedly (list order, stops at end), swipe up back to the typed word, swipe up again to add it; mid-word swipe in an earlier word fixes it and the cursor ends after the word and space; added `vibez` is offered as `Vibez` after a capitalized `Vivez`; check memory in Instruments during a long session.

### Task 7: Long-press strip and pressed-key feedback

**Files:** `Keyboard/LongPressStripView.swift`, `PressFeedbackView.swift`; touch handlers from Task 5.

**Interfaces:**
- Consumes: `KeySpec.variants`, theme accent, `KeyboardSettings.popupVerticalOffset`.
- Behaviors: exactly the spec's "Long-press popup" section (strip anchored at the key, variants to the right, neighbors for keys without variants, finger-slide selection, raised accent tile, lower darker neighbors, plain text beyond; keys hidden only when variants exist; right-edge handling) and the pressed-key popup with a short trail, none of it animating beyond that; respects Reduce Motion by dropping the trail.

- [ ] **Step 1:** Implement both views and hook them to the classifier events.
- [ ] **Step 2: Verify on device:** hold `e`, `s`, `h`, `p` and compare with the user's screenshots; slide to select and release inserts the chosen character; uppercase variants with shift.

### Task 8: Containing app settings and onboarding

**Files:** `Swipekey/Scenes/Settings/`, `Scenes/Onboarding/` (View + ViewModel each).

**Interfaces:**
- Consumes: Task 2 container and Task 1 storages.
- Produces: settings screen controlling layout variant, smart punctuation, comma key, suggestion bar visibility, popup vertical offset; onboarding explaining how to enable the keyboard (open Settings), with a test text field.

- [ ] **Step 1:** Implement both scenes per the rules; every string localized with a translator comment.
- [ ] **Step 2: Verify on device:** toggling each setting changes the keyboard immediately after reopening it.

### Task 9: Themes scene

Claude builds this (the user is building a separate small-scale keyboard on their own, see the mini project notes in the conversation). Needs Tasks 1 and 2.

**Files:** `Swipekey/Scenes/Themes/ThemesView.swift`, `ThemesViewModel.swift`; `Library/Extensions/Color+Extensions.swift` (convert `RGBAColor` to `Color` and back); `Library/Extensions/RGBAColor+Extensions.swift` (contrast ratio).

**Interfaces:**
- Consumes: `ThemeStorage`, `ThemeSetting`, `Theme`, `RGBAColor`; `container.themeStorage` (previews use `FakeThemeStorage`).
- Produces: a screen where the user edits background, foreground and accent (system `ColorPicker`), switches between "one theme" and "separate dark theme", sees a live sample of the keyboard colors, sees a contrast warning when foreground on background is too low, and the setting saves to `ThemeStorage`. The keyboard picks it up next time it appears.

- [ ] **Step 1:** `ThemesViewModel` (`@Observable`, no `import SwiftUI`): holds the draft `ThemeSetting`, `useSeparateDarkTheme: Bool`, a computed `contrastWarning: LocalizedStringResource?`, `save()` via the async button.
- [ ] **Step 2:** `ThemesView` with previews for: one theme, separate dark theme, low contrast.
- [ ] **Step 3: Verify on device:** change colors, reopen the keyboard in Notes, both appearances match.

### Task 10: Word list scene

**Files:** `Swipekey/Scenes/WordList/` (View + ViewModel); `Service/` if a store is needed.

**Interfaces:**
- Consumes: `UserDictionaryStorage`. Because the keyboard adds words while the app is closed, the scene reloads on every foreground and shows `ViewState<[String]>` per language.
- Behaviors: list per language, search, delete (the only place words are removed), empty state.

- [ ] **Step 1:** Implement scene and previews per state.
- [ ] **Step 2: Verify on device:** add a word via swipe-up in the keyboard, switch to the app, see it; delete it, confirm the keyboard stops offering it.

### Task 11: Emoji panel

**Files:** `Keyboard/EmojiPanelView.swift`; emoji data file in the extension; `KeyRole.emoji` wiring.

- [ ] **Step 1:** Category grid of emoji from a compact bundled list (no network), recent emoji saved in the App Group, a key to return to letters.
- [ ] **Step 2: Verify on device:** open from the emoji key, insert, recents update, memory stays under the limit.

---

## Self-review notes

- Spec coverage: gestures (Tasks 4, 5, 6), layouts and `123` layer (3), smart punctuation and web heuristic (4), capitalization (4, 6), focused-word rules and cursor behavior (4, 6), long-press (7), themes with accent (1, 9), settings and comma key (8), word list (10), emoji (11), space bar label and globe rule (3), Czech spike (6). Phase two (AI cleanup) is out of scope and needs its own plan after v1.
- The heuristic extensions beyond `www` and the bare-domain case stay open as later phases in the spec.
