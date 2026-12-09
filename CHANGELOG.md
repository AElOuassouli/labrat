# Changelog

All notable changes to labrat. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and
labrat uses [semantic versioning](https://semver.org/): a new required profile field is a minor version, a change
that breaks existing initiatives or profiles is a major one.

## [Unreleased]

## [0.7.0] - 2026-12-09

### Added

- `labrat-autorun` keeps the Mac awake while it runs, and only then: a `caffeinate -i -w <its pid>` exits with the
  driver, so the Mac may sleep as soon as the run stops at a gate, a blocked run, an environment failure or the end.
  `LABRAT_CAFFEINATE` sets its flags (`-is`, for example), `0` turns it off.
- Initiative status `draft`: a plan saved unfinished from plan mode, with its open questions and provisional items.
  `labrat-next-item` and `labrat-branch` refuse it, plan mode picks it up again and makes it `planning` once
  approved, and `labrat-close` drops it (no branch needed).

### Upgrading

- Follow the README's upgrade steps with `v0.7.0`, and let any running `labrat-autorun` finish first. Nothing to
  convert: existing initiatives keep their statuses. A manual `caffeinate` around runs is no longer needed.

## [0.6.0] - 2026-12-08

### Added

- `/labrat:close [initiative | maintenance]` (and `labrat-close`), after a merge: with a clean tree it switches to the
  updated main branch, checks the merge (ancestry, or `gh` for a squash or rebase merge; else you confirm, or mark
  it dropped), deletes the local branch with `git branch -d` (never `-D`), archives the initiative in
  `.private/initiatives/done/<slug>/` with a `Closed:` line, and deletes its session logs. Claude may start it when
  you say the branch is merged.
- `.private/usage.csv`: `labrat-autorun` appends one row per item session (folder, item, session id, duration, cost,
  resumes, outcome).
- `labrat-version-check`, run by `/labrat:maintenance` first: it offers to update labrat before the maintenance work.
- Item kind `deps`: the Dependabot updates as a backlog item.

### Changed

- `/labrat:maintenance` runs unattended through `labrat-autorun maintenance`: it queues a `deps` and a
  `docs-update` item after the backlog and runs them all, with no review stop before the docs (and no 5-item cap).
  `labrat-branch maintenance` creates or keeps the `chore-maintenance-<date>` branch.
- Done maintenance items move to `.private/maintenance/done/` when `/labrat:close maintenance` runs; dependencies and
  item numbering count that folder.
- `INITIATIVES.md` has no **Finished** section any more: closed initiatives live in `initiatives/done/`.
- Leaner context. `labrat-autorun` starts each item session with `--strict-mcp-config`, `--tools` (the built-in
  tools labrat's orchestrator and agents use) and, when the repository's `.claude/settings.json` enables labrat,
  `--setting-sources project,local`. Your MCP servers, other plugins' skills and unused tools no longer load in the
  orchestrator or its agents (in a test, a session's starting context went from about 31k to 14k tokens).
  `LABRAT_LEAN=0` restores your whole setup.
- `labrat:coder` and `labrat:deps-updater` declare their tools, like the other agents: a coder starts at about 9k
  tokens of context instead of about 29k.

### Upgrading

- Follow the README's upgrade steps with `v0.6.0`, and let any running `labrat-autorun` finish first.
- Run `/labrat:init check`: it moves the folders of the **Finished** rows to `initiatives/done/` and drops the
  section, and adds the `labrat-close` and `labrat-version-check` allow rules.

## [0.5.0] - 2026-12-07

### Changed

- The **Done** table of a BACKLOG.md has a **Cost** column, and its **Finished** cell holds the time with the date
  (`YYYY-MM-DD HH:MM`). `labrat-autorun` writes each item session's cost there (resumes included); an interactive run
  leaves `—`. The run skill adds the column to an older backlog's Done table the first time it moves a row there.

### Fixed

- `labrat-autorun`: a headless item session could end while its coder was still working (the orchestrator ended its
  turn to wait for the agent, which ends a `-p` session), and the driver stopped with "ended without a state". The
  sessions now run with background tasks off (`CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`), so Agent and SendMessage
  calls return the agent's report, and the run skill says never to end the turn before the state is written. A
  session that still ends without a state is resumed with `claude --resume`, up to `LABRAT_MAX_RESUMES` times (default
  3) within the item's budget; the item's cost and notification count the resumes.
- `labrat-autorun`: a session that wrote its state but never exited held the driver forever. A watchdog now stops it
  `LABRAT_EXIT_GRACE` seconds (default 60) after the state is written, and stops and resumes a session whose
  transcripts get no write for `LABRAT_IDLE_TIMEOUT` seconds (default 1800).
- `labrat-autorun` died with the editor session that started it, mid-item, leaving its lock behind. It now detaches
  itself into a new process session (`setsid`, or perl's where there is none); the first process waits for it and
  relays its output and exit code (`LABRAT_DETACH=0` to keep it attached).
- An item's BACKLOG row could stay `todo` for its whole run. The driver sets it to `doing` before each session, and
  the run skill makes it the first action.
- `labrat-docs-facts` counted 0 Unreleased changelog entries when the changelog used a `# Unreleased` heading with
  `## Added`-style subsections: it stopped at the first heading of any level. It now stops only at a heading of the
  same or a higher level.

### Upgrading

- Follow the README's upgrade steps with `v0.5.0`, and let any running `labrat-autorun` finish first. Existing
  backlogs need no change: the first item that moves to **Done** adds the **Cost** column to their Done table.

## [0.4.0] - 2026-12-02

### Changed

- Plans end with **acceptance checks**: what the user runs before merging to see that the initiative does what it is
  for, written from the user's side (a scenario, the UI, the CLI, a stopped service), without what CI or `check.sh`
  already runs. The technical critic's section 3 now lists only the changes to them (checks the implementation or a
  gate changed, checks for appended work), or "As in plan.md.", instead of manual test steps that reran test suites.

### Upgrading

- Follow the README's upgrade steps with `v0.4.0`. Open plans without a `## Acceptance checks` section still work: the critic
  writes the checks for their goals. A repository whose root CLAUDE.md calls end-to-end tests "manual test steps"
  can say "acceptance checks" instead.

## [0.3.0] - 2026-12-02

### Added

- A desktop notification after each item `labrat-autorun` commits: the item, the commit's subject, the session's
  duration and cost, and its critical findings; with `terminal-notifier`, clicking it opens the item's session in
  VS Code, so its transcript. `LABRAT_NOTIFY_ITEMS=0` keeps only the notification at the stop.
- A per-repository picture for the notifications: `.claude/labrat-icon.png`, shown on their right
  (`terminal-notifier` only: macOS keeps the app's icon on the left).

### Changed

- labrat's notifications are titled "Labrat 🐀 (<repository folder>)" instead of "Claude Code", with the folder out
  of the subtitle.
- An unattended run's state line is `committed <item path> <number of critical findings>`.

### Upgrading

- Nothing to change in a repository: follow the README's upgrade steps with `v0.3.0`. Optionally add a square PNG at
  `.claude/labrat-icon.png` to tell its notifications apart.

## [0.2.1] - 2026-12-02

### Fixed

- The upgrade steps: moving the `ref` in `.claude/settings.json` and running `claude plugin marketplace update` keeps
  the old tag, because Claude Code refreshes the marketplace from its own record of the source. Upgrading now
  re-declares the marketplace at the new tag (`claude plugin marketplace add AElOuassouli/labrat@<tag> --scope
  project`), then updates the plugin.

## [0.2.0] - 2026-12-02

### Added

- `labrat-branch`: runs start on the initiative's branch. On a clean main branch it switches to the branch or creates
  it (pulling the main branch first when it has an upstream); otherwise `/labrat:run` and `/labrat:autorun` ask, and
  an unattended session stops with an environment failure. Planning proposes the branch name.
- `/labrat:migrate`, the former `adapt` mode of `/labrat:init`.
- `LABRAT_MODEL` (default `sonnet`) for the orchestrator of unattended sessions; `LABRAT_NOTIFY=0`.
- `labrat-guard-git`, a PreToolUse hook: labrat's agents (all but deps-updater) cannot change git state (commit,
  push, reset, checkout, stash…), whatever the allow rules say; only the orchestrator commits. As a backstop, a run
  checks that HEAD did not move during a coder or docs-updater pass, and undoes such a commit with
  `git reset --soft` (now in the settings template's allow rules).
- `tests/run.sh`: tests of the scripts on fixture repositories.

### Changed

- The reviewer classifies its findings (`fix`, `critical`, `blocks: NN`): it is the agent that read the code. The
  orchestrator routes them, and rejects only findings outside the item's scope.
- **Blocking** is a tag on a critical finding (`blocks: NN`), no longer a class of its own; the Log has no separate
  **Blocking** line.
- Review files have one **Follow-ups** list (`F`) instead of **Left-overs** (`L`), **Next steps** (`N`) and **Next
  questions**. Each gate settles its own follow-ups: there is no final gate for next steps.
- The orchestrator runs `check.sh` itself; the coder runs it before reporting.
- One docs-update item per initiative, naming its components; components whose docs did not drift are skipped, and
  docs updates get no reviewer pass.
- The technical critic runs on Opus, and lists only the rules the work breaks.
- `LABRAT_MAX_BUDGET_USD` defaults to 10 per session (`0` for none).
- `labrat-autorun` takes its allow rules from the settings template, and stops when an item comes back at any point
  of a call (not only twice in a row).
- Notifications fire only in repositories set up with labrat.
- The sizing rules live in the item template only.

### Removed

- The `tester` agent.
- `INITIATIVES_DONE.md`: finished initiatives stay in `INITIATIVES.md`, under **Finished**.
- The `initiative-review` kind (`/labrat:migrate` renames it).

### Fixed

- `labrat-next-item` read the manifest and backlog cells only as links: a plain initiative cell found nothing, and a
  plain item cell returned the folder instead of an item. Plain cells work now, an item cell that names no file
  falls back to the file numbered like the row, and a row with no file is an error.
- Runs stage tracked changes and the files the coder created, instead of `git add -A`.

### Upgrading

Point the marketplace at the new tag and update the plugin as the README's **Upgrade** section says (the 0.2.0
release described this step wrongly: see 0.2.1), restart Claude Code, then run `/labrat:init check`. It adds the
`labrat-branch` and `git reset --soft` allow rules, removes the tester from the root CLAUDE.md, gives each open
initiative a branch, moves `INITIATIVES_DONE.md` into **Finished**, and converts review files waiting at a gate
(`L`/`N` to `F`) and **Blocking** Log lines, each with your approval.

## [0.1.1] - 2026-12-02

### Changed

- The plugin manifest names the repository (`https://github.com/AElOuassouli/labrat`), which `/labrat:init` proposes as
  the source to pin; the README's install examples use it.

## [0.1.0] - 2026-12-02

### Added

- The plan-then-run workflow as a plugin: agents (explore, coder, tester, reviewer, docs-updater, technical-critic,
  scientific-critic, deps-updater), skills (init, planning, run, autorun, gate, maintenance, docs-update,
  science-review, deps), scripts (`labrat-next-item`, `labrat-autorun`, `labrat-docs-facts`, `labrat-sync-rules`,
  notifications and session titles) and hooks.
- Unattended runs: `labrat-autorun` and `/labrat:autorun`, one headless session per item, stopping at a gate, a
  blocking finding, an environment failure or a cap.
- The **blocking** triage class and the `blocked` and `gate` initiative statuses.
- Staged gates: technical (critical findings, left-overs), science (scientific findings), final (next steps, once),
  with each element in one list only.
- The optional science review, decided per plan (`Kind: science-review`), after the technical rounds.
- The per-repository profile `.claude/workflow.md`, and `/labrat:init` (new, adapt, check).
- Shared rule sets (python, rust, vue, sql, docker, numerics), synced into `.claude/rules/labrat/`.
