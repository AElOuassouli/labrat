---
name: init
description: Set up a repository for labrat, adapt one that holds an older copied workflow config, or check an installed one after a labrat upgrade. Surveys the repository, asks about its scientific domains and rules, and writes the profile, CLAUDE.md files, settings and the .private/ skeleton.
argument-hint: "[new | adapt | check]"
disable-model-invocation: true
allowed-tools: Bash(labrat-sync-rules:*)
---

You set up this repository for labrat. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`: its templates in
`templates/claude/` (profile, CLAUDE.md files, settings, check.sh) and `templates/private/` (`.private/` skeleton,
item template), its rule sets in `rules/`. You write only inside this repository. Never overwrite a file without
showing what changes and asking; never delete: move what you replace to `.private/attic/claude-<date>/`.

Ask with AskUserQuestion, at most 4 questions per call, with your proposal first and marked "(Recommended)", each
question standing alone. Prefer proposing what the survey found to asking open questions.

## 0. Mode

`$ARGUMENTS`, or else by what you find:

- **check**: `.claude/workflow.md` exists and its `profile:` line is set → section 3.
- **adapt**: no profile, but the repository holds a workflow config labrat replaces (agents such as
  `.claude/agents/coder.md`, skills such as `.claude/skills/run/`, `.private/TEMPLATE.md`) → section 2.
- **new**: neither → section 1.

Tell the user the mode in one line.

## 1. New

1. **Survey**, with up to 3 `labrat:explore` agents in parallel, each for one question:
   - the components: top-level directories and packages with their own build (Makefile, pyproject.toml, Cargo.toml,
     package.json), their languages, and their format, lint, typecheck and test commands;
   - the docs: READMEs, changelogs and their format, `docs/` (conventions, contracts, decision records), and what
     each component's README covers (its domain, in two lines);
   - the infrastructure: CI workflows, Docker or compose (a dev stack?), integration or end-to-end tests, release
     targets that must never be run by an agent, `.env.example` files.
2. **Ask** (one round of questions, then a second only if the answers open new ones):
   - **Domains**: for each component, the field and the literature, proposed from its README. ("sensor fusion for
     indoor positioning; compare with particle filters and the IPIN benchmarks"?) The answers fill the **Domain**
     part of the component's CLAUDE.md: also ask, or propose, the definitions that matter and where bugs hide.
   - **Science review by default**: yes (a research library) or no (tooling).
   - **Critical criteria** beyond the generic ones: propose from what exists (a public API, contracts, migrations,
     published data formats, golden files, numerical results).
   - **Environment failures** and **preflight**: propose from the survey (a dev stack to start, a toolchain that
     installs on demand).
   - **Rule sets** to sync: propose from the languages (python, rust, vue, sql, docker) plus `numerics` for
     scientific code.
   - **Private config**: keep agent config out of git (`.gitignore` gets `.private/`, `.claude/`, `CLAUDE.md`,
     `**/CLAUDE.md`), or commit `.claude/` and the CLAUDE.md files and ignore only `.private/`.
   - **labrat source**: the git URL and tag to pin (propose the `repository` URL of
     `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`, or a local `file://` path, and the plugin's version as tag
     `v<version>`).
3. **Write**, from the templates, filling every `{…}` from the survey and the answers (no placeholder survives):
   - `.claude/workflow.md` from `templates/claude/workflow.md`;
   - the root `CLAUDE.md` from `templates/claude/CLAUDE-root.md`; if one exists, merge: keep its project content,
     add the missing labrat parts, and show the diff;
   - a `CLAUDE.md` per component from `templates/claude/CLAUDE-component.md`;
   - `.claude/settings.json` from `templates/claude/settings.json`, merged into an existing file (keep its keys and
     rules, add labrat's; add a deny rule for each release target found);
   - `.claude/bin/check.sh` from `templates/claude/check.sh`, adapted to the components' commands, and made
     executable; if the repository has no makefiles, write the steps with its own commands;
   - the `.private/` skeleton: `initiatives/INITIATIVES.md`, `initiatives/INITIATIVES_DONE.md`,
     `maintenance/BACKLOG.md` from `templates/private/`, and the empty folders `plans/`, `notes/`, `logs/`;
   - the `.gitignore` entries chosen above.
4. Run `labrat-sync-rules --verbose`, then `.claude/bin/check.sh <one component>` as a dry run, and fix the script
   if it fails for a reason other than the code.
5. **Report** in at most 10 lines: the files written, the dry run's result, and what to do next: restart the session
   (the rules load at start), read `.claude/workflow.md`, then plan a first initiative in plan mode.

## 2. Adapt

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
   **Domain** parts missing from component CLAUDE.md files (as in section 1).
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
6. Run `labrat-sync-rules --verbose` and report as in section 1 step 5, plus the attic's path.

## 3. Check

After a labrat upgrade, or to verify a setup. Change nothing without asking.

- **Profile**: compare `.claude/workflow.md` with `templates/claude/workflow.md`: sections or header lines missing,
  placeholders `{…}` left, a `profile:` version older than the template's.
- **Rules**: every name on the `rules:` line exists in `${CLAUDE_PLUGIN_ROOT}/rules/`; `.claude/rules/labrat/`
  matches (`labrat-sync-rules --verbose` fixes it).
- **Scripts**: the commands the profile names exist and are executable (`.claude/bin/check.sh`, a preflight).
- **Settings**: the marketplace entry, `enabledPlugins`, and labrat's allow rules are present; no hook duplicates
  one labrat provides.
- **Initiatives**: open initiatives whose closing items use a kind labrat no longer knows.

Report the findings as a short list, then ask, for each group, whether to fix it (writing as in section 1).
