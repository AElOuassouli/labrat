---
name: migrate
description: Turn a repository that holds an older, copied version of this workflow (its own .claude/agents, skills and scripts) into a labrat repository, keeping what is specific to it.
disable-model-invocation: true
allowed-tools: Bash(labrat-sync-rules:*), Bash(labrat-next-item:*)
---

You migrate this repository to labrat. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`; read
`${CLAUDE_PLUGIN_ROOT}/skills/init/SKILL.md` once: its rules for writing (never overwrite without asking, never
delete: move to `.private/attic/claude-<date>/`), for asking, and its sections 1 and 2 apply here. You write only
inside this repository.

The repository holds an older copy of this workflow (it is where labrat came from). Make it a labrat repository
without losing what is specific to it.

1. **Inventory**: list the copied files (`.claude/agents/`, `.claude/skills/`, the generic scripts in `.claude/bin/`
   such as `next-item.sh`, `notify.sh`, `session-title.sh`, `docs-facts.sh`, `.private/TEMPLATE.md`,
   `.private/WORKFLOW.md`), the rules in `.claude/rules/`, the hooks in `.claude/settings.json`, and the open
   initiatives in `.private/initiatives/INITIATIVES.md`.
2. **Extract the specifics**: diff each copied file against labrat's version (`${CLAUDE_PLUGIN_ROOT}/agents/`,
   `skills/`, `bin/labrat-*`, `templates/private/TEMPLATE.md`) and sort every differing line:
   - workflow facts (preflight, integration run, critical criteria, environment failures, docs places, commit
     scopes, docs components, what cannot be appended) → the profile's sections;
   - rules: compare each `.claude/rules/<name>.md` with `${CLAUDE_PLUGIN_ROOT}/rules/<name>.md`; what labrat's set
     already says is dropped, the rest stays in a repository rule file `.claude/rules/<name>-local.md` (same `paths:`
     frontmatter), and `<name>` goes on the profile's `rules:` line;
   - facts a generic script cannot know (public names in `docs-facts.sh`) → an executable
     `.claude/bin/docs-facts-extra <component>`;
   - anything else: show it to the user and ask where it goes.
3. **Ask** only what the specifics don't answer: science review by default, the labrat source and tag, and the
   **Domain** parts missing from component CLAUDE.md files (as in section 1 of the init skill).
4. **Show the plan** in at most 15 lines (files moved to the attic, files written, CLAUDE.md edits), and ask once to
   go ahead.
5. **Apply**:
   - write `.claude/workflow.md`, the `-local` rule files and `docs-facts-extra`;
   - move the copied files to `.private/attic/claude-<date>/` (keeping their paths), and the replaced rule files;
   - in `.claude/settings.json`: add `extraKnownMarketplaces.labrat`, `enabledPlugins["labrat@labrat"]`, labrat's
     allow rules (`templates/claude/settings.json`); remove the hooks labrat now provides (notifications, session
     title) and the allow rules of moved scripts; keep everything else;
   - in the CLAUDE.md files: `/run` → `/labrat:run`, `/maintenance` → `/labrat:maintenance`, `/docs-update`,
     `/science-review`, `/deps` likewise; replace the **Planning** section with the line pointing to the
     `labrat:planning` skill (`templates/claude/CLAUDE-root.md`); point the workflow link to `.claude/workflow.md`;
     keep the repository's own rules;
   - `.private/WORKFLOW.md` → the attic, and a two-line `.private/README.md` pointing to labrat's
     `docs/WORKFLOW.md` and the profile;
   - each open initiative (`planning`, `running`, `review`): rename its closing `initiative-review` item's
     `Kind:` to `technical-review`; if it should end with a science review (ask, default from the profile), add a
     `science-review` item after it (numbered next, depending on it) and its row; add the `Science review:` line to
     its BACKLOG.md.
6. Run `labrat-sync-rules --verbose`, then follow the **Check** section of the init skill: it converts what the
   older copy wrote (review sections, Log lines, the done-initiatives file) to the current formats.
7. Report as in section 1 step 5 of the init skill, plus the attic's path.
