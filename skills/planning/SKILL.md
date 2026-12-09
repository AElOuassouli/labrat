---
name: planning
description: Use in plan mode when planning work in a repository set up with labrat (it has .claude/workflow.md): how to research, settle unknowns, size backlog items, choose the closing items (including the optional science review), write the initiative folder once the plan is approved, save an unfinished plan as a draft, and resume a draft.
---

Plan mode is for discussing and designing the work with the user. Its output is an **initiative**: a folder in
`.private/initiatives/` holding the plan and its backlog items, listed in `.private/initiatives/INITIATIVES.md`.
Work not tied to a plan goes to `.private/maintenance/`. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`.

## Drafts

An initiative whose row in `INITIATIVES.md` is `draft` was saved unfinished: its `plan.md` has a `Status: draft` line
and an `## Open questions` section, and its items are provisional. Runs refuse it until it is finished here. When
planning starts, if a draft matches the request (or the user names one), say so and, unless the user wants a new
initiative, continue it: read its `plan.md`, its open questions and its items, and settle the questions with the
user. The plan file you write in plan mode is then the draft's plan, finished.

## Research

- Give searches to `labrat:explore` agents (Haiku, up to 3 in parallel for separate areas, each with a precise
  question). Read only the excerpts you need to decide. Don't launch a `Plan` agent unless the user asks for one.
- Settle unknowns while planning: investigations and measurements happen now and their results go in the plan.
  Items implement decisions; none is "find out whether…". Measurements and long waits happen while planning or
  become acceptance checks, never an item's work.

## The plan

The plan file (in the plans directory) is the design doc: write it freely, covering context, design, decisions and
trade-offs, then the acceptance checks, and end it with the list of backlog items it will produce.

- **Acceptance checks**: a section `## Acceptance checks` with the numbered checks the user runs before merging, to
  see that the initiative does what it is for. Write them from the user's side: what they do (run a scenario, use
  the UI or the CLI, call the API, stop a service and watch what happens) and what they should see. Cover the
  plan's goals end to end, not each item. Include the slow, disruptive or visual checks and the suites that CI does
  not run (the root CLAUDE.md's Tests section and `.github/workflows/` say which). Leave out anything the checks or
  CI already run: unit tests, `check.sh`, a single test, goldens, lint. Agree on them with the user: they are what
  "done" means for the initiative.

- **Items** follow the sizing rules of `${CLAUDE_PLUGIN_ROOT}/templates/private/TEMPLATE.md` (read them once). Check
  the draft list against them and propose merges or splits to the user before the plan is approved.
- An item that changes behaviour between components adds or updates its integration test, and its **Done when**
  includes the integration checks (the root CLAUDE.md's Tests section says how).
- Items run unattended (`/labrat:autorun`): each must be self-contained, and the **Depends on** links must be right,
  because a finding that blocks later items stops the run at the first item whose base is wrong.
- **Science review**: ask the user whether this initiative ends with a scientific review (the profile's
  `science-review` line in `.claude/workflow.md` is the default). Say yes when the work changes definitions,
  algorithms, models or claims; no for tooling, refactors or plumbing. Write the answer in the plan.
- **Branch**: propose the initiative's branch name, `<type>-<slug>` (`feat-…`, `fix-…`, following the profile's
  **Commits** section), and write it in the plan. Runs start on it: `labrat-branch` creates it from a clean main
  branch.

Every plan ends with closing items, in this order, each depending on all the items before it:

1. an **integration** item (`Kind: integration`): integration or system-level tests for the interactions and
   features the initiative's items left untested; the orchestrator then runs the profile's integration run once.
   Skip it only when the plan's own items already cover that, and say why in the plan;
2. one **docs-update** item (`Kind: docs-update`) naming the touched components that have a README; the run skips
   those whose docs did not drift;
3. a **technical-review** item (`Kind: technical-review`): the technical critic writes `review.md`, then the gate
   asks the user about its critical findings and follow-ups; appended work gets its own technical round;
4. if the plan says so, a **science-review** item (`Kind: science-review`): after the technical rounds, the
   scientific critic writes `science-review.md`, with its own gate.

## Saving a draft

When the user wants to stop planning before the plan is finished and keep the work, write the plan as it stands,
with a `Status: draft` line under its title and an `## Open questions` section (what is still to decide, and what
each answer would change), and exit plan mode with it, saying it will be saved as a draft. Once approved, do steps
1–3 below with the items written so far (provisional: say so in each item's first line), then add a `draft` row to
`INITIATIVES.md` with the proposed branch (or `—`), and stop: say it resumes in plan mode, and that runs refuse it
until then. Never set a draft to `planning` outside plan mode.

## Once the plan is approved

Do not implement it. For a resumed draft, first check each provisional item against the final plan and the sizing
rules: rewrite, merge, split, renumber or delete them, and rebuild BACKLOG.md's Open table; remove the plan's
`Status: draft` line and its `## Open questions` (settled answers belong in the plan's decisions). Then:

1. Create `.private/initiatives/<slug>/` (slug named after the content; never `done`, which holds the closed
   initiatives, nor the slug of one there), and move the plan there as `plan.md` (for a resumed draft, the folder
   exists: replace its `plan.md`).
2. Write the items following `${CLAUDE_PLUGIN_ROOT}/templates/private/TEMPLATE.md` as `NN-<component>-<slug>.md`,
   numbered from 01.
3. Write its `BACKLOG.md` from `${CLAUDE_PLUGIN_ROOT}/templates/private/BACKLOG.md`: the `Science review:` line, one
   **Open** row per item with status `todo`, its dependencies and a one-line summary, in the format of the template's
   example row.
4. Add a `planning` row to `INITIATIVES.md` with the branch, in the format of its example row (for a resumed draft,
   set its row to `planning` and its branch).
5. List the items and stop. Coding starts with `/labrat:autorun` (unattended, the gate in that session) or
   `/labrat:run` (one item per session).
