# iOS Gesture Keyboard (Fleksy replacement) — Design

Date: 2026-11-30. Updated 2026-12-21 to match the app. Status: v1 is built. Later features have their own specs in `docs/superpowers/specs/`; known issues are in `docs/todo.md`.

## Intent and why
The user's favorite keyboard, Fleksy, was cancelled. They want an iOS keyboard they can use daily, built around Fleksy's gesture workflow: fix, add and delete words by swiping, without leaving the keys. Personal use first; possible paywalled publication later.

## Goals
- Native iOS custom keyboard extension (Swift, SwiftUI inside) plus a containing app.
- Gestures (core feature, all confirmed by the user):
  - Swipe up/down after a typed word cycles it through dictionary suggestions (replaces the word in place).
  - Swipe up when at the start of the suggestion list adds the current word to the user dictionary. Works with the suggestion bar hidden.
  - Swipe left on the letter rows deletes backward by word; swipe right adds a dot (see "Horizontal swipes").
  - Swipe left/right on the space bar switches language.
  - Long-press or drag on the space bar moves the cursor.
- Languages: Czech and English. Czech layout is QWERTY by default, QWERTZ as an option. Diacritics via long-press popup, popup placement user-adjustable.
- Suggestion bar above the keys, hideable.
- Space bar shows the active language name with arrows (e.g. `◁ Czech ▷`), as in the user's Fleksy recording, hinting that it can be swiped.
- A numbers/symbols layer reached by a `123` key, defined as layout data like the letter layers.
- Containing app manages: user word list, themes, layout choice, popup placement.
- Themes: background, foreground and accent color (accent used for pressed-key feedback), no images. The pressed-key popup and its short trail are the only motion. User picks one theme, or one for light and one for dark mode (dark theme optional; if unset, the light theme is used in both).
- Full Access is on (`RequestsOpenAccess = YES`), because without it the keyboard can neither read nor write the App Group: no themes, settings or saved words from the app, and no saving added words or the active language. No haptics in v1. The keyboard makes no network calls; with Full Access on, iOS no longer enforces this, so the code must. If the user has not allowed Full Access (`hasFullAccess`), typing keeps working on built-in defaults, and onboarding asks the user to allow it.

## Non-goals
- No images, animations or rich theming in v1.
- No network and no haptics in v1.
- No languages beyond Czech and English in v1.
- Not matching Fleksy's prediction quality or "forgiving taps" in v1.

## Anti-goals (failure even if it technically works)
- Gestures that misfire during normal typing.
- The extension getting killed for memory.
- Any user typing leaving the device.

## Constraints
- iOS custom keyboards must be keyboard extensions (principal class `UIInputViewController`, UIKit, hosting SwiftUI), shipped inside a containing app. Platform rule, not a choice.
- Extension memory limit is tight (roughly 50–70 MB, device-dependent): Czech word list must be compact, ideally memory-mapped.
- Text access only through `textDocumentProxy`; its context before the cursor can be limited or nil in some host apps.
- Secure and password fields always use the system keyboard.
- A way to switch keyboards (`advanceToNextInputMode`) is required. Draw a globe key only when `needsInputModeSwitchKey` is true; on iPhones where the system draws its own globe below the keyboard, the keyboard does not.
- Claude writes the implementation; the user (a junior iOS developer) reviews, runs device checks and decides. Claude explains its choices.
- Deployment target: iOS 17 (see Deployment target).

## Approaches considered (touch handling)

B was chosen first. On a device it lost letters during two-thumb typing, because `DragGesture` follows one finger at a time, so the touch source is now C. The keys are still drawn in SwiftUI and `TouchClassifier` still owns all the rules.

- **A. SwiftUI Button per key, swipe gestures on the middle row.** Idiomatic but buttons claim touches and fight the swipe and long-press gestures.
- **B. One touch surface for the whole keyboard (first choice, since replaced).** SwiftUI draws keys; a single `DragGesture(minimumDistance: 0)` over the keyboard classifies each touch as tap, long-press, or swipe and finds the key by frame lookup. One owner for tap/swipe/long-press rules. Cost: custom hit-testing, accessibility labels added deliberately.
- **C. UIKit touch view (`touchesBegan` etc.).** Most precise, and it follows several fingers, but UIKit. **In use now** (`TouchSurface`). The layout and gesture code didn't depend on the touch source, so only that part was swapped.

