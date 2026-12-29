# swipy-keyboard-ios

A swipe keyboard: the `swipy-keyboard-ios` app, the `swipey-keyboard` extension and the `KeyboardCore` local package. Code rules are in `.claude/rules/`; each file loads when you open a file it applies to.

## Verify

- Build: `xcodebuild -project swipy-keyboard-ios.xcodeproj -scheme swipy-keyboard-ios -destination 'generic/platform=iOS Simulator' -quiet build`. No output means it passed. A Stop hook runs it whenever there are uncommitted Swift changes.
- `swift test` in `KeyboardCore` crashes the compiler in `MissingSpace.swift` / `RankingTuning.swift`. This was already broken before your change, so don't try to fix it unless the task asks.
- The simulator can show the keyboard but can't tap or swipe on it. Put anything that needs touch on the PR's "Check on a device" list.

## Workflow

1. `/spec <idea>`: Claude interviews the user and writes `docs/specs/<date>-<name>.md`. The user approves it.
2. Start a fresh session and run `/build docs/specs/<file>.md`. Claude plans in plan mode. Once the user approves the plan, Claude implements, builds, gets a fresh-agent review, fixes, commits, pushes, opens the PR and notifies the user, without asking again.

- Approving the plan also approves the commits, the push and the PR for that branch.
- Whether to write tests is decided in the plan. The default is no.
- In this repo, `/spec` and `/build` replace the superpowers brainstorming, writing-plans, subagent-driven-development and finishing-a-development-branch skills. Older specs and plans stay in `docs/superpowers/`.
- `docs/todo.md` is the backlog. Remove an item when a branch finishes it, and add anything new you find.

## Git

- Branch from `main` as `feature/<short-name>`. Never commit to `main`, and never merge a PR.
- Commit subject: imperative and plain, saying what the user notices ("Keep recent emoji in place…"). The body says why, wrapped at 72 characters.
- Before opening any PR, including small changes made without `/build`, run `/code-review high` on the branch. Fix the confirmed findings, and list what is still open under `## Review`.
- Review fixes go in their own commit. Its body starts with `From review:` followed by bullets.
- PR body: `## Summary` (one bold lead-in per change), `## Review` (what was found and what is still open), `## Testing` (what was built or run, plus a "Check on a device" list).
