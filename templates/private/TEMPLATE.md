# NN {component}: {title}

Kind: {feature | sweep | integration | docs-update | technical-review | science-review}
{integration: the coder adds the missing integration tests for the interactions the initiative changed; after the
review rounds the orchestrator runs the profile's integration run once.}
Touches: {expected files or folders}

Status and dependencies live in the BACKLOG.md of the item's folder only, not here.

{Workload: about 45 min of agent work, one coherent change with its tests and docs. A vertical slice (UI → API →
storage) is one item. No item for a docs-only fix or a one-liner: fold it into the item that causes it, or into a
sweep item. Split only for two independent Done when lines. No "find out whether…": unknowns are settled in
planning.}

{Free form, but self-contained: a coder must be able to do the work from this file alone, reading the initiative's
plan.md only for background. The why in a few lines, then what to build and how: files, types and functions
involved, decisions already made, tests to add, docs and changelog to keep correct, what not to touch. A sweep item
lists its fixes as a checklist. A docs-update item needs no body beyond one line naming the component. A
technical-review or science-review item needs none beyond one line, or "review round N: commits since `<hash>`" for
a later round: its agents know what to do.}

**Done when**: {how to tell the item is finished: behaviour, tests that pass, the unit checks passing (with the
integration flag for an item with integration tests)}

## Log

{Filled in by `/labrat:run`: date, Done, Left over, Deviations, Critical, Blocking, Rejected.}
