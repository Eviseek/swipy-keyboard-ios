# To do

Found while trying the first version on a device (2026-12-01). Not started.

## Tune the swipe-down typo costs

Swipe down now scores one-typo words as word frequency minus the cost of their kind of typo (`RankingTuning`: `neighborKeyCost`, `swappedLettersCost`, `missedLetterCost`, `repeatedLetterCost`, `extraNearLetterCost`, `extraLetterCost`, `farKeyCost`; neighbours come from `KeyNeighbors`). The values were picked with a probe against the bundled lists (2026-12-12; missed, doubled and extra letters retuned 2026-12-29 on 111 typos and about 8,500 generated ones), not on a device.

- Try them on a device and note words that come out wrong, with the word before them: the previous word's pair score (`RankingTuning.pairWeight`) can outweigh a typo cost (at a sentence start `He …` gets 36 points, so `hoe` → `how` only just wins).
- Still wrong after the retune: `thn` → `the` (not `then`), `sould` → `would` (not `should`), `evry` → `very` (not `every`), `prto` → `pro` (not `proto`). The more common word wins; the previous word may settle some of them.
- Accent-only fixes (`mas` → `máš`) still lead as a special case in `CandidateRanking.corrections(…)`. Costs alone can't replace it: `má` (87, an extra `s` next to `a`) still beats `máš` (53).
- `KeyNeighbors` merges the neighbours of all of a language's layouts (Czech QWERTY and QWERTZ differ in `y` and `z`). Pass the chosen layout in if that turns out to matter.
- Later, if needed: a small hand-made override list for cases the formula gets wrong, and learning from the suggestion the user picks after swiping down (needs saved data in the app group and Full Access).

## Advanced autocorrection on swipe down (beta)

Swipe down should guess the word the user was trying to type even when several letters are wrong. The first version is a beta: off by default, turned on with a switch in the app's settings.

- Requested 2026-12-29. Not started; needs a `/spec` first.
- Today `CloseWords` only looks for list words one typo away. Words with more typos come only from saved words (`CandidateRanking.corrections(…)` allows two edits from four letters up) and from the system spell checker's guesses.
- With the beta off, swipe down must behave exactly as it does now.
- To decide in the spec: how many wrong letters to allow for each word length, how to rank these words against one-typo words and completions, and how to search the word lists fast enough within the extension's memory limit.
- Where to start: `CloseWords`, `CandidateRanking.corrections(…)` and `WordListCandidateProvider` for the guessing; `KeyboardSettings` and `SettingsView.typingSection` for the switch.
- Related: the typo costs above. Tuning them first gives the beta a better base to build on.

## Idea: the user's own corrections (needs thinking over)

The user saves a wrong spelling together with the right word (`teh` → `the`), so swipe down doesn't have to guess for mistakes they make often. A possible next step after the advanced autocorrection beta. An idea from 2026-12-29, not decided.

- First word to cover: Czech `dnesla` → `dneska`. Swipe down does find `dneska`, but only third: `dnesla` isn't in the list, so the skipped-space splits `dnes la` and `dne šla` go first (`CandidateRanking.corrections(…)`). Ranking splits against one-typo words by score might fix it without a saved pair.
- Should a saved pair always come first on swipe down? If so, it needs its own place ahead of everything `CandidateRanking.corrections(…)` returns.
- Where to add a pair: in the app only (simple, but the user has to leave what they are typing), or also from the keyboard after a correction (quicker, but needs a gesture or button, and saving from the extension needs Full Access).
- What if the wrong spelling is itself a real word (`form` → `from`)? Swipe down only acts when asked, so allowing it is less risky than it would be with automatic replacement.
- One right word per wrong spelling, or several? Per language, like the saved words, or shared?
- Could pairs be learned from what the user picks after swiping down, and offered for saving instead of typed in by hand?
- Where to start: `UserDictionaryStorage` and `AppGroupFileStorage` (saved words are plain strings per language, so pairs need a new file or format), `WordListView` for the screen, `WordListCandidateProvider.candidates(…)` for the lookup.

# Animation and UI

## Make the long press on "." quicker

Holding `.` to pick another mark (`?`, `!`, `,`) takes too long. These marks are typed often, so choosing one should feel nearly as quick as a tap.

- Requested 2026-12-29. Not started.
- Every key except delete waits the same 400 ms (`TouchThresholds.longPressDelay`, used by `TouchClassifier.holdDelay`). Delete already has its own delay there, so `.` can get a shorter one the same way.
- To decide: the delay for `.` (try about 200 ms on a device). Too short, and a slow tap opens the strip instead of typing a period.
- Other options: open the strip as soon as the finger slides off `.`, without waiting (needs care, because a swipe on the bottom row changes the suggestion), or change the order of `LayoutData.periodVariants` so `?` and `!` need the least sliding.

## Revisit where the long-press strip sits

On a device (2026-12-03) the long-press strip (diacritics, or the row of letters) showed much higher than expected. The strip's own code (`LongPressStripView`, `LongPressStrip`) didn't change; the tap popup now rises to the same height as the strip's selected tile.

- Suspect first: the popup height setting in the app (`KeyboardSettings.popupVerticalOffset`, the slider in `SettingsView`). It moves the strip, and since the pressed-key work it moves the tap popup too. Check its value on the device and retest at 0.
- Then check letters with diacritics (Czech `a`, `e`, `c`) and keys without them (the row strip) separately; they are placed differently (`LongPressStrip.variantTiles` sits over the top row, the row strip over its own row).
- Decide whether the tap popup should follow the slider at all; it was meant for the strip.

# Emoji

## Recent tab looks empty in the first visit

On the very first use the recent list is empty, so the panel opens on Smileys. If the user picks an emoji and then taps the Recent tab in the same visit, the grid is blank: new emoji only join the shown list when the panel closes (so the list never shifts under the finger). A blank grid with no explanation looks broken.

- Found in review, 2026-12-20. Not started.
- Options: a short empty-state message in the Recent tab (a String Catalog key), or hide the Recent tab while the shown list is empty.
- Where to start: `EmojiPanelView.emoji` (the `.recent` case shows `recent`), and `KeyboardViewModel.recentEmoji`, which catches up with `latestRecentEmoji` when the panel closes.
