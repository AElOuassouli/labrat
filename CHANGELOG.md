# Changelog

All notable changes to labrat. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and
labrat uses [semantic versioning](https://semver.org/): a new required profile field is a minor version, a change
that breaks existing initiatives or profiles is a major one.

## [Unreleased]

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
