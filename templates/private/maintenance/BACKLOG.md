# Backlog: maintenance

Work not tied to an initiative: fixes, sweeps and follow-ups the user sent here. `/labrat:maintenance` runs them
unattended (`labrat-autorun maintenance`) on a `chore-maintenance-<date>` branch, followed by a `deps` item (the
Dependabot updates) and a `docs-update` item it queues; `/labrat:run maintenance [NN]` runs one item. Status and
dependencies live here only. Status is `todo` or `doing`; finished rows move to **Done**. Once the branch is merged,
`/labrat:close maintenance` moves the done item files to `done/` and removes their rows. Items are numbered
`NN-<component>-<slug>.md` from the highest number here or in `done/`.

<!-- Row format (labrat-next-item reads it): the number, the item's file name (plain or as a link), its component,
its status, the numbers it depends on (comma-separated, or empty), a one-line summary. For example:
| 07 | 07-core-seed-tests.md | core | todo | | Seed the property tests of the sampler |
-->

## Open

| # | Item | Component | Status | Depends on | Summary |
|---|---|---|---|---|---|

## Done

| # | Item | Component | Finished | Cost | Summary |
|---|---|---|---|---|---|
