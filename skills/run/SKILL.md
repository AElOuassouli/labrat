---
name: run
description: Run the next backlog item of an initiative (or a given one, or a maintenance item) with coder and reviewer agents, two automatic review rounds, then commit. Review items write the review file and open the gate.
argument-hint: "[--auto] [initiative | maintenance] [item number or path]"
disable-model-invocation: true
allowed-tools: Bash(labrat-next-item:*), Bash(labrat-branch:*), Bash(labrat-docs-facts:*), Bash(.claude/bin/check.sh:*), Bash(git rev-parse:*), Bash(git reset --soft:*)
---

You are the orchestrator for `$ARGUMENTS`. Keep your context lean: never read code or diffs yourself, and never
paste file contents into prompts. Pass the item's path only. You never judge whether code is correct: the reviewer,
who has read it, classifies its findings, and you route them. The user is not watching: decide what the steps below
let you decide, and stop only where they say so.

**Auto mode**: if the arguments start with `--auto`, this is a headless session started by `labrat-autorun`. Drop
`--auto` from the arguments below. Never ask the user anything (no AskUserQuestion, no plan mode). Every way this
session ends writes exactly one line to `.private/autorun.state` (overwrite it), as the steps below say:
`committed <item path> <number of critical findings>`, `gate <review file>`, `blocked <item path> <reason>`,
`env <item path> <reason>` or `empty <reason>`. Outside auto mode, write the same line anyway (it is harmless) and do what each step says for an
interactive session.

**Auto mode ends with your turn.** A headless session exits as soon as you end a turn, and nothing wakes you again:
an agent still working is cut off with it. So in auto mode, never end your turn to "wait for" an agent's report, and
never end it before the state line is written: writing `.private/autorun.state` is your last action. The driver
starts the session with background tasks off, so an Agent call or a SendMessage returns the agent's report as its
result. If the driver had to resume this session (it ended early anyway), its prompt says so: continue from where
the item stands.

