---
name: close
description: Close a labrat initiative (or the maintenance branch) once its branch is merged or dropped. Use when the user says an initiative's or the maintenance branch's PR is merged, or asks to close or drop an initiative. Checks the merge on an updated main branch, deletes the local branch, archives the folder in done/ (for maintenance, its done items) and deletes its autorun logs, keeping the usage statistics.
argument-hint: "[initiative | maintenance]"
allowed-tools: Bash(labrat-close:*)
---

You close `$ARGUMENTS` once the user says its branch is merged (or dropped). The mechanical steps are
`labrat-close`'s: you read no code, and only `.private/initiatives/INITIATIVES.md` to pick the initiative.

## 1. What to close

- `$ARGUMENTS` names an initiative folder or `maintenance`: take it.
- Otherwise, the initiative whose status is `review` in `INITIATIVES.md`, if there is exactly one. If there is none
  or several, ask one question: the `review` initiatives (then the others, at most 3 in all) and **Maintenance**.
- A `draft`: it closes as dropped (`labrat-close` drops it, branch or not); confirm first (**Drop the draft** /
  **Stop**).
- An initiative still at `running`, `blocked` or `gate`: ask first whether it is really finished (**Close it
  anyway** / **Stop**). Its open items are archived with it, unrun.

## 2. Close

Run `labrat-close <target>`. It needs a clean tree; it fetches, switches to the main branch and pulls it, then checks
the merge. Relay its lines.

- Exit 0: done.
- Exit 1 with `merge of <branch> not found on <main>`: git cannot see the merge (a squash or rebase merge without
  `gh`, or the pull request is not merged yet). Ask one question with that line, options:
  - **It is merged**: run `labrat-close <target> --confirmed`;
  - **It was dropped**: run `labrat-close <target> --dropped` (the initiative is archived as dropped);
  - **Stop**: nothing changes.
- Exit 1 for any other reason (uncommitted changes, no branch, a pull that is not a fast-forward): relay the line
  and what the user should do, and stop.

## 3. Finish

One or two lines: what was closed, the branch (deleted, or kept: then say the user can delete it with
`git branch -D <branch>` once sure; never run it yourself), and the totals line (sessions, minutes, cost from
`.private/usage.csv`). Session transcripts are left where Claude Code keeps them.
