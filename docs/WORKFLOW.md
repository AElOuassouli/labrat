# The labrat workflow

How a repository set up with labrat is worked on. The aim is good code across components that talk to each other,
reviewed technically and scientifically, with the user's attention spent on decisions rather than on driving
sessions, and with each agent's context kept small.

## The loop

1. **Plan** in plan mode (the `labrat:planning` skill): a design doc with its **acceptance checks** (what you will
   run before merging, from your side), then an **initiative** in `.private/initiatives/<slug>/` (plan, backlog,
   items) with its branch name.
2. **Run** the items: `/labrat:autorun` runs them unattended, a fresh headless session per item, on the initiative's
   branch. Each item goes through a coder and a reviewer, with two automatic review rounds, and ends in a commit.
   There is no gate per item. The run stops early only on a finding that **blocks** later items, or an environment
   failure.
3. **Close**: the last items are the integration tests, one docs update, the **technical review** and, if the plan
   says so, the **science review**. Each review opens a **gate** in your session, where you decide its findings.
   Appended work runs again (with its own docs update and technical round).
4. **You** run the acceptance checks (the plan's, with the changes the reviews wrote), then push, open the PR and
   merge yourself. Then `/labrat:close` (or tell Claude it is merged): it checks the merge, deletes the local branch
   and archives the initiative in `initiatives/done/`.

**Maintenance** runs separately, unattended too: `/labrat:maintenance` on a branch of its own, closed the same way.

## Setting up a repository: `/labrat:init`

| Mode | When | What it does |
|---|---|---|
| new | No labrat config | Surveys the components, docs and infrastructure; asks about the scientific domains, the science review default, the critical criteria, the rule sets; writes the profile, the CLAUDE.md files, the settings, `check.sh` and the `.private/` skeleton |
| check | After a labrat upgrade | Reports profile fields, rules, scripts and settings that are missing or stale, and converts the files an older labrat wrote to the current formats |

`/labrat:migrate` handles a repository with an older, copied version of this workflow in `.claude/`: it moves what is
specific to the repository into the profile and `-local` rule files, moves the copies to `.private/attic/`, renames
the commands in CLAUDE.md files, and converts the open initiatives.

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
  (`draft` →) `planning` → `running` → (`blocked` →) `gate` → `running` … → `review`, then closed by
  `/labrat:close`: the row goes and the folder moves to `initiatives/done/`. A `draft` is a plan saved unfinished
  from plan mode, with provisional items: runs refuse it (`labrat-next-item`, `labrat-branch`) until plan mode
  finishes it and makes it `planning`; closed, it is dropped. At most one initiative is `running`, `blocked` or `gate`. Its **To plan** table holds the follow-ups
  you sent to a future initiative.
- **Folder** `initiatives/<slug>/`: `plan.md`, `BACKLOG.md` (the `Science review:` line, **Open** and **Done**
  tables: status, dependencies, one-line summaries; runs read only this to pick), the items `NN-<component>-<slug>.md`
  (they stay there when done), and the review files: `review.md`, `review-N.md` for later technical rounds,
  `science-review.md`.
- **Tables**: cells may be plain or links; each template shows its row format in a comment.
- **Item** (`templates/private/TEMPLATE.md`): **Kind** (`feature`, `sweep`, `integration`, `docs-update`,
  `technical-review`, `science-review`, and `deps` in maintenance), **Touches**, a self-contained body, a **Done when** line, and a **Log**
  filled by the run (Done, Left over, Deviations, Critical, Rejected).
- **Sizing**: the template holds the rules (about 45 minutes of agent work, one coherent change with its tests and
  docs); planning, runs and gates refer to it.

## Running: `/labrat:autorun` and `/labrat:run`

| Command | Effect |
|---|---|
| `/labrat:autorun [initiative]` | Checks the branch (asking you if needed), starts `labrat-autorun` in the background and idles. At the stop it runs the gate here (or explains the stop), then restarts the driver if the initiative is running again |
| `/labrat:run [initiative] [NN]` | One item in this session (the next one, or the one named); at a review item, the gate follows in the same session |
| `/labrat:run maintenance NN` | One maintenance item |

`labrat-autorun` runs `claude -p "/labrat:run --auto <initiative> <NN>"` per item, in `auto` permission mode with no
prompts (anything that would ask is refused; the repository's deny rules apply), with the allow rules of labrat's
settings template except those that move between branches. The sessions start lean: no MCP server
(`--strict-mcp-config`), only the built-in tools labrat uses (`--tools`, which also caps the agents' tools), and,
when the repository's `.claude/settings.json` enables labrat, none of your user settings or the plugins they enable
(`--setting-sources project,local`); `LABRAT_LEAN=0` turns this off. Each session writes one line to
`.private/autorun.state`, and the driver goes on only after `committed`. It stops at a gate, a blocked run, an
environment failure (a wrong branch included), an item that comes back, or a cap. Its settings (`LABRAT_MODEL`,
`LABRAT_MAX_BUDGET_USD`, `LABRAT_MAX_ITEMS`…) are in the README. Logs: `.private/logs/` (one JSON per session, with
its id for `claude --resume`, and `autorun.log`). Usage: `.private/usage.csv`, one row per item session (when it
finished, the folder, the item, the session id, its duration in seconds and cost, resumes included, the resumes, and
the state it ended with); it outlives the logs, which `/labrat:close` deletes. The headless sessions don't notify; the driver does, after each
committed item (the commit's subject, the session's duration and cost, its critical findings, its resumes; with
`terminal-notifier`, a click opens the item's session in VS Code) and when it stops. `LABRAT_NOTIFY_ITEMS=0` keeps
only the one at the stop.

A headless session ends with its orchestrator's turn, so the driver guards how sessions end. It sets the item's row
to `doing` before the session starts. It runs the sessions with background tasks off
(`CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`): an Agent call or a SendMessage returns the agent's report, so the
orchestrator never ends its turn to wait for one. A session that still ends without a state is resumed
(`claude --resume`, logged as `resume` in `autorun.log`) with a prompt to finish the item, up to `LABRAT_MAX_RESUMES`
times within the item's budget; the item's cost and notification count the resumes. A session still running
`LABRAT_EXIT_GRACE` seconds after writing its state is stopped (the state stands), and one with no transcript write for
`LABRAT_IDLE_TIMEOUT` seconds is stopped and resumed. The driver detaches itself (a new process session), so closing
the editor or terminal that started it doesn't stop it mid-item; `kill $(cat .private/autorun.lock/pid)` does. On
macOS it keeps the Mac awake while it runs (`caffeinate -i -w <its pid>`, `LABRAT_CAFFEINATE`), and only then: the Mac
may sleep again as soon as the run stops for you.

**The branch**: `labrat-branch` reads the initiative's branch from its row. On it, nothing happens. On the main
branch with a clean tree, it switches to the branch, or creates it (after pulling the main branch when it has an
upstream). Anything else needs you: `/labrat:run` and `/labrat:autorun` ask (switch, create here, run here, stop);
an unattended session stops with an environment failure instead.

What happens for a normal item:

1. The orchestrator reads the profile, BACKLOG.md and the item, never the code. It checks the branch and sets the
   row to `doing`.
2. **Preflight**, as the profile says (for example starting a dev stack).
3. `labrat:coder` (Opus) implements the item, writes its tests, keeps the docs correct, and runs `check.sh` before
   reporting.
4. The orchestrator runs `check.sh` (and the tests the item's **Done when** names). A failure goes back to the coder.
5. `labrat:reviewer` (Opus, read-only) reviews the diff (correctness and alignment, then testing) and **classifies**
   each finding, since it has read the code:
   - **fix**: clear and within the item; it goes to the same coder, then the checks run again.
   - **critical**: a design choice; a contradiction of the plan or the conventions; or one of the profile's critical
     criteria. Logged for the gate, not fixed.
   - **critical, `blocks: NN`**: going on would build on a wrong base (a later item depends on it, or the profile's
     blocking criteria). Logged; the run stops after the commit and the initiative is `blocked`.
6. The orchestrator routes the findings as tagged. It rejects only a finding outside the item's scope, with its
   reason, and may escalate a fix to critical, never the reverse.
7. **Round 2**, only if there were fixes: the same reviewer checks them. Whatever is still unfixed becomes critical.
   The fix passes and round 2 resume the same agents: they already hold the item and the code.
8. The Log is filled in, small left-overs are folded into open items, the row moves to **Done** (with the time it
   finished, and the cost of its session, which `labrat-autorun` fills in; `—` for an interactive run), and the item is
   committed (tracked changes plus the files the coder created; never pushed). Only the orchestrator commits: a hook
   refuses git state changes from the agents, and the run undoes any commit that moved HEAD during an agent's pass.

The **docs-update** item runs the docs-updater for each component it names whose docs drifted (`labrat-docs-facts`
says which), then the checks, and commits each component's docs.

## Gates: `/labrat:gate`

A gate asks you, with question dialogs, about one review file:

- **Technical gate** (after each technical round): each critical finding `C` with the critic's options; then the
  follow-ups `F`, all at once ("accept the proposed destinations?") or one by one (append, maintenance, to plan,
  drop).
- **Science gate** (after the optional science review): each scientific finding `S` with the critic's options, then
  its follow-ups `F`.
- **Blocked run**: continue, append a fix item first, or pause.

Each gate settles all of its elements. When a gate appends nothing and no science review is pending, the initiative
moves to `review`.

Appended elements become items numbered next (grouped per component), followed by one docs update and a technical
round limited to the commits since the gate (`review-N.md`). Work appended from a science gate gets a technical
round, never a second science round.

## Maintenance: `/labrat:maintenance`

The workspace is `.private/maintenance/BACKLOG.md` and its items, from review follow-ups you sent there, or from you.
It runs like an initiative, unattended:

1. **Version**: `labrat-version-check` compares the installed labrat with the latest release tag. If a newer one is
   out, it asks whether to update first: the update is committed on the maintenance branch, then you restart Claude
   Code, run `/labrat:init check` and `/labrat:maintenance` again.
2. **Branch**: with a clean tree, `labrat-branch maintenance` creates `chore-maintenance-<date>` from an updated main
   branch (or stays on the one you are on, to resume).
3. **Closing items**: it queues a `deps` item (the Dependabot updates, by `labrat:deps-updater` on this branch) after
   the open items, and a `docs-update` item after it.
4. **Run**: `labrat-autorun maintenance` runs them all, one headless session per item, as for an initiative. There
   is no gate: a blocked item stops the run, and you edit the backlog.
5. At the end, a summary (items, the Dependabot table, docs, what is left). You review, push and merge, then
   `/labrat:close maintenance` moves the done items' files to `maintenance/done/` and removes their rows.

## Closing: `/labrat:close [initiative | maintenance]`

After you merge (or drop) the branch. With a clean tree, `labrat-close` fetches, switches to the main branch and
pulls it, then checks the merge: the branch's commits are on the main branch, or `gh` finds its pull request merged
(a squash or rebase merge). If neither does, you confirm (merged, or dropped). Then:

- the local branch is deleted with `git branch -d`, never `-D`: a branch git does not see as merged stays, and you
  delete it yourself;
- an initiative's row leaves `INITIATIVES.md`, its BACKLOG.md gets `Closed: merged|dropped <date>`, and its folder
  moves to `initiatives/done/`; for maintenance, the Done rows' item files move to `maintenance/done/` and the rows
  go (numbering and dependencies count `done/`);
- the folder's session logs are deleted (and its lines in `autorun.log`); `usage.csv` keeps the statistics, and it
  prints the totals. The session transcripts stay where Claude Code keeps them.

## Occasional commands

| Command | When | Result |
|---|---|---|
| `/labrat:docs-update <component>` | Outside an initiative, when a README drifted | The docs updated and left uncommitted for you to review |
| `/labrat:science-review <component> [topic]` | For ideas or a critique of a component | `.private/notes/science-review-<date>[-<topic>].md`, then a gate for its follow-ups |
| `/labrat:deps [filter]` | When Dependabot PRs pile up, outside maintenance (clean tree) | Branch `chore-deps-<date>`: updates merged one at a time, breakages fixed, the rest reported as pending. Never pushed |

## Agents

The agents are generic: what is specific to a repository lives in its profile, its CLAUDE.md files and
`.claude/rules/`, which the agents read.

| Agent | Model | Role |
|---|---|---|
| `labrat:explore` | Haiku | Read-only search for planning, report of at most 15 lines |
| `labrat:coder` | Opus | Implements one item, code and tests, and runs the checks before reporting |
| `labrat:reviewer` | Opus | Read-only review of the diff, and the classification of its findings |
| `labrat:docs-updater` | Opus | Docs correct and readable, once per component per initiative or maintenance run |
| `labrat:technical-critic` | Opus | The technical review file: `C`, `F`, changes to the acceptance checks, critique |
| `labrat:scientific-critic` | Opus | The science review file (`S`, `F`), or a component note for `/labrat:science-review` |
| `labrat:deps-updater` | Sonnet | Dependabot updates on a new branch, or on the current one for maintenance |

## Scripts and hooks

On the PATH of Claude Code's Bash tool while the plugin is enabled:

- `labrat-next-item [initiative | maintenance] [NN | path]` picks the item for a run. An initiative at `gate` or
  `blocked` holds the queue.
- `labrat-branch [initiative | maintenance]` puts the repository on the initiative's branch (or a
  `chore-maintenance-<date>` branch), or says why it cannot.
- `labrat-autorun [initiative | maintenance]` is the unattended driver.
- `labrat-close <initiative | maintenance> [--confirmed] [--dropped]` closes a merged (or dropped) branch.
- `labrat-version-check` says whether a newer labrat is released.
- `labrat-docs-facts <component>` lists mechanical documentation facts for the docs-updater; a repository adds its
  own with an executable `.claude/bin/docs-facts-extra`.
- `labrat-sync-rules [--verbose]` copies the profile's rule sets into `.claude/rules/labrat/`.

Hooks: `PreToolUse` on Bash (`labrat-guard-git`) refuses git state changes (commit, push, reset, checkout, stash…)
from labrat's agents, deps-updater excepted, so only the orchestrator commits; `SessionStart` syncs the rules; `UserPromptSubmit` names run, gate and maintenance sessions; `Stop`,
`Notification` and `PreToolUse` (questions, plan approval) send a desktop notification on macOS, only in
repositories set up with labrat (silent in the headless sessions, and everywhere with `LABRAT_NOTIFY=0`). Their
title is "Labrat 🐀 (<repository folder>)"; with `terminal-notifier`, a repository's `.claude/labrat-icon.png`, if
there is one, shows on the right of them, to tell projects apart.

The repository keeps `.claude/bin/check.sh` (its checks, one line per step, the last 40 lines of each failure, one
check at a time through a lock in `.git/`) and anything its preflight needs.

## What keeps the context small

- Orchestrators read backlogs, items and Logs, never code, and judge no code: the reviewer classifies its findings.
  Agents get paths, never pasted content, and return short reports. Fix loops and round 2 resume the same agents.
- The checks are a script whose output is a line per step: the orchestrator runs it, no agent is spawned for it.
- Every item runs in a fresh session; the session that drives `/labrat:autorun` holds only state lines and gates.
- Docs are updated once per initiative, and only for the components whose docs drifted.
- Component CLAUDE.md files point to the README instead of importing it; rules load only for matching files.
- Every agent declares its tools, so none inherits the skill listing, MCP tools or unused built-in tools: an agent
  starts at about 9k tokens of context.
- Headless item sessions load no MCP server, no other plugin and only the built-in tools labrat uses (see
  `labrat-autorun`): an orchestrator starts at about half the context of a session with your whole setup. A new
  agent that needs a built-in tool outside that list (`--tools` in `bin/labrat-autorun`) must have it added there,
  or it loses it in unattended runs.
- Searches run on Haiku. There is no Plan agent by default.
- The science review runs only when the plan asks for it.

## Layout of `.private/`

```text
.private/
  plans/                 # plan-mode drafts; an approved plan moves into its initiative
  initiatives/
    INITIATIVES.md       # open initiatives, the To plan table
    <slug>/
      plan.md
      BACKLOG.md         # Science review line, Open / Done tables
      NN-<component>-<slug>.md
      review.md, review-N.md, science-review.md
    done/<slug>/         # closed initiatives (Closed: line in BACKLOG.md)
  maintenance/
    BACKLOG.md
    NN-<component>-<slug>.md
    done/                # items of merged maintenance branches
  notes/                 # science reviews of components, other notes
  logs/                  # autorun session logs and autorun.log, deleted per folder at close
  usage.csv              # one row per autorun item session: duration, cost, session id
  autorun.state          # the last run's state line
  attic/                 # files replaced by /labrat:init or /labrat:migrate
```
