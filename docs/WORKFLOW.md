# The labrat workflow

How a repository set up with labrat is worked on. The aim is good code across components that talk to each other,
reviewed technically and scientifically, with the user's attention spent on decisions rather than on driving
sessions, and with each agent's context kept small.

## The loop

1. **Plan** in plan mode (the `labrat:planning` skill): a design doc, then an **initiative** in
   `.private/initiatives/<slug>/` (plan, backlog, items).
2. **Run** the items: `/labrat:autorun` runs them unattended, a fresh headless session per item. Each item goes
   through a coder, a tester and a reviewer, with two automatic review rounds, and ends in a commit. There is no
   gate per item. The run stops early only on a **blocking** finding or an environment failure.
3. **Close**: the last items are the integration tests, a docs update per touched component, the **technical
   review** and, if the plan says so, the **science review**. Each review opens a **gate** in your session, where you
   decide its findings. Appended work runs again (with its own docs updates and technical round).
4. **You** run the manual test steps of the review, then push, open the PR and merge yourself. Then move the
   initiative's row to `INITIATIVES_DONE.md` as `merged` or `dropped` (or ask Claude to).

**Maintenance** runs separately: `/labrat:maintenance` on a branch of its own.

## Setting up a repository: `/labrat:init`

| Mode | When | What it does |
|---|---|---|
| new | No labrat config | Surveys the components, docs and infrastructure; asks about the scientific domains, the science review default, the critical criteria, the rule sets; writes the profile, the CLAUDE.md files, the settings, `check.sh` and the `.private/` skeleton |
| adapt | An older copy of this workflow in `.claude/` | Moves what is specific to the repository into the profile and `-local` rule files, moves the copies to `.private/attic/`, renames the commands in CLAUDE.md files, converts the open initiatives |
| check | After a labrat upgrade | Reports profile fields, rules, scripts and settings that are missing or stale |

## The profile: `.claude/workflow.md`

Everything labrat needs to know about one repository, read by the skills and agents by path:

- header lines: `profile` (format version), `main-branch`, `rules` (the shared rule sets to sync),
  `science-review` (the default for new plans);
- sections: **Components**, **Preflight**, **Integration run**, **Critical criteria**, **Blocking criteria**,
  **Environment failures**, **Docs**, **Commits**, **Docs components**.

The rest of the repository's knowledge stays where it was: the root CLAUDE.md (basics, **Tests**: what agents may
run), each component's CLAUDE.md (README pointer, **Docs**, **Domain**: the field, the definitions that matter,
where bugs hide, the literature), and `.claude/rules/`.

## Initiatives

- **Manifest**: `.private/initiatives/INITIATIVES.md`, one row per initiative with its status, branch and goal:
  `planning` → `running` → (`blocked` →) `gate` → `running` … → `review`. At most one initiative is `running`,
  `blocked` or `gate`. Merged or dropped rows move to `INITIATIVES_DONE.md`. Its **To plan** table holds the next
  steps you chose to keep.
- **Folder** `initiatives/<slug>/`: `plan.md`, `BACKLOG.md` (the `Science review:` line, **Open** and **Done**
  tables: status, dependencies, one-line summaries; runs read only this to pick), the items `NN-<component>-<slug>.md`
  (they stay there when done), and the review files: `review.md`, `review-N.md` for later technical rounds,
  `science-review.md`.
- **Item** (`templates/private/TEMPLATE.md`): **Kind** (`feature`, `sweep`, `integration`, `docs-update`,
  `technical-review`, `science-review`), **Touches**, a self-contained body, a **Done when** line, and a **Log**
  filled by the run (Done, Left over, Deviations, Critical, Blocking, Rejected).
- **Sizing**: one coherent change with its tests and docs, about 45 minutes of agent work; a vertical slice is one
  item. No docs-only or one-liner items: fold them in, or group them into a sweep. Split only for two independent
  Done when lines. Unknowns and measurements are settled while planning.

## Running: `/labrat:autorun` and `/labrat:run`

| Command | Effect |
|---|---|
| `/labrat:autorun [initiative]` | Starts `labrat-autorun` in the background and idles. At the stop it runs the gate here (or explains the stop), then restarts the driver if the initiative is running again |
| `/labrat:run [initiative] [NN]` | One item in this session (the next one, or the one named); at a review item, the gate follows in the same session |
| `/labrat:run maintenance NN` | One maintenance item |

