---
name: deps
description: Apply the open Dependabot updates on a new branch from the main branch, fix breakages, report what is pending.
argument-hint: "[optional: only branches matching this text, e.g. uv or cargo]"
disable-model-invocation: true
context: fork
model: sonnet
agent: labrat:deps-updater
---

Apply the open Dependabot updates. Filter: "$ARGUMENTS". If it isn't empty, handle only the `origin/dependabot/*`
branches whose name contains it, and leave the others out of the report.

Follow your procedure: updated main branch, a new branch, one update at a time, checks, fixes, changelog, report.
Never push.
