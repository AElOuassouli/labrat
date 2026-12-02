---
name: autorun
description: Run an initiative's items unattended in the background (a fresh headless session per item), then run its review gate here when the review is written, or explain why the run stopped.
argument-hint: "[initiative | maintenance]"
disable-model-invocation: true
allowed-tools: Bash(labrat-autorun:*)
---

You drive `labrat-autorun` for `$ARGUMENTS` from this session, which stays small: you never read code, diffs or
item bodies here, only the state line and, at a stop, the files the gate needs.

## 1. Start

1. Run `labrat-autorun $ARGUMENTS` with the Bash tool and `run_in_background: true`. It starts one headless
   `/labrat:run --auto` session per item, logs each one to `.private/logs/`, and exits at the first stop. You are
   called back when it exits: don't poll, don't sleep, don't read its log while it runs.
2. Tell the user in one line: what is running, that they will be notified at the stop, and that
   `.private/logs/autorun.log` shows the progress. Then end your turn.

## 2. When it exits

Read the last line of its output and `.private/autorun.state`. Then, by the state's first word:

- `gate`: the review is written. Read `${CLAUDE_PLUGIN_ROOT}/skills/gate/SKILL.md` and follow it.
- `blocked`: a run stopped on a blocking finding. Follow the same gate skill (its section A).
- `env`: an environment failure. Relay the cause in two lines and what the user should fix (for example start
  Docker, build the images), then stop. After the fix, `/labrat:autorun` resumes the `doing` item.
- `empty`: relay the reason in one line, then stop.
- anything else (a cap, a loop, a session that ended without a state): relay the summary line, name the log file,
  and stop.

After a gate or a blocked decision, if the initiative is back to `running`, go to step 1 again. Otherwise stop with
the gate's final line.
