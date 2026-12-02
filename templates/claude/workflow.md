# Workflow profile

What labrat needs to know about this repository. labrat's skills and agents read this file by path; it is never
imported into CLAUDE.md. `/labrat:init` writes it and `/labrat:init` (check mode) reports fields a newer labrat adds.
Keep each section short: it is read at the start of every run.

profile: 1
main-branch: main
rules: python
science-review: yes

<!--
profile:        the profile format version this file follows (labrat's templates/claude/workflow.md).
main-branch:    the branch initiatives and maintenance branch from and are compared with.
rules:          labrat rule sets copied into .claude/rules/labrat/ at session start (comma-separated):
                python, rust, vue, sql, docker, numerics. Repository-only rules live beside them in .claude/rules/.
science-review: the default for new plans: whether initiatives end with a scientific review (yes | no).
-->

## Components

{How a changed path maps to a component, and what a component is here. Example: "Every top-level directory with a
Makefile is a component; `packages/<name>` is one too. `tests/` holds cross-component tests." Name the components
with one line each.}

## Preflight

{What the orchestrator starts before an item, and when; or "none". Example: "When an item touches a component
involved in an integration test (`grep -rhE "pytest.mark.components" tests/integration` lists it) or is
`Kind: integration`: run `.claude/bin/stack-up.sh --start` (foreground, `timeout: 600000`). Exit 2: images missing,
the user runs `make build` (environment failure)."}

## Integration run

{The command the orchestrator runs once for a `Kind: integration` item after its review rounds, or "none". Example:
"`make test-integration`, foreground, `timeout: 600000`; log its duration."}

## Critical criteria

Beyond the generic ones (a design choice between options; a contradiction of the plan or the conventions), a
finding is **critical** when it needs one of these that the item did not plan for:

- {e.g. a contract change (`docs/contracts.md`), a migration, a golden-hash change, a user-visible behaviour change}
- {e.g. a public API break, a new dependency, a change to a published data format}

## Blocking criteria

Beyond the generic ones (the item's premise is false or its approach was dropped; a critical finding that a later
`todo` item depends on), a finding **blocks** the run when:

- {e.g. a change to a contract or a migration that later items assume; or "none beyond the generic ones"}

## Environment failures

What stops a run before its commit, because the checks would mean nothing:

- {e.g. Docker or the dev stack down, a missing toolchain, `uv` or `maturin` failing to install, a denied permission}

## Docs

{Where each kind of doc lives, for coders, docs-updaters and critics. Example: "README per component (template in
`docs/conventions.md`), CHANGELOG per component (Unreleased, routing in `docs/conventions.md`), contracts in
`docs/contracts.md`, decision records in `docs/decisions/`."}

## Commits

{Conventional-commit scopes, and anything never to do. Example: "Scopes: the component names (`feat(server): …`),
`docs(<component>)` for docs updates, `test(tests)`, `chore(deps)`. Never push, tag or release."}

## Docs components

{Which components get a docs update at the end of an initiative or a maintenance run, and how to find them from the
changed paths. Example: "The components of `git diff --name-only main...HEAD` that have a README.md."}