The agents are labrat's: `labrat:coder`, `labrat:reviewer`, `labrat:docs-updater`, `labrat:technical-critic`,
`labrat:scientific-critic`. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`. "The checks" means
`.claude/bin/check.sh`, run in the foreground with `timeout: 600000`; its output is short (one line per step, the
end of each failure).

**Only you commit**, except `labrat:deps-updater`, whose commits are its job (section 6). A hook refuses git state
changes from labrat's other agents; as a backstop, note `git rev-parse HEAD` before you first spawn a coder or
docs-updater, and check it after each of their reports (fix passes included). If it moved, run
`git reset --soft <the noted hash>` (the changes stay in the working tree for your commit) and note it in the Log's
**Deviations**.

## 0. Pick the item

Read `.claude/workflow.md` once (the profile: components, preflight, integration run, critical and blocking
criteria, environment failures, docs, commits). If it is missing, say "run /labrat:init first", write
`env - no .claude/workflow.md`, and stop.

Run `labrat-next-item <arguments>`. It prints the item's path, in `.private/initiatives/<initiative>/` (or
`.private/maintenance/` for `maintenance`). With no argument it takes the `running` initiative of `INITIATIVES.md`
(else the only `planning` one), then its `doing` row (an earlier run was interrupted: the item's Log says what was
left), else the lowest-numbered `todo` row whose dependencies are all in **Done**. "The folder" below is the item's
folder, and its BACKLOG.md.

- If it exits 1, relay its output, write `empty <its output on one line>`, then stop. A `draft` initiative is refused
  this way: its plan is unfinished; tell the user to finish it in plan mode.
- **Branch** (initiatives only): run `labrat-branch <initiative>`. Exit 0: it is on the initiative's branch (it may
  have switched to it, or created it from a clean main branch); relay its line. Exit 1: its line says why.
  - Auto mode: write `env <item path> branch: <its line>` and stop. Change nothing.
  - Interactive: ask one question with its line, options: **Switch to `<branch>`** (`git switch <branch>`; if the
    tree has changes, stop instead and tell the user to commit or stash them), **Create `<branch>` here**
    (`git switch -c <branch>` from the current branch), **Run on the current branch** (note it in the Log),
    **Stop**.
- For an initiative: in `INITIATIVES.md`, set its status to `running` if it was `planning`.
- Note whether `git status --short` already shows changes: they are not this item's (see the commit step).
- Tell the user in one line which item you are running.

## 1. Run the item

1. First set the item's row to `doing` in the folder's BACKLOG.md, before anything else (in auto mode the driver
   has already done it: check). Then read the item file. By its **Kind**: `docs-update` → section 3;
   `technical-review` → section 4; `science-review` → section 5; `deps` → section 6.
   **Preflight**: follow the profile's **Preflight** section (the stack is the orchestrator's job, never an agent's).
   If it fails, it is an environment failure (step 9).
2. Spawn `labrat:coder` with the item's path and any notes: the user's, plus "left over" items from the Log if the
   item is being resumed. Its report is the call's result (auto mode: never end your turn before you have it).
3. **Checks**: run the checks for the item's components, plus the other tests its **Done when** line names
   (`check.sh --integration` for `Kind: integration`). A failing check is a **fix** finding. A check that cannot run
   (the profile's **Environment failures**, a denied permission) is an environment failure (step 9).
4. **Review round 1**: spawn `labrat:reviewer` with the item's path, quoting any false premise the coder reported.
5. **Route** each finding as the reviewer tagged it:
   - `fix`, and every failing check → to the coder (step 6).
   - `critical` → the Log, with its options. Not fixed: the user decides at the gate.
   - `critical` with `blocks: NN` → the Log; the run stops after the commit (section 2).
   - **reject** only a finding outside the item's scope (the item's body, its **Done when**, what it says not to
     touch), with a one-line reason. Never reject a finding for being wrong: you haven't read the code.
   You may escalate a `fix` to `critical` when the fix would change what the item says to leave alone or another
   item's work. Never the other way.
6. Send the fixes to the same coder with SendMessage (not a new agent), quoted as given. When its report is back
   (auto mode: in the same turn, as in step 2), run the checks again.
7. **Review round 2**, only if round 1 had fixes: SendMessage the same reviewer: "Check that these findings are fixed
   correctly and that the fixes introduced nothing new; tag new findings as before", with the list. Route its answer
   the same way. Send any new fixes to the coder once more, then run the checks. There is no third review: note that
   in the Log. The same agents are resumed on purpose: they already hold the item and the code.
8. Anything still unfixed after that, and any check still failing, is **critical**.
9. **Stop** without committing only on an environment failure (the profile's **Environment failures**, or a denied
   permission): the checks mean nothing then. Keep the row at `doing`, note the cause in the Log, write
   `env <item path> <cause>`, tell the user, and stop.

**`Kind: integration` items**: the coder adds the missing integration tests for the interactions the initiative
changed and runs only those. After the review rounds, run the profile's **Integration run** yourself, once. Put its
result and duration in the Log, and route a failure as a `fix` (or `critical` if the coder cannot fix it in one pass).

## 2. Record and commit

1. Fill in the item's **Log**, at most 12 lines:
   - the date;
   - **Done**: what was implemented, in a few bullets;
   - **Left over**: anything not done;
   - **Deviations**: where the work departed from the item, and why (and "run on branch `<x>`" if the user chose so);
   - **Critical**: each critical finding with its options, and `blocks: NN` where the reviewer said so; or "none";
   - **Rejected**: each rejected finding with its reason, or "none".
2. Fold left-overs instead of creating small items. A left-over belonging to an open `todo` item of the same folder
   and component is appended to that item as a checklist entry. A new item is written only if it is a full item's
   workload (per the sizing rules of `${CLAUDE_PLUGIN_ROOT}/templates/private/TEMPLATE.md`), with the next free
   number in the folder, a `todo` row, and its number added to the **Depends on** of the closing items. Anything else
   stays in the Log: the closing review collects it.
3. Move the item's row from **Open** to **Done**, even with critical findings: **Finished** is the current date and
   time (`date '+%F %H:%M'`), **Cost** is `—` (in auto mode the driver fills it in after the session; an
   interactive run leaves it). A Done table without a **Cost** column (an older backlog) gets one, `—` in its rows.
4. Commit with a conventional title for the item, following the profile's **Commits** section (with the
   Co-Authored-By trailer). Stage `git add -u`, then `git add` each file the coder listed as created. Leave any other
   untracked file unstaged and name it in the Log. If changes predated the run (step 0), stage only the files the
   coder listed (changed and created) instead, and say so. Never push.
5. **Blocks**: if a critical finding has `blocks:`, set the initiative's status to `blocked` in `INITIATIVES.md`
   (maintenance: none), write `blocked <item path> <the finding in one line>`, tell the user in one line, and stop.
   Interactive session: say "/labrat:gate decides what happens next".
6. Otherwise write `committed <item path> <N>`, N the number of critical findings in the Log (0 if none), and tell
   the user in one line: the commit, the number of critical and rejected findings ("see Log"), and the next
   runnable item or "backlog empty".

## 3. Docs update

For an item with `Kind: docs-update`. Its body names the components, or says "the components the initiative
touched": then list them following the profile's **Docs components** section (from
`git diff --name-only <main>...HEAD`, `<main>` the profile's `main-branch`). For each component, in turn:

1. Run `labrat-docs-facts <component>`. Skip the component if it reports no commits touching it since the README last
   changed and lists nothing the README gets wrong (the make targets, paths, links and variables under its
   headings).
2. Otherwise spawn `labrat:docs-updater` with the component and the initiative's folder (for a maintenance item:
   "maintenance run: no initiative"). Then run the checks for that component; on a failure, send it back to the same
   docs-updater with SendMessage, once.
3. Commit `docs(<component>): <initiative> documentation` (`maintenance documentation` for a maintenance item),
   staging only that component's docs (and the parts of `docs/` it changed), if anything changed.

Then fill in the Log in a few lines (the components updated, skipped, and any check still failing as critical), move
the row to **Done** (as in section 2 step 3), write `committed <item path> <N>` (N the failing checks noted as critical, else 0), and tell
the user in one line, as in section 2.

## 4. Technical review

For an item with `Kind: technical-review`. If its body says "review round N: commits since `<hash>`", pass that line
to the critic: it writes `review-N.md` instead of `review.md`.

1. Spawn `labrat:technical-critic` with the initiative's folder (`.private/initiatives/<initiative>`), and the round
   line if any.
2. Fill in the item's Log in one line: the date, the review file written, and its counts (`C`, `F`). Move the row to
   **Done** (as in section 2 step 3), and set the initiative's status in `INITIATIVES.md` to `gate`.
3. Write `gate <review file path>`. Auto mode: stop here (the user's session runs the gate). Interactive session:
   read `${CLAUDE_PLUGIN_ROOT}/skills/gate/SKILL.md` and follow it for this initiative.

## 5. Science review

For an item with `Kind: science-review`:

1. Spawn `labrat:scientific-critic` in initiative mode with the initiative's folder.
2. Fill in the item's Log in one line: the date, the file written (`science-review.md`), and its counts (`S`, `F`).
   Move the row to **Done** (as in section 2 step 3), and set the initiative's status to `gate`.
3. Write `gate <science review file path>`, then as in section 4 step 3.

Nothing in sections 4 and 5 is committed: everything is in `.private/`.

## 6. Dependabot updates

For an item with `Kind: deps` (the maintenance run queues one after its items):

1. Spawn `labrat:deps-updater` with: "Current branch mode: apply the open Dependabot updates on the current branch."
   It merges, fixes and commits each update itself, and never pushes. Its report is the call's result.
2. Run the checks for the components its table names as merged; a failure that its report does not explain is
   **critical** (it goes in the Log; nothing is undone).
3. Fill in the Log in a few lines: its table (update, component, merged / merged + fixed / pending / skipped, the
   note), the pending updates and what a human must decide under **Left over** (not critical), and any failing check
   under **Critical**.
4. Move the row to **Done** (as in section 2 step 3), write `committed <item path> <N>` (N the failing checks noted as
   critical, else 0), and tell the user in one line: the updates merged and pending.
