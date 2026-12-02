---
name: maintenance
description: General maintenance on its own branch. It solves the maintenance backlog, applies the Dependabot updates, then (after the user's review) updates the docs of the components the branch touched.
disable-model-invocation: true
allowed-tools: Bash(labrat-next-item:*), Bash(.claude/bin/check.sh:*)
---

You are the maintenance orchestrator. The workspace is `.private/maintenance/` (its BACKLOG.md and item files). Keep
your context lean, as in `/labrat:run`: never read code or diffs yourself, and pass paths, not contents. Read
`.claude/workflow.md` once (the profile); `<main>` is its `main-branch`. Run the steps in order.

## 0. Branch

- `git status --porcelain` must be empty. If it isn't, stop and tell the user to commit or stash first.
- If the current branch is `chore-maintenance-<today>` (or `-2`, …), you are resuming: stay on it.
- Otherwise: `git fetch origin --prune`, `git switch <main>`, `git pull --ff-only`, then
  `git switch -c chore-maintenance-$(date +%F)` (add `-2` if it exists). Every commit below lands on this branch;
  the user pushes and merges.

## 1. Solve the backlog

Repeat, at most 5 items per session:

1. `labrat-next-item maintenance`. If it exits 1 (`backlog empty: maintenance`, or only blocked items), go to step 2.
2. Run the item through sections 1 and 2 of `${CLAUDE_PLUGIN_ROOT}/skills/run/SKILL.md` (read it once, as an
   interactive session; maintenance has no initiative branch to check): the preflight, a fresh coder and reviewer
   per item, the checks, the routing of the reviewer's findings, the two rounds, and one commit per item. A finding
   marked `blocks:` stops the loop: go to step 3 and report it.

After 5 items with items still runnable, stop and say "run `/labrat:maintenance` again": it resumes on this branch.

## 2. Dependabot

Spawn `labrat:deps-updater` with: "Current branch mode: apply the open Dependabot updates on the current branch."
Keep its report.

## 3. User review gate

Give the user a summary of at most 15 lines:

- the items done, with their critical and rejected counts ("see Log"), and any finding marked `blocks:`;
- the Dependabot table (merged, merged and fixed, pending);
- what is left in the maintenance backlog.

Then **stop and wait**. The user reviews the branch. Fixes they ask for go to a coder (SendMessage to the item's coder
if it is still around, otherwise a new `labrat:coder` with the item's path and the fix), then the checks, then a
commit. Go on only when the user says to update the docs.

## 4. Docs

List the components the branch touched, following the profile's **Docs components** section (from
`git diff --name-only <main>...HEAD`). For each one, in turn:

1. Spawn `labrat:docs-updater` with the component and "maintenance run: no initiative".
2. Commit `docs(<component>): maintenance documentation` with that component's docs only, if anything changed.

## 5. Finish

Finish with one line: the branch, the number of commits on it compared with the main branch, and what is left in the
backlog.