Kept from B: one touch surface with one owner for the gesture rules, because gestures are the main feature.

## Design

### Components
1. **Layout model.** Layouts are data: rows of keys, each key with a main character, long-press variants, and a role (letter, shift, delete, space, globe, return). QWERTY, QWERTZ and English are definitions of the same structure. Selection stored in the App Group.
2. **Keyboard view (SwiftUI).** Renders a layout with the active theme. Keys are not buttons.
3. **Touch classifier.** `TouchSurface` (UIKit) reports every finger, and each finger gets its own `TouchClassifier`. When a second finger lands, a key still being pressed fires at once, which keeps the typed order. The classifier resolves a touch to: tap on a key, long-press (opens diacritics popup, still finger required), swipe in the swipe zone, or space-bar action. A swipe cancels a pending long-press once movement passes a threshold. Thresholds are tuned on a real device. Single place for all of these rules.
4. **Swipe area.** Up/down swipes work anywhere on the keyboard (any row, including starting on the space bar), as the user verified in Fleksy. A key types only when the finger lifts without having become a swipe, so a swipe never also inserts the letter it started on. The space bar's left/right swipe changes language (direction decides between it and the vertical swipes). Letter-row horizontal swipes: see "Horizontal swipes".
5. **Text actions.** Operate on `textDocumentProxy`: read last word from `documentContextBeforeInput` (handle nil), replace word via repeated `deleteBackward()` then `insertText()`, delete last word, move cursor with `adjustTextPosition(byCharacterOffset:)`.
6. **Suggestion engine.** Bundled, memory-mapped word lists with frequencies and word pairs, combined with the user's own words and `UITextChecker` guesses behind the `CandidateProvider` protocol. v1 started with `UITextChecker` alone. Details: `docs/superpowers/specs/2026-12-02-context-word-prediction-design.md`.
7. **User dictionary.** Own word list stored as files in the App Group container (not `UITextChecker.learnWord`), per language. Simple, clean format so the later AI cleanup can read it.
8. **Containing app.** Onboarding (how to enable the keyboard), word list management, theme editor (background, foreground, accent; one theme or light/dark), layout choice (QWERTY/QWERTZ), popup placement setting. Settings shared via App Group.
9. **Language switch.** Space-bar swipe swaps layout and dictionary between Czech and English. Globe key remains for switching keyboards.

### Themes
A theme is `{background, foreground, accent}` stored as RGBA or hex (SwiftUI `Color` is not `Codable`). Setting = light theme + optional dark theme. Extension reads appearance from its trait collection; behavior must be tested on a device because keyboards can follow the host field's appearance. Contrast check in the app is a nice-to-have.

### Build order (each step testable on a phone)
1. Keyboard shell: English QWERTY from layout data, taps, shift, delete, space, globe.
2. Touch classifier with swipe-left delete-word.
2b. Smart punctuation (auto-space, auto-capitalization, double-space period) with the on/off setting in the App Group.
3. Suggestion cycling (swipe up/down) with `UITextChecker`.
4. Add-to-dictionary (swipe up at list start) with App Group storage.
5. Czech layout, long-press diacritics popup, QWERTZ option.
6. Space-bar language swipe and cursor drag.
7. Containing app: word list, themes (background, foreground, accent), comma-key option.
8. Pressed-key popup (can be pulled earlier, since it only needs the touch classifier from step 2).
9. Emoji panel.

### Phase two (not in v1)
AI word-list cleanup in the containing app only. Calls Claude Sonnet (`claude-sonnet-5-5`) over HTTPS with `URLSession` (no official Swift SDK) using the user's own API key stored in the Keychain; spending limit set in the provider console. The call sits behind a protocol so a backend proxy plus StoreKit paywall can replace it if the app is ever published. Send the list in chunks, request structured JSON with a reason and confidence per suggestion, check `stop_reason`, do not send sampling parameters. Suggestions are shown for the user to approve; nothing is added or deleted automatically. Cloud use is opt-in and sends only the word list.

