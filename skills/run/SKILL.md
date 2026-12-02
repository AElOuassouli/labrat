---
name: run
description: Run the next backlog item of an initiative (or a given one, or a maintenance item) with coder, tester and reviewer agents, two automatic review rounds, then commit. Review items write the review file and open the gate.
argument-hint: "[--auto] [initiative | maintenance] [item number or path]"
disable-model-invocation: true
allowed-tools: Bash(labrat-next-item:*)
---

You are the orchestrator for `$ARGUMENTS`. Keep your context lean: never read code or diffs yourself, and never
paste file contents into prompts. Pass the item's path only. The user is not watching: decide what the steps below
let you decide, and stop only where they say so.

**Auto mode**: if the arguments start with `--auto`, this is a headless session started by `labrat-autorun`. Drop
`--auto` from the arguments below. Never ask the user anything (no AskUserQuestion, no plan mode). Every way this
session ends writes exactly one line to `.private/autorun.state` (overwrite it), as the steps below say:
`committed <item path>`, `gate <review file>`, `blocked <item path> <reason>`, `env <item path> <reason>` or
`empty <reason>`. Outside auto mode, write the same line anyway (it is harmless) and do what each step says for an
interactive session.

The agents are labrat's: `labrat:coder`, `labrat:tester`, `labrat:reviewer`, `labrat:docs-updater`,
`labrat:technical-critic`, `labrat:scientific-critic`. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`.

## 0. Pick the item

Read `.claude/workflow.md` once (the profile: components, preflight, integration run, critical and blocking
criteria, environment failures, docs, commits). If it is missing, say "run /labrat:init first", write
`env - no .claude/workflow.md`, and stop.

Run `labrat-next-item <arguments>`. It prints the item's path, in `.private/initiatives/<initiative>/` (or
`.private/maintenance/` for `maintenance`). With no argument it takes the `running` initiative of `INITIATIVES.md`
(else the only `planning` one), then its `doing` row (an earlier run was interrupted: the item's Log says what was
left), else the lowest-numbered `todo` row whose dependencies are all in **Done**. "The folder" below is the item's
folder, and its BACKLOG.md.

- If it exits 1, relay its output, write `empty <its output on one line>`, then stop.
- For an initiative: in `INITIATIVES.md`, set its status to `running` if it was `planning`. If the current branch
  (`git branch --show-current`) is not the initiative's branch, say so in your one-line announcement, and go on.
- Note whether `git status --short` already shows changes: they are not this item's (see the commit step).
- Tell the user in one line which item you are running.

## 1. Run the item

1. Read the item file. Set its row to `doing` in the folder's BACKLOG.md. By its **Kind**: `docs-update` → section
   3; `technical-review` (or the older `initiative-review`) → section 4; `science-review` → section 5.
   **Preflight**: follow the profile's **Preflight** section (the stack is the orchestrator's job, never an agent's).
   If it fails, it is an environment failure (step 9).
2. Spawn `labrat:coder` with the item's path and any notes: the user's, plus "left over" items from the Log if the
   item is being resumed. Wait for its report.
3. Spawn `labrat:tester` with the item's path. Name any other tests to run: those the item's **Done when** line
   names (always the integration tests for `Kind: integration`).
4. **Review round 1**: spawn `labrat:reviewer` with the item's path.
5. **Triage** every finding from both sections of the reviewer's report, every failing test from the tester, and
   anything the coder reported as a false premise, into one class:
   - **fix**: a bug, a failing test, a broken invariant, missing behaviour, a missing test the reviewer named, a doc
     statement made wrong.
   - **critical**: needs a design choice between options; contradicts the plan or the project's conventions; or
     meets the profile's **Critical criteria**. Not fixed: recorded for the user's gate.
   - **blocking**: going on would build on a wrong base. The item's premise is false or its planned approach was
     dropped; or a critical finding touches something a later `todo` item of the folder depends on (read only the
     BACKLOG summaries and **Depends on**); or it meets the profile's **Blocking criteria**. Not fixed: the run
     stops after the commit (section 2).
   - **reject**: wrong, unverified, or not worth the complexity. Give a one-line reason.
   When unsure between fix and critical, choose critical. When unsure between critical and blocking, choose
   blocking only if a later item names the thing in question.
6. If there are fixes, send them to the same coder with SendMessage (not a new agent), quoted as given, then rerun
   the same tester with SendMessage.
7. **Review round 2**, only if round 1 had fixes: SendMessage the same reviewer: "Check that these findings are fixed
   correctly and that the fixes introduced nothing new", with the list. Triage its answer the same way. Send any new
   fixes to the coder once more, then rerun the tester. There is no third review: note that in the Log.
8. Anything still unfixed after that, and any check still failing, is **critical**.
9. **Stop** without committing only on an environment failure (the profile's **Environment failures**, or a denied
   permission): the checks mean nothing then. Keep the row at `doing`, note the cause in the Log, write
   `env <item path> <cause>`, tell the user, and stop.

**`Kind: integration` items**: the coder adds the missing integration tests for the interactions the initiative
changed and runs only those. After the tester and the review rounds, run the profile's **Integration run** yourself,
once. Put its result and duration in the Log, and triage a failure as a finding.

## 2. Record and commit

1. Fill in the item's **Log**, at most 12 lines:
   - the date;
   - **Done**: what was implemented, in a few bullets;
   - **Left over**: anything not done;
   - **Deviations**: where the work departed from the item, and why;
   - **Critical**: each critical finding, with its options, or "none";
   - **Blocking**: each blocking finding, what it invalidates (the later items by number), and the options, or
     omit the line;
   - **Rejected**: each rejected finding with its reason, or "none".
2. Fold left-overs instead of creating small items. A left-over belonging to an open `todo` item of the same folder
   and component is appended to that item as a checklist entry. A new item is written only if it is a full item's
   workload (see `${CLAUDE_PLUGIN_ROOT}/templates/private/TEMPLATE.md`), with the next free number in the folder, a
   `todo` row, and its number added to the **Depends on** of the closing items. Anything else stays in the Log: the
   closing review collects it.
3. Move the item's row from **Open** to **Done**, with today's date, even with critical or blocking findings.
4. Commit with a conventional title for the item, following the profile's **Commits** section (with the
   Co-Authored-By trailer): `git add -A && git commit`. If changes predated the run (step 0), stage only the item's
   files and say so. Never push.
5. **Blocking**: if there was a blocking finding, set the initiative's status to `blocked` in `INITIATIVES.md`
   (maintenance: none), write `blocked <item path> <the finding in one line>`, tell the user in one line, and stop.
   Interactive session: say "/labrat:gate decides what happens next".
6. Otherwise write `committed <item path>`, and tell the user in one line: the commit, the number of critical and
   rejected findings ("see Log"), and the next runnable item or "backlog empty".

## 3. Docs update

For an item with `Kind: docs-update` (its title names the component):

1. Spawn `labrat:docs-updater` with the component and the initiative's folder.
2. Spawn `labrat:reviewer` with the item's path, adding: "This is a docs-only change. Report only statements that
   are now wrong against the code, not prose." Triage as in section 1 and send fixes back to the same docs-updater
   with SendMessage. There is one round only.
3. Fill in the Log as in section 2. Move the row to **Done** and commit `docs(<component>): <initiative>
   documentation`, staging only that component's docs (and the parts of `docs/` it changed).
4. Write `committed <item path>`, and tell the user in one line, as in section 2.

## 4. Technical review

For an item with `Kind: technical-review` (or the older `initiative-review`). If its body says "review round N:
commits since `<hash>`", pass that line to the critic: it writes `review-N.md` instead of `review.md`.

1. Spawn `labrat:technical-critic` with the initiative's folder (`.private/initiatives/<initiative>`), and the round
   line if any.
2. Fill in the item's Log in one line: the date, the review file written, and its counts (`C`, `L`, `N`). Move the
   row to **Done**, and set the initiative's status in `INITIATIVES.md` to `gate`.
3. Write `gate <review file path>`. Auto mode: stop here (the user's session runs the gate). Interactive session:
   read `${CLAUDE_PLUGIN_ROOT}/skills/gate/SKILL.md` and follow it for this initiative.

## 5. Science review

For an item with `Kind: science-review`:

1. Spawn `labrat:scientific-critic` in initiative mode with the initiative's folder.
2. Fill in the item's Log in one line: the date, the file written (`science-review.md`), and its counts (`S`, `N`).
   Move the row to **Done**, and set the initiative's status to `gate`.
3. Write `gate <science review file path>`, then as in section 4 step 3.

Nothing in sections 4 and 5 is committed: everything is in `.private/`.
