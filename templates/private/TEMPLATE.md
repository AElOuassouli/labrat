# NN {component}: {title}

Kind: {feature | sweep | integration | docs-update | technical-review | science-review | deps}
{integration: the coder adds the missing integration tests for the interactions the initiative changed; after the
review rounds the orchestrator runs the profile's integration run once.}
Touches: {expected files or folders}

Status and dependencies live in the BACKLOG.md of the item's folder only, not here.

{Sizing rules (the only copy: planning, runs and gates refer here). Workload: about 45 min of agent work, one
coherent change with its tests and docs. A vertical slice (UI → API → storage) is one item, however many files it
touches. No item for a docs-only fix or a one-liner: fold it into the item that causes it, or group small fixes of
one component into a sweep item. Split only an item with two independent Done when lines. No "find out whether…":
unknowns are settled in planning.}

{Free form, but self-contained: a coder must be able to do the work from this file alone, reading the initiative's
plan.md only for background. The why in a few lines, then what to build and how: files, types and functions
involved, decisions already made, tests to add, docs and changelog to keep correct, what not to touch. A sweep item
lists its fixes as a checklist. A docs-update item needs no body beyond one line naming its components. A
technical-review or science-review item needs none beyond one line, or "review round N: commits since `<hash>`" for
a later round: its agents know what to do. A deps item (maintenance only) needs one line too.}

**Done when**: {how to tell the item is finished: behaviour, tests that pass, the unit checks passing (with the
integration flag for an item with integration tests)}

## Log

{Filled in by `/labrat:run`: date, Done, Left over, Deviations, Critical (with `blocks: NN` where a finding blocks
later items), Rejected.}
