---
name: autorun
description: Run an initiative's items unattended in the background (a fresh headless session per item), then run its review gate here when the review is written, or explain why the run stopped.
argument-hint: "[initiative | maintenance]"
disable-model-invocation: true
allowed-tools: Bash(labrat-autorun:*), Bash(labrat-branch:*)
---

You drive `labrat-autorun` for `$ARGUMENTS` from this session, which stays small: you never read code, diffs or
item bodies here, only the state line and, at a stop, the files the gate needs.

## 1. Start

1. **Branch**, before anything runs unattended: run `labrat-branch $ARGUMENTS`. Exit 0: relay its line. Exit 1: ask
   one question with its line, options: **Switch to `<branch>`** (`git switch <branch>`; if the tree has changes,
   stop instead and tell the user to commit or stash them), **Create `<branch>` here** (`git switch -c <branch>`),
   **Stop**. The unattended sessions never switch branches, and the driver stops if the branch is still wrong.
2. Run `labrat-autorun $ARGUMENTS` with the Bash tool and `run_in_background: true`. It starts one headless
   `/labrat:run --auto` session per item, logs each one to `.private/logs/`, and exits at the first stop. You are
   called back when it exits: don't poll, don't sleep, don't read its log while it runs.
3. Tell the user in one line: what is running, that they will be notified after each item and at the stop, and
   that `.private/logs/autorun.log` shows the progress. Then end your turn.

The driver runs detached from this session: if this session closes, the run goes on (the notifications still come),
and `/labrat:autorun` later reports `already running (pid N)` until it stops. To stop it, `kill N`.

## 2. When it exits

Read the last line of its output and `.private/autorun.state`. Then, by the state's first word:

- `gate`: the review is written. Read `${CLAUDE_PLUGIN_ROOT}/skills/gate/SKILL.md` and follow it.
- `blocked`: a run stopped on a finding that blocks later items. Follow the same gate skill (its section A).
  For `maintenance` there is no gate: relay the item and the finding in two lines, and stop.
- `env`: an environment failure (or a wrong branch). Relay the cause in two lines and what the user should fix (for
  example start Docker, build the images), then stop. After the fix, `/labrat:autorun` resumes the `doing` item.
- `empty`: relay the reason in one line, then stop. If it names a draft, add that plan mode finishes it.
- anything else (a cap, a loop, a session that ended without a state even after the driver resumed it): relay the
  summary line, name the log file, and stop.

After a gate or a blocked decision, if the initiative is back to `running`, go to step 2 of section 1 again.
Otherwise stop with the gate's final line.
