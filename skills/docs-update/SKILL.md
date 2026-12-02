---
name: docs-update
description: Update one component's docs (README, documentation in the source, changelog, its parts of docs/) to match the code and read well. Edits are left uncommitted for review.
argument-hint: "<component>"
disable-model-invocation: true
---

Spawn `labrat:docs-updater` with the component `$ARGUMENTS` and "no initiative: cover the commits since the README
last changed". It edits docs only and leaves them uncommitted.

When it reports, relay the changed files and the test result in a few lines. The user reviews and commits the
diff themselves.