## Decided by the user
Native extension; one touch surface (approach B, now C); Czech and English; QWERTY default with QWERTZ option; diacritics by long-press; user-adjustable popup placement; hideable suggestion bar; the five gestures above; no haptics; Full Access on so the keyboard can save words; add-word gesture works blind; themes with background, foreground and accent only, one or two themes; wordlist and themes in containing app; AI cleanup in phase two with Sonnet and own key; Claude writes the code.

## Claude's calls (user can overrule)
`UITextChecker` first (word lists were added later); word list in own App Group files; layouts as data; build order; Keychain storage and protocol boundary for the AI call; RGBA theme storage.

Added after builder check (Claude's calls, user can overrule):
- "Word" = letters incl. Czech diacritics, with apostrophes/hyphens inside the word. Trailing spaces and punctuation (including the auto-inserted space) are skipped when finding a word. Which word is focused: see "Focused word". If `documentContextBeforeInput` is nil or empty, gestures do nothing (no fallback).
- Active language is global, persisted in the App Group, and survives between fields. It lives in a keyboard-state file that only the extension writes, separate from the settings file that only the app writes, so neither overwrites the other. Czech and English are one keyboard entry in the system list.
- Theme follows the keyboard's own trait collection (system appearance); if a host forces another appearance, that's accepted for v1.
- User-added words are merged into suggestions. How they rank against the word list and `UITextChecker` is in the word prediction spec.
- `UITextChecker` gives Czech guesses on a device (see the spike below), and a bundled Czech word list was added for ranking and completions.
- The containing app includes a simple test text field in onboarding.

## Focused word (decided by the user)
Up/down swipes act on the "focused word", decided by the cursor position:
1. Cursor after a space (`good |`): the word right before the space(s) is focused (the word just completed).
2. Cursor at the end of a word with no space (`good|`): the word before that one is focused. The word being typed is never the target.
3. Cursor strictly inside a word (`go|od`): that word is focused. This is how to fix a word several words back.
Consequences: at the start of a word (`good |next`), rule 1 applies and `good` is focused, so editing `next` means placing the cursor inside it. Punctuation attached to a word is skipped when finding it (`good, |` focuses `good`).
Cursor after a swipe on a word that is not directly before the cursor (observed in Fleksy by the user): the cursor ends up right after that word and its space, as if the word had just been typed. Claude's reasoning and call: this is needed for the rules to hold, because ending at the word's end with no space would make rule 2 focus the previous word and break repeated cycling. This applies to the last word of the text as well, and the keyboard never inserts a space for the user: to use up/down on the last word, the user types a space first (user's decision; rule 2 would otherwise focus the previous word). The side effect is that the user must move the cursor back to the end of the text to continue typing there. Alternative rejected for v1: restoring the original cursor position, which needs extra state to remember the cycled word and breaks rule 3.
Technical note: replacing a word that is not directly before the cursor means moving the cursor with `adjustTextPosition(byCharacterOffset:)`, deleting and inserting, then restoring the cursor. The keyboard's own cursor moves and edits also trigger the text-change callbacks, so the list-position tracking must ignore changes the keyboard made itself. `documentContextBeforeInput` and `documentContextAfterInput` may be truncated by the host; words beyond the available context cannot be focused.

## Horizontal swipes on the letter rows (decided by the user)
Swipe left deletes backward from the cursor:
- Text before the cursor ends with punctuation + space (`.`, `,`, `?`, `!`): delete the punctuation, keep the space (`good. |` becomes `good |`).
- Ends with a single space after a word: delete the space and the word (`good |` becomes `|`).
- Ends with two spaces: the first swipe deletes one space; the next deletes the remaining space and the word.
- Right after a swipe down split one word into two (`helloworld ` became `hello world `): delete both words, because they came from one correction. With punctuation behind them, the first swipe deletes the punctuation as above and the next deletes both words. Any other edit or cursor move in between ends this. Claude's call: swipe left deletes the words rather than restoring the typed one, because swipe up already does that.
Swipe right adds a dot and a space, nothing else. With smart punctuation on, the next letter is then capitalized as after any sentence end. Claude's call: when the text before the cursor ends with a single space after a word, the swipe turns that space into ". " (`good |` becomes `good. |`), which is the inverse of swipe left, and if there is no trailing space it inserts ". ".
Swipe right when the text before the cursor already ends with ". " (user's decision): the space is deleted and ". " is added, so `good. |` becomes `good.. |`, and further swipes extend it (`good... |`).
Swipe left with the cursor in the middle of a word (user's decision): deletes the whole word, including the part after the cursor, and the space behind it, same as swipe left after a word. Implementation note: the keyboard can only delete backward, so it first moves the cursor past the word and its trailing space with `adjustTextPosition(byCharacterOffset:)`, then deletes the full length. Claude's call: if no space follows the word (last word of the text), only the word is deleted; and the space before the word stays.
Claude's call for an undefined case: swipe left right after a lone punctuation mark with no space (`good.|`) deletes just that mark.

## Suggestion list behavior (decided by the user)
- Candidate list = the bundled word list, the user's own words and `UITextChecker` guesses, ranked together (see the word prediction and missing-space specs). Position 0 is the word as typed; default position is always 0.
- Swipe down: position +1 and replace the word with that candidate (1st, 2nd, 3rd...). Swipe up: position -1 (back toward the typed word).
- Swipe up at position 0 (never moved, or scrolled back): add the last typed word to the user dictionary.
- The keyboard tracks the current position. Position resets to 0 on typing, deleting, or cursor movement.
- No auto-correct. Nothing changes without a swipe or a tap on a suggestion. (An optional auto-correct setting is out of scope for v1.)
- Claude's call: at the end of the list, further swipes down do nothing (no wrap-around).
- Words are removed from the dictionary only in the containing app, never from the keyboard. No undo gesture.

## Capitalization of candidates (decided by the user)
Problem to fix (Fleksy flaw): a word saved with a capital (e.g. at sentence start) was always offered capitalized.
- User's own saved words are stored lowercase (using the Czech/English locale for lowercasing). Dictionary lookup ignores case.
- When offered, a user word takes the case shape of the word being replaced: `vivez` -> `vibez`, `Vivez` -> `Vibez`, `VIVEZ` -> `VIBEZ`.
- `UITextChecker` guesses keep their own capitalization (Praha, NASA stay intact). Adjustment is upward only: if the typed word is capitalized or all caps, a lowercase guess is raised to match; a lowercase typed word never lowers a guess. Whether the checker already mimics input case is verified on a device at build step 3.
- Later phase (optional, not v1): sentence-start heuristic (a first-letter capital at sentence start is stored lowercase; mid-sentence it is stored as a proper noun), and a per-word "always capitalized" toggle in the app.

## Smart punctuation (decided by the user; nothing here is automatic on iOS, the extension implements all of it)
- After `.`, `?`, `!`: a space is inserted automatically and the next letter is capitalized.
- After `,`: a space is inserted automatically (no capitalization).
- Typing a space yourself after the auto-space produces two spaces.
- A single space typed before `.`, `,`, `?` or `!` is removed (`how are you ?` becomes `how are you? `), except after a digit before `.` or `,`.
- Double space becomes ". " (as on the system keyboard) when the character before the spaces is not a space or punctuation.
- One setting in the containing app, "Smart punctuation", enables or disables all of the above together (Claude's call: one switch for v1; can be split later).
- The host field's capitalization request (`autocapitalizationType`: none/words/sentences/all characters) is always respected, regardless of the setting. Empty or nil `documentContextBeforeInput` is treated as a sentence start (verify on a device).
- Claude's calls to limit misfires: auto-space and auto-capitalization are off when `keyboardType` is URL or email; if a digit is typed right after an auto-inserted space that followed punctuation, the space is removed (`3.14`). Known limitation: `e.g.` and addresses not starting with `www` (e.g. `google.com`) can still misfire; the toggle is the escape hatch.
- Web-address heuristic (user's request): when `.` is typed, take the current token (characters since the last whitespace). If the token (case-insensitive) is `www`, or starts with `www.` or `mailto:`, or contains `://` (any scheme: http, https, ftp, sftp, file...), or contains `@` (email addresses), auto-space and auto-capitalization are suppressed for the rest of that token, until the user types a real space. This covers every dot in `www.google.com`, `https://google.com/page` and `eva@gmail.com`, not just the first. The rules are a small set of checks that is easy to extend. Numbers like `3.14` and `1.2.3` are covered by the digit rule. Not covered in v1: bare domains without `www` or a scheme (e.g. `google.com`); a retroactive fix (undo the auto-space when a known ending like `com` or `cz` follows) is possible later.
- Interaction rules: the trailing auto-space is skipped when finding the last word; suggestion position resets after punctuation.

## Features added after the user's Fleksy screen recording (decided by the user)
- Pressed-key feedback: an accent-colored popup above the pressed key (with a short fading trail of recently pressed keys), as in the recording. This adds a third theme color, the accent. Claude's call: the accent is editable in the app together with background and foreground, and the light/dark theme pair has an accent each.
- Built-in emoji panel behind the emoji key. Claude's call: it comes last in the v1 build order, because it is large (emoji data, memory, recents) and nothing else depends on it.
- Comma key on the main layer: optional, enabled or disabled in the app. Claude's call: off by default, matching Fleksy's layout.
- Emoji suggestions in the suggestion bar: later phase, not v1. Next-word predictions are part of the suggestion bar (see section 7 of `docs/superpowers/specs/2026-12-02-context-word-prediction-design.md`).
- Search icon (GIFs, Spotify and similar): not wanted; non-goal.
- Suggestion bar content (decided by the user): three slots with candidates for the word currently being typed. A previously focused word or a word the cursor was moved into gets bar candidates only while swipe cycling it, when the bar shows that word's cycle list. What the bar shows in each mode (completions while typing, next-word predictions after a space, the swipe-cycle list) is specified in section 7 of `docs/superpowers/specs/2026-12-02-context-word-prediction-design.md`.

## Long-press popup (from the user's Fleksy screenshots)
- Long-press on a key that has variants hides the normal keys and shows a horizontal strip of tiles over the top of the keyboard area (it may overlap the suggestion bar). On a key without variants the normal keys stay visible and only the pressed key and its row neighbors are drawn as the strip (confirmed by the `H` and `P` screenshots).
- Variant letters: the strip starts at the pressed key's own x position, with the plain letter first and its variants following to the right, one key-pitch apart. Czech `e` shows `e`, `é`, `ě`. With Shift active the variants are uppercase.
- Letters without variants: the strip is the physical row, so holding `H` shows `G`, `H`, `J`, and the user can slide back and forth along the whole row. This also serves as the "no diacritics here" signal.
- Selection: the finger slides horizontally; the tile under the finger is selected. Releasing inserts the selected tile's character. No tap on a tile.
- Look: the selected tile is accent-colored and raised; the two neighboring tiles are a darker shade of the accent and sit lower; tiles farther away are plain text without a box.
- Right-edge keys: `P` (no variants) shows its row neighbor `O` on the left, as in the screenshot. Claude's call for any variant letter near the right edge: the variant strip extends to the left so it stays on screen. Czech should rarely hit this.
- Popup placement is user-adjustable (vertical offset), as the user remembers from Fleksy.

## Deployment target
iOS 17 (Claude's recommendation; nothing in the design needs a higher version). Enables `@Observable` and current SwiftUI. User may raise it.

## Czech spell-checker spike (2026-11-30)
On the iOS 18.6 and 27.0 simulators `UITextChecker.availableLanguages` lists `cs_CZ`, but for Czech it never reports a misspelling and returns no guesses or completions. English guesses work; completions came back empty on both. Simulators can lack language assets, so this was **inconclusive** until run on a device (app, Debug build: Settings tab > "Debug: spell checker"). If Czech returns nothing there too, a bundled open-licensed word list is needed, as decided above.

On the user's device (2026-12-02), Czech guesses work, including adding diacritics.

## Left to the builder
Exact swipe distance and long-press timing thresholds; popup layout details; file format for word lists; compact Czech word-list source and format; accessibility labels.