`labrat-autorun` runs `claude -p "/labrat:run --auto <initiative> <NN>"` per item, in `auto` permission mode with no
prompts (anything that would ask is refused; the repository's deny rules apply). Each session writes one line to
`.private/autorun.state`, and the driver goes on only after `committed`. It stops at a gate, a blocking finding, an
environment failure, an item that comes back, or a cap (`LABRAT_MAX_ITEMS`, default 20 sessions;
`LABRAT_MAX_BUDGET_USD` per session). Logs: `.private/logs/` (one JSON per session, with its id for
`claude --resume`, and `autorun.log`). The headless sessions don't notify; the driver notifies once, when it stops.

What happens for a normal item:

1. The orchestrator reads the profile, BACKLOG.md and the item, never the code. It sets the row to `doing`, and
   warns if the branch is not the initiative's.
2. **Preflight**, as the profile says (for example starting a dev stack).
3. `labrat:coder` (Opus) implements the item, writes its tests, and keeps the docs correct.
4. `labrat:tester` (Haiku) runs the unit tests, plus the other tests the item names, and reports.
5. `labrat:reviewer` (Opus, read-only) reviews the diff: correctness and alignment, then testing.
6. **Triage**: each finding becomes one of four classes.
   - **fix**: it goes to the same coder, then to the tester again.
   - **critical**: a design choice; a contradiction of the plan or the conventions; or one of the profile's critical
     criteria. Logged for the gate, not fixed.
   - **blocking**: going on would build on a wrong base (a false premise, a dropped approach, a critical finding a
     later item depends on, or the profile's blocking criteria). Logged; the run stops after the commit and the
     initiative is `blocked`.
   - **reject**: logged with its reason.
7. **Round 2**, only if there were fixes: the same reviewer checks them. Whatever is still unfixed becomes critical.
8. The Log is filled in, small left-overs are folded into open items, the row moves to **Done**, and the item is
   committed (never pushed).

## Gates: `/labrat:gate`

A gate asks you, with question dialogs, about one review file:

- **Technical gate** (after each technical round): each critical finding `C` with the critic's options; then the
  left-overs `L`, all at once ("accept the proposed destinations?") or one by one (append, maintenance, to plan,
  drop).
- **Science gate** (after the optional science review): each scientific finding `S` with the critic's options.
- **Final gate**: the gate that appends nothing, with no science review pending. It also asks about the next steps
  `N` (to plan, maintenance, ignore), once, from the latest review file, which carries the complete list. Each
  element appears in one list only.
- **Blocked run**: continue, append a fix item first, or pause.

Appended elements become items numbered next (grouped per component), followed by a docs update per touched
component and a technical round limited to the commits since the gate (`review-N.md`). Work appended from a science
gate gets a technical round, never a second science round.

## Maintenance: `/labrat:maintenance`

The workspace is `.private/maintenance/BACKLOG.md` and its items, from review elements you sent there, or from you.
It needs a clean tree and then: creates `chore-maintenance-<date>` from an updated main branch (or resumes today's),
solves up to 5 runnable items as `/labrat:run` does, runs `labrat:deps-updater` on the same branch, **stops for your
review**, then runs the docs updates after your go. You push and merge.

## Occasional commands

| Command | When | Result |
|---|---|---|
| `/labrat:docs-update <component>` | Outside an initiative, when a README drifted | The docs updated and left uncommitted for you to review |
| `/labrat:science-review <component> [topic]` | For ideas or a critique of a component | `.private/notes/science-review-<date>[-<topic>].md`, then a gate for its next steps |
| `/labrat:deps [filter]` | When Dependabot PRs pile up, outside maintenance (clean tree) | Branch `chore-deps-<date>`: updates merged one at a time, breakages fixed, the rest reported as pending. Never pushed |

## Agents

The agents are generic: what is specific to a repository lives in its profile, its CLAUDE.md files and
`.claude/rules/`, which the agents read.

| Agent | Model | Role |
|---|---|---|
| `labrat:explore` | Haiku | Read-only search for planning, report of at most 15 lines |
| `labrat:coder` | Opus | Implements one item, code and tests |
| `labrat:tester` | Haiku | Runs the tests and reports; edits nothing |
| `labrat:reviewer` | Opus | Read-only review of the diff: correctness and alignment, then testing |
| `labrat:docs-updater` | Opus | Docs correct and readable, once per component per initiative or maintenance run |
| `labrat:technical-critic` | Sonnet | The technical review file: `C`, `L`, `N` elements, manual test steps, critique |
| `labrat:scientific-critic` | Opus | The science review file (`S`, `N`), or a component note for `/labrat:science-review` |
| `labrat:deps-updater` | Sonnet | Dependabot updates on a new branch, or on the current one for maintenance |

## Scripts and hooks

On the PATH of Claude Code's Bash tool while the plugin is enabled:

- `labrat-next-item [initiative | maintenance] [NN | path]` picks the item for a run. An initiative at `gate` or
  `blocked` holds the queue.
- `labrat-autorun [initiative]` is the unattended driver.
- `labrat-docs-facts <component>` lists mechanical documentation facts for the docs-updater; a repository adds its
  own with an executable `.claude/bin/docs-facts-extra`.
- `labrat-sync-rules [--verbose]` copies the profile's rule sets into `.claude/rules/labrat/`.

Hooks: `SessionStart` syncs the rules; `UserPromptSubmit` names run, gate and maintenance sessions; `Stop`,
`Notification` and `PreToolUse` (questions, plan approval) send a desktop notification on macOS (silent in the
headless sessions).

The repository keeps `.claude/bin/check.sh` (its checks, one line per step, the last 40 lines of each failure, one
check at a time through a lock in `.git/`) and anything its preflight needs.

## What keeps the context small

- Orchestrators read backlogs, items and Logs, never code. Agents get paths, never pasted content, and return short
  reports. Fix loops and round 2 resume the same agents. Checks run once per round, by the tester.
- Every item runs in a fresh session; the session that drives `/labrat:autorun` holds only state lines and gates.
- Component CLAUDE.md files point to the README instead of importing it; rules load only for matching files.
- Searches run on Haiku. There is no Plan agent by default.
- The science review runs only when the plan asks for it.

## Layout of `.private/`

```text
.private/
  plans/                 # plan-mode drafts; an approved plan moves into its initiative
  initiatives/
    INITIATIVES.md       # manifest of open initiatives and the To plan table
    INITIATIVES_DONE.md  # merged or dropped initiatives
    <slug>/
      plan.md
      BACKLOG.md         # Science review line, Open / Done tables
      NN-<component>-<slug>.md
      review.md, review-N.md, science-review.md
  maintenance/
    BACKLOG.md
    NN-<component>-<slug>.md
  notes/                 # science reviews of components, other notes
  logs/                  # autorun session logs and autorun.log
  autorun.state          # the last run's state line
  attic/                 # files replaced by /labrat:init
```
