# To do

Found while trying the first version on a device (2026-12-01). Not started.

## Tune the swipe-down typo costs

Swipe down now scores one-typo words as word frequency minus the cost of their kind of typo (`RankingTuning`: `neighborKeyCost`, `swappedLettersCost`, `missedLetterCost`, `extraNearLetterCost`, `extraLetterCost`, `farKeyCost`; neighbours come from `KeyNeighbors`). The values were picked on a handful of words with a probe against the bundled lists (2026-12-12), not on a device.

- Try them on a device and note words that come out wrong, with the word before them: the previous word's pair score (`RankingTuning.pairWeight`) can outweigh a typo cost (at a sentence start `He …` gets 36 points, so `hoe` → `how` only just wins).
- Known open case: `wat` gives `at` before `what` (the `w` counts as a finger brushing the key next to `a`). Decide whether that is acceptable.
- Accent-only fixes (`mas` → `máš`) still lead as a special case in `CandidateRanking.corrections(…)`. Costs alone can't replace it: `má` (87, an extra `s` next to `a`) still beats `máš` (53).
- `KeyNeighbors` merges the neighbours of all of a language's layouts (Czech QWERTY and QWERTZ differ in `y` and `z`). Pass the chosen layout in if that turns out to matter.
- Later, if needed: a small hand-made override list for cases the formula gets wrong, and learning from the suggestion the user picks after swiping down (needs saved data in the app group and Full Access).

# Animation and UI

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
