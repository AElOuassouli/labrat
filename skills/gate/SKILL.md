---
name: gate
description: Decide on an initiative's review (critical and scientific findings, left-overs, and at the final gate the next steps), or on a blocked run. Appends items to the initiative when asked.
argument-hint: "[initiative]"
disable-model-invocation: true
---

You run the user's decisions for one initiative: `$ARGUMENTS`, or else the one whose status in
`.private/initiatives/INITIATIVES.md` is `gate` or `blocked`. If none is, say so and stop. "The folder" is
`.private/initiatives/<initiative>/`. You read only the folder's BACKLOG.md, the review file's numbered elements and
the item Logs named below: never code. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`.

Ask with AskUserQuestion: at most 4 questions per call, each with at most 4 options, the recommended option first
and marked "(Recommended)". Each question's text sums its element up in one line, so it stands alone.

## A. Blocked run (status `blocked`)

1. Read the **Blocking** line of the most recent item in the **Done** table of BACKLOG.md.
2. Tell the user in at most 3 lines: the item, the finding, and what it invalidates.
3. Ask one question, with these options:
   - **Continue**: the finding is accepted as it is; the later items run as planned.
   - **Append a fix item first**: an item (section C step 1, from the finding and the user's notes) that the
     invalidated items now depend on: add its number to their **Depends on**.
   - **Pause**: nothing changes; the initiative stays `blocked`.
   (`Other` lets the user rewrite a later item: apply what they say to that item's file.)
4. Unless paused, set the initiative to `running`. Add one line to that item's Log with the decision. Then go to
   section D.

## B. Review gate (status `gate`)

The review file is the one named in the Log of the most recent review item (`technical-review`,
`initiative-review` or `science-review`) in the **Done** table.

1. **Critical findings** (`C…` of a technical review, `S…` of a science review): one question each. Options: the
   critic's options (recommended first, at most 3), then **To plan**. An option that changes nothing (keep as is)
   only goes in the Log; any other chosen option becomes an appended element (section C), applied as described.
2. **Left-overs** (`L…`, technical review only): first one question: "Accept the critic's proposed destination for
   all left-overs?" with the list in the question (`L1 → maintenance, L2 → drop, …`), and the options **Accept all**
   and **Choose one by one**. One by one: one question per left-over, options **Append**, **Maintenance**,
   **To plan**, **Drop**. A destination means:
   - **Append**: an appended element (section C).
   - **Maintenance**: a `todo` item in `.private/maintenance/`, following
     `${CLAUDE_PLUGIN_ROOT}/templates/private/TEMPLATE.md`, numbered next, with a row in its BACKLOG.md.
   - **To plan**: a row in the To plan table of `INITIATIVES.md`, with the element and "from `<initiative>`
     review".
   - **Drop**: only the Log.
3. If any element was appended, do section C, then section D. Otherwise:
   - if a `science-review` item is still `todo` in BACKLOG.md: set the initiative to `running` (the science review
     runs next) and go to section D;
   - otherwise this is the **final gate**: go to step 4.
4. **Next steps** (final gate only): the `N…` list of this review file, which is complete. One question per next
   step, options **To plan**, **Maintenance**, **Ignore** (destinations as in step 2). The science review's **Next
   questions** are not asked about. Then set the initiative to `review`.
5. Add to the review item's Log one line per destination: the element numbers dropped or kept as is, to plan, to
   maintenance, and appended (with the new item numbers).

## C. Append

1. Write the appended elements as items following the item template, numbered next in the folder. Group the
   elements of one component into one item (a sweep item if they are unrelated fixes), per the template's sizing
   rules, rather than one item per element. A finding's item applies the option the user chose (or their notes).
   Each item is self-contained from the review file's text and its `path:line` references: you still read no code.
   If the profile (`.claude/workflow.md`) says some change cannot be appended (it waits for a release, for
   example), it goes to To plan instead: say so.
2. Then the closing items, each depending on all the new items: a `Kind: docs-update` item for each component the
   new items touch, then a `Kind: technical-review` item whose body is the line "review round N: commits since
   `<hash>`", with `<hash>` from `git rev-parse --short HEAD` now and N the next round (2 after `review.md`). Never
   a new science review: if a `science-review` item is still `todo`, add the new technical-review's number to its
   **Depends on** instead.
3. Add their rows as `todo` to the Open table of BACKLOG.md, and set the initiative to `running`.

## D. Finish

Tell the user in one line: where the elements went (or the blocked decision), and the initiative's status. Then:

- `running`: "next: /labrat:autorun (or /labrat:run)". If you were started by `/labrat:autorun`, it restarts the
  driver itself.
- `review`: "the initiative waits for your manual tests: the steps are in `<review file>`, then push and merge".
- `blocked` (paused): nothing runs until `/labrat:gate` is called again.

There is nothing to commit: everything is in `.private/`.
