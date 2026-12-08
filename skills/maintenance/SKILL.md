---
name: maintenance
description: General maintenance on its own branch, run unattended by labrat-autorun. Checks that labrat is up to date, queues the Dependabot updates and a docs update after the maintenance backlog, and runs them all; the user reviews the finished branch.
disable-model-invocation: true
allowed-tools: Bash(labrat-version-check:*), Bash(labrat-branch:*), Bash(labrat-next-item:*), Bash(labrat-autorun:*)
---

You drive a maintenance run from this session, which stays small, as `/labrat:autorun` does: you never read code,
diffs or item bodies, only the maintenance BACKLOG.md, the state line and, at the end, the Logs of the closing items.
The workspace is `.private/maintenance/`. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`. Run the steps in order.

## 0. labrat's version

Run `labrat-version-check`. Exit 0: relay its line and go on. Exit 1 (`labrat vX installed, vY available`): ask one
question with its line and the changelog link (`https://github.com/AElOuassouli/labrat/blob/main/CHANGELOG.md`),
options **Update labrat to vY first (Recommended)** and **Continue on vX**. To update:

1. Do step 1 first: the update rewrites `.claude/settings.json`, a tracked file, so it lands on the maintenance branch.
2. Follow the README's upgrade steps. The scope is `project` when `.claude/settings.json` declares the `labrat`
   marketplace (`extraKnownMarketplaces`), else the personal install (no `--scope`):
   `claude plugin marketplace add AElOuassouli/labrat@vY [--scope project]`, then
   `claude plugin update labrat@labrat [--scope project]`. If either fails, relay its error and stop.
3. If `git status --porcelain` shows changes (the settings' `ref`), commit them: `chore: labrat vY`.
4. Stop with: "labrat vY is installed. Restart Claude Code here (plugins load at session start: this session still
   runs vX), run `/labrat:init check`, then `/labrat:maintenance` again: it resumes on this branch."

## 1. Branch

`git status --porcelain` must be empty; if it isn't, stop and tell the user to commit or stash first. Then run
`labrat-branch maintenance`. Exit 0: it is on a `chore-maintenance-<date>` branch (it may have created it from an
updated main branch); relay its line. Exit 1: relay its line and stop (switch to the main branch, or to the
maintenance branch to resume). Every commit of the run lands on this branch; the user pushes and merges.

## 2. Queue the closing items

Read `.private/maintenance/BACKLOG.md`. Unless its **Open** table already has a `deps` and a `docs-update` item (a
run being resumed), add them, numbered next (counting the files in `done/` too), following
`${CLAUDE_PLUGIN_ROOT}/templates/private/TEMPLATE.md`, with `todo` rows:

- `NN-repo-deps.md`, `Kind: deps`, body "Apply the open Dependabot updates on the maintenance branch.", depending on
  every other open item;
- `NN-repo-docs-update.md`, `Kind: docs-update`, body "The components the branch touched.", depending on the deps
  item.

## 3. Run

Follow sections 1.2, 1.3 and 2 of `${CLAUDE_PLUGIN_ROOT}/skills/autorun/SKILL.md` with the argument `maintenance`:
`labrat-autorun maintenance` in the background, one line to the user, then end your turn until it exits. There is
no gate for maintenance. When it exits:

- `empty` (the backlog is done): section 4.
- `blocked`: an item's finding blocks the items after it. Relay the item and the finding in two lines; the user
  edits the backlog or the items, then runs `/labrat:maintenance` again (it resumes).
- `env`, or anything else: as the autorun skill says.

## 4. Finish

Give the user at most 15 lines:

- the branch, and the number of commits on it compared with the main branch;
- the items done, with their critical and rejected counts ("see Log");
- the Dependabot table from the deps item's Log (merged, merged and fixed, pending, skipped);
- the docs updated, and what is left in the backlog (items that were blocked or never runnable).

Then: "review the branch, push it and merge it; then `/labrat:close maintenance` archives the done items". Fixes the
user asks for before merging: add them as items (or run them with `/labrat:run maintenance NN`).
