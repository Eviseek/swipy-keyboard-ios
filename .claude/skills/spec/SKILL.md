---
name: spec
description: Interview the user about a feature or fix and write the spec that /build works from.
disable-model-invocation: true
argument-hint: <idea or docs/todo.md item>
---

Write a spec for: $ARGUMENTS

1. Read what the idea touches: the matching `docs/todo.md` item, the code involved, and the `.claude/rules/` files that apply. Do this before asking anything, so you don't ask what the code already answers.
2. Interview the user until you could write the spec. Ask one question at a time, using AskUserQuestion with a recommended option first. Cover behaviour, edge cases, what's out of scope, and how we'll know it works (build, simulator screenshot, a check on a device).
3. Write `docs/specs/YYYY-MM-DD-<name>.md` with these sections:
   - **Goal**: one paragraph, from the user's side.
   - **Behaviour**: numbered requirements, each one checkable.
   - **Edge cases**: each paired with its expected result.
   - **Out of scope**
   - **Verification**: the commands to run and the steps to check on a device.
   - **Open questions**: keep this empty if you can. Anything left here blocks `/build`.
4. Show the user the path and a short summary. Once they approve, commit the spec on a new `feature/<name>` branch and tell them to run `/build <spec path>` in a fresh session (`/clear` first).
