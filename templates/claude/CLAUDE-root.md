# Rules for development

{One line: what the repository is, and where its conventions live (e.g. [docs/conventions.md](docs/conventions.md)).}
Technology rules load from `.claude/rules/` (labrat's shared sets in `.claude/rules/labrat/`, this repository's own
beside them); each component's `CLAUDE.md` points to its README and holds its **Docs** and **Domain** notes. The
workflow is labrat's: its profile for this repository is [.claude/workflow.md](.claude/workflow.md).

## Basics

- Commits: conventional titles ({e.g. `feat(<component>): …`}), made only through `/labrat:run`,
  `/labrat:autorun` and `/labrat:maintenance`, after their automatic review rounds. Never push, tag or rewrite
  history (enforced by permissions).
- Secrets live in gitignored `.env` files{, documented in the tracked `.env.example`}. Never put a real credential in
  a tracked file, a test or a log.
- `.private/` is private notes, the initiatives (plans and backlogs) and the maintenance backlog: never reference it
  from tracked files.
- Add dependencies through the package manager only ({uv, npm, cargo}), never by editing dependency lists.
- A change keeps its component's README and changelog correct (the profile's **Docs** section says where they live)
  and adds or updates tests. The `docs-updater` makes the docs read well once, at the end of each initiative.
- Run checks in the foreground with the 10-minute timeout (`timeout: 600000`): `check.sh` already waits for any
  other check. Never poll for a background command (no `pgrep` or `sleep` loops): the harness tells you when it
  exits.

## Tests

- Tests are written with the code that needs them, edge cases included. Where tests go: `.claude/rules/`.
- **Unit tests**, the default run for every change: `.claude/bin/check.sh` ({format, lint, typecheck and tests} of
  the changed components; `check.sh <component>` for a given one). The coder runs it before reporting, and the run
  runs it again after.
- **Other tests**, only when an item's **Done when** names them: {e.g. integration tests:
  `.claude/bin/check.sh --integration`; thorough properties; end-to-end tests, which are acceptance checks only}.
- Agents (coder, reviewer, docs-updater):
  - the only commands that take minutes are `check.sh` and rerunning one test;
  - never run whole slow suites, benchmarks or anything that waits on a timer: if an item seems to need one,
    report it as an open question;
  - no background commands (`run_in_background`, `&`, `nohup`) and no `until`/`sleep`/`pgrep` loops;
  - never start, stop or repair services{ (the dev stack)}: if one is down, report an environment failure and stop.

## Planning

In plan mode, follow the `labrat:planning` skill: the output is an initiative in `.private/initiatives/`.
