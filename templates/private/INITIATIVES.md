# Initiatives

One row per initiative (a planning session). Each folder holds `plan.md`, `BACKLOG.md`, its item files and, at the
end, its review files (`review.md`, `review-N.md` for later rounds, `science-review.md`). Status:

- `planning`: items written, nothing run yet;
- `running`: items being run (`/labrat:run`, `/labrat:autorun`);
- `blocked`: a run stopped on a blocking finding; the item's Log says why;
- `gate`: a review file is written and waits for the user's decisions (`/labrat:gate`);
- `review`: the final gate is passed; the user runs the manual test steps, then pushes and merges.

At most one initiative is `running`, `blocked` or `gate`. Once merged or dropped, its row moves to
[INITIATIVES_DONE.md](INITIATIVES_DONE.md); its folder stays here. Maintenance is not an initiative: it lives in
[../maintenance/](../maintenance/BACKLOG.md).

| Initiative | Status | Branch | Goal |
| --- | --- | --- | --- |

## To plan

Initiatives noted for a future planning session, chosen by the user at a gate. A row moves to the table above once
it is planned.

| Initiative | Description |
| --- | --- |
