# Swipy Keyboard

An iOS keyboard for Czech and English where you correct, add and delete words by swiping over the keys. I used Fleksy until it was discontinued, and this is a keyboard for my own daily use built around the same gestures. It is in development and not on the App Store.

**Stack:** Swift 6, SwiftUI, UIKit for touch input, a local Swift package, Python for building the word lists. iOS 17.6+, no third-party dependencies.

<p>
  <img src="docs/images/keyboard.png" width="300" align="top" alt="Typing Hey in Notes: three suggestions above a QWERTY layout, with English shown on the space bar">
  <img src="docs/images/emoji-panel.png" width="300" align="top" alt="The emoji panel in Notes on the recently used tab, with category icons along the bottom">
</p>

## Gestures

| Gesture | What it does |
|---|---|
| Swipe down | Replaces the last finished word with the next suggestion |
| Swipe up | Goes back towards the word as typed; once there, saves it to your own words |
| Swipe left | Deletes the previous word |
| Swipe right | Adds a dot and a space |
| Swipe left or right on the space bar | Switches between Czech and English |
| Hold the space bar and drag | Moves the cursor |
| Hold a letter | Shows its accented variants, or the neighbouring letters if it has none |

There is no autocorrect: a typed word changes only when you swipe or tap a suggestion.

## Other features

- **Suggestion bar:** completions while typing and next-word predictions after a space. It can be hidden.
- **Smart punctuation:** adds a space after punctuation and capitalizes the next sentence. It can be turned off.
- **Emoji panel** with recently used emoji.
- **The app:** setup guide, your saved words, colour themes (optionally a separate one for dark mode), and QWERTY or QWERTZ for Czech.

## How it works

| Part | What it holds |
|---|---|
| [`swipey-keyboard/`](swipey-keyboard) | The keyboard extension: key views, touch handling, emoji panel |
| [`KeyboardCore/`](KeyboardCore) | Local package shared by both targets: layouts, text editing rules, suggestions, storage |
| [`swipy-keyboard-ios/`](swipy-keyboard-ios) | The app: settings, themes, word list, setup guide |
| [`scripts/`](scripts) | Python script that builds the word lists |

- **Touch.** The keys are drawn in SwiftUI but are not buttons. One transparent UIKit view reports every finger, because SwiftUI's `DragGesture` follows one finger at a time and lost letters when typing with two thumbs. [`TouchClassifier`](swipey-keyboard/Touch/TouchClassifier.swift) then decides whether each touch is a tap, a swipe or a long press.
- **Word lists.** iOS gives keyboard extensions little memory, so the lists (150,000 Czech and 80,000 English words, with common word pairs) are binary files that are memory-mapped instead of loaded whole.
- **Suggestions.** Words are ranked by how common they are, how well they follow the previous word, and how likely the typo is: hitting a neighbouring key costs less than hitting a distant one. Missing accents (`mas` → `máš`) and missing spaces (`dnesje` → `dnes je`) are handled too. The system spell checker adds its own guesses.
- **Shared data.** The app and the extension exchange settings, themes and saved words through files in an App Group.
- **Privacy.** The keyboard asks for Full Access because it needs the App Group. It makes no network calls.

## Status

The features above work. Known bugs and planned changes are in [docs/todo.md](docs/todo.md). The design is described in [design.md](design.md) and [docs/superpowers/specs/](docs/superpowers/specs).

The code is written with Claude Code. I decide how the keyboard should behave, review the changes and test them on a device.

## Running it

1. Open `swipy-keyboard-ios.xcodeproj` in Xcode and run the `swipy-keyboard-ios` scheme. On a device, set your own team, bundle identifiers and App Group.
2. In Settings, open the app's **Keyboards** page, turn on **swipey-keyboard** and allow Full Access.
3. In any text field, hold the globe key and choose **swipey-keyboard**.

## Credits

The word lists are built from the [Leipzig Corpora Collection](https://wortschatz.uni-leipzig.de/en/download) by Leipzig University, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Corpora used: Czech news 2023 and web 2012, English news 2023 and web 2018.

Changes made: [`build-wordlist.py`](scripts/build-wordlist.py) counts words and word pairs in the corpora, keeps the most common ones and stores them in a binary format. The original sentences are not included.
