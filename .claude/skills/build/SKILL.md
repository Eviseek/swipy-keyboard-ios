---
name: build
description: Build an approved spec end to end - plan, implement, review with a fresh agent, fix, commit, open the PR and notify the user.
disable-model-invocation: true
argument-hint: <docs/specs/...md>
---

Build the spec at: $ARGUMENTS

The user takes part only in step 1. After they approve the plan, keep going to the PR. Stop and ask only if:
- the spec turns out wrong or contradicts the code,
- the build still fails after three different attempts, or
- the next step would destroy something (deleting user data, a force push, touching `main`).

## 1. Plan (plan mode)

Enter plan mode. Read the spec and the code and rules it touches. Then propose:
- the files to change and what changes in each,
- how each requirement will be verified,
- whether to write tests (default: no; KeyboardCore tests don't compile right now, see CLAUDE.md),
- the commits you expect to make.

Exiting plan mode with the user's approval is the go-ahead for everything below, including commits, the push and the PR.

## 2. Implement (this session)

- Work on the spec's `feature/` branch. If it doesn't exist, create it from `main`.
- Implement it yourself, in this session. Don't hand the implementation to a subagent: that doesn't improve the result, and you'd lose context. Use an Explore subagent only for broad searches whose raw output you won't need again.
- Build after each meaningful step. When everything is in and the build passes, commit (see Git in CLAUDE.md).

## 3. Review (fresh agents, in parallel)

Write `git diff main...HEAD` to a file in the scratchpad directory. Then, in one message, start:
- the `spec-reviewer` agent, with the spec path and the diff file path, which checks the change against the spec;
- `/code-review high`, which checks for bugs and broken `.claude/rules` in the branch diff.

## 4. Fix (this session)

- Check each finding against the code before acting on it. Reviewers are sometimes wrong. Fix the confirmed ones, and write down why you rejected the others.
- Build, then make a separate commit whose body starts with `From review:`.
- If the fixes changed the logic (more than renames and small edits), run one more `spec-reviewer` pass on the new diff. Stop after two review rounds. Anything still open goes into the PR's `## Review` section.

## 5. Ship

1. Run the build one last time and read its output. Don't claim it passes without that evidence.
2. Update `docs/todo.md`: remove the finished item and add new findings. Commit.
3. `git push -u origin HEAD`, then `gh pr create` with the PR body format from CLAUDE.md.
4. Notify the user: send a PushNotification with the PR title and link. End your reply with the link, what was reviewed and fixed, and the "Check on a device" list.
