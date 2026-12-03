# Swipe down splits a word with a missing space

Date: 2026-12-03. Size: small change.

## Intent

When typing fast, the space gets skipped (`dnesje`). Swiping down on that word should offer the two words (`dnes je`). Today swipe down offers nothing useful or a wrong spell-checker guess (`dneska`).

## Decided by the user

- Only in the swipe-down list (`CandidateProvider.candidates(for:after:language:)`), never in the bar while typing. Typing stays undisturbed; the user asks for the fix.
- Only a skipped space, nothing else: `dnesje` → `dnes je`, but `dnesxje` (a letter hit instead of the space) gets no split for now.

## Goals

- `dnesje` → `dnes je`.
- Missing accents in the halves come for free from the word list's accent-insensitive lookup: `mastoho` → `máš toho`.
- Typed capitalization is kept on the first word: `Dnesje` → `Dnes je`.

## Non-goals

- More than one missing space (`dnesjehezky` → three words). One split only.
- A letter typed instead of the space (`dnesxje`). Possible later: replace one letter from the row above the space bar (read from the layout) with a space.
- Splits in the bar, or in English-specific ways beyond what the same rule gives.

## Anti-goals

- A split must never replace the spell checker's good correction for a real misspelling with nonsense. Real words (`nebo` = `ne` + `bo`) don't get a split first.

## Approaches

1. **Split candidates from the bundled word list (chosen).** Try every split point; keep splits where both halves are words in the list (or the user's saved words). Cheap: a few binary-search lookups per split point, run only on a swipe.
2. Ask `UITextChecker` for multi-word guesses. Rejected: it rarely offers them for Czech, and its order can't be combined with the list's scores.
3. A dedicated segmentation model. Rejected: memory limit of the extension, far more work than one split needs.

## Design

- **Candidates:** for each position between two letters, insert a space there. No letters are added, removed or replaced.
- **Both halves must be known:** found in the word list or the user's saved words. Display form comes from the list (gives accents).
- **Score:** frequency(left) + frequency(right) + pairWeight × pairScore(left → right), same weights as `RankingTuning`. Keep the best 2 splits.
- **Place in the swipe list:** if the typed word is not a known word, the splits come first; if it is a known word, they come after all other candidates.
- **The existing rule that drops suggestions containing a space** stays for spell-checker guesses; splits are added after it.
- **Cycling must continue:** after `dnes je` replaces `dnesje`, the word at the cursor is `je`, so today the next swipe would start a new cycle on `je`. The next swipe down/up must keep cycling through the same list (and swipe up must be able to restore `dnesje`).

## Addition: one-typo words from the word list (2026-12-03)

Found on a device: in `mam se velmi dobre`, typing `dovre` and swiping down offered only the spell checker's `dovřel`, `dovřev`, `dovřenou`, `dovřeno`, not `dobře`. The word list knows `dobře` (frequency 75), but swipe down only asks it for words starting with the typed letters.

Decided by the user: on a swipe down, also look up list words exactly one typo away from the typed word: one wrong, missing or extra letter, or two swapped neighbours. Compared without accents and case, so `dovre` → `dobre` → `dobře`.

- Approaches considered: (A, chosen) any single-letter typo: ~300 exact lookups for a 5-letter word, well under 1 ms; (B) only neighbouring keys: misses dropped and doubled letters; (C) two typos: tens of thousands of lookups, too slow and noisy.
- Scored like everything else: frequency + pairWeight × pairScore(previous word → candidate), so `velmi` → `dobře` counts. A minimum frequency keeps rare words out; at most 3 are kept.
- Only for typed words of 3 letters or more (short words have too many neighbours).
- A word that only differs in accents from the typed one is not a typo; completions already cover it.
- Order in the swipe list: when the list has no word starting with the typed letters (`dovre`), the one-typo words come right after any splits and before everything else; otherwise (`dobr`, a known word) they come right after the completions.
- Swipe down only, like the splits.

## Left to the builder

- Where the split logic lives (a pure function in `KeyboardCore/Suggestions/` is the natural home, next to `CandidateRanking`) and how the cycle remembers the replaced range.
- Minimum length of each half (single-letter Czech words `a`, `v`, `s`, `k`, `o`, `u`, `i`, `z` are real and must be allowed).

No tests (user's choice).
