---
name: science-review
description: Scientific critique of a component as a whole (or of one topic in it), with a comparison against the field and a brainstorm of ideas, written as a private note.
argument-hint: "<component> [topic]"
disable-model-invocation: true
---

Spawn `labrat:scientific-critic` in **component** mode with: `$ARGUMENTS` (the first word is the component, the
rest, if any, the topic). It writes `.private/notes/science-review-<date>[-<topic>].md` and changes nothing else.

When it reports:

1. Relay the note's path and its top three ideas, in a few lines.
2. **Follow-ups gate**: ask the user with AskUserQuestion where each follow-up goes, the critic's proposed
   destination first and marked "(Recommended)": **To plan** (a row in the To plan table of
   `.private/initiatives/INITIATIVES.md`), **Maintenance** (a `todo` item in `.private/maintenance/`, following
   `${CLAUDE_PLUGIN_ROOT}/templates/private/TEMPLATE.md`, numbered next counting its `done/` too, with a row in
   its BACKLOG.md), or **Drop**. Ask at most 4
   per question. Write only what the user chose.
