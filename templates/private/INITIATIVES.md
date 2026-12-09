# Initiatives

One row per initiative (a planning session). Each folder holds `plan.md`, `BACKLOG.md`, its item files and, at the
end, its review files (`review.md`, `review-N.md` for later rounds, `science-review.md`). Status:

- `draft`: the plan was saved unfinished from plan mode (its `plan.md` lists the open questions; its items are
  provisional): nothing runs until it is finished in plan mode, which makes it `planning`;
- `planning`: items written, nothing run yet;
- `running`: items being run (`/labrat:run`, `/labrat:autorun`);
- `blocked`: a run stopped on a finding that blocks later items; the item's Log says why;
- `gate`: a review file is written and waits for the user's decisions (`/labrat:gate`);
- `review`: nothing is left to run; the user runs the acceptance checks (`plan.md` and the review files), then pushes
  and merges.

At most one initiative is `running`, `blocked` or `gate`. Runs start on the initiative's **Branch** (`labrat-branch`
creates it from a clean main branch). Once its branch is merged (or dropped), `/labrat:close` removes its row and
moves its folder to `done/`, with a `Closed:` line in its BACKLOG.md. Maintenance is not an initiative: it lives in
[../maintenance/](../maintenance/BACKLOG.md).

<!-- Row format (labrat-next-item and labrat-branch read it): the initiative's folder name (plain or as a link),
its status, its branch, its goal in one line. For example:
| adaptive-solver | planning | `feat-adaptive-solver` | Adaptive step size with error control |
-->

| Initiative | Status | Branch | Goal |
| --- | --- | --- | --- |

## To plan

Initiatives noted for a future planning session, chosen by the user at a gate. A row moves to the table above once
it is planned.

| Initiative | Description |
| --- | --- |
