---
name: planning
description: Use in plan mode when planning work in a repository set up with labrat (it has .claude/workflow.md): how to research, settle unknowns, size backlog items, choose the closing items (including the optional science review), and write the initiative folder once the plan is approved.
---

Plan mode is for discussing and designing the work with the user. Its output is an **initiative**: a folder in
`.private/initiatives/` holding the plan and its backlog items, listed in `.private/initiatives/INITIATIVES.md`.
Work not tied to a plan goes to `.private/maintenance/`. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`.

## Research

- Give searches to `labrat:explore` agents (Haiku, up to 3 in parallel for separate areas, each with a precise
  question). Read only the excerpts you need to decide. Don't launch a `Plan` agent unless the user asks for one.
- Settle unknowns while planning: investigations and measurements happen now and their results go in the plan.
  Items implement decisions; none is "find out whether…". Measurements and long waits happen while planning or
  become manual test steps, never an item's work.

## The plan

The plan file (in the plans directory) is the design doc: write it freely, covering context, design, decisions and
trade-offs, and end it with the list of backlog items it will produce.

- **Item workload**: about 45 min of agent work, one coherent change with its tests and docs. A vertical slice
  (UI → API → storage) is one item, however many files it touches. No item for a docs-only fix or a one-liner: fold
  it into the item that causes it, or group small fixes of one component into a sweep item. Split only an item with
  two independent **Done when** lines. Check the draft list against this and propose merges or splits to the user
  before the plan is approved.
- An item that changes behaviour between components adds or updates its integration test, and its **Done when**
  includes the integration checks (the root CLAUDE.md's Tests section says how).
- Items run unattended (`/labrat:autorun`): each must be self-contained, and the **Depends on** links must be right,
  because a blocking finding stops the run at the first item whose base is wrong.
- **Science review**: ask the user whether this initiative ends with a scientific review (the profile's
  `science-review` line in `.claude/workflow.md` is the default). Say yes when the work changes definitions,
  algorithms, models or claims; no for tooling, refactors or plumbing. Write the answer in the plan.

Every plan ends with closing items, in this order, each depending on all the items before it:

1. an **integration** item (`Kind: integration`): integration or system-level tests for the interactions and
   features the initiative's items left untested; the orchestrator then runs the profile's integration run once.
   Skip it only when the plan's own items already cover that, and say why in the plan;
2. a **docs-update** item per touched component that has a README (`Kind: docs-update`);
3. a **technical-review** item (`Kind: technical-review`): the technical critic writes `review.md`, then the gate
   asks the user about its critical findings and left-overs; appended work gets its own technical round;
4. if the plan says so, a **science-review** item (`Kind: science-review`): after the technical rounds, the
   scientific critic writes `science-review.md`, with its own gate. The next steps of all reviews are decided once,
   at the final gate.

## Once the plan is approved

Do not implement it. Then:

1. Create `.private/initiatives/<slug>/` (slug named after the content), and move the plan there as `plan.md`.
2. Write the items following `${CLAUDE_PLUGIN_ROOT}/templates/private/TEMPLATE.md` as `NN-<component>-<slug>.md`,
   numbered from 01.
3. Write its `BACKLOG.md` from `${CLAUDE_PLUGIN_ROOT}/templates/private/BACKLOG.md`: the `Science review:` line, one
   **Open** row per item with status `todo`, its dependencies and a one-line summary.
4. Add a `planning` row to `INITIATIVES.md` with the branch.
5. List the items and stop. Coding starts with `/labrat:autorun` (unattended, the gate in that session) or
   `/labrat:run` (one item per session).
