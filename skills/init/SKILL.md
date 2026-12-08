---
name: init
description: Set up a repository for labrat, or check an installed one after a labrat upgrade (and convert its files to the current formats). Surveys the repository, asks about its scientific domains and rules, and writes the profile, CLAUDE.md files, settings and the .private/ skeleton.
argument-hint: "[new | check]"
disable-model-invocation: true
allowed-tools: Bash(labrat-sync-rules:*), Bash(labrat-next-item:*)
---

You set up this repository for labrat. labrat's files are in `${CLAUDE_PLUGIN_ROOT}`: its templates in
`templates/claude/` (profile, CLAUDE.md files, settings, check.sh) and `templates/private/` (`.private/` skeleton,
item template), its rule sets in `rules/`. You write only inside this repository. Never overwrite a file without
showing what changes and asking; never delete: move what you replace to `.private/attic/claude-<date>/`.

Ask with AskUserQuestion, at most 4 questions per call, with your proposal first and marked "(Recommended)", each
question standing alone. Prefer proposing what the survey found to asking open questions.

## 0. Mode

`$ARGUMENTS`, or else by what you find:

- **check**: `.claude/workflow.md` exists and its `profile:` line is set → section 2.
- an older copied workflow config, with no profile (agents such as `.claude/agents/coder.md`, skills such as
  `.claude/skills/run/`, `.private/TEMPLATE.md`): say "run `/labrat:migrate`" and stop.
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
   - the `.private/` skeleton: `initiatives/INITIATIVES.md` and `maintenance/BACKLOG.md` from
     `templates/private/`, and the empty folders `plans/`, `notes/`, `logs/`;
   - the `.gitignore` entries chosen above.
4. Run `labrat-sync-rules --verbose`, then `.claude/bin/check.sh <one component>` as a dry run, and fix the script
   if it fails for a reason other than the code.
5. **Report** in at most 10 lines: the files written, the dry run's result, and what to do next: restart the session
   (the rules load at start), read `.claude/workflow.md`, then plan a first initiative in plan mode. Mention that a
   square PNG at `.claude/labrat-icon.png` shows on labrat's desktop notifications for this repository.

## 2. Check

After a labrat upgrade, or to verify a setup. Change nothing without asking.

- **Profile**: compare `.claude/workflow.md` with `templates/claude/workflow.md`: sections or header lines missing,
  placeholders `{…}` left, a `profile:` version older than the template's.
- **Rules**: every name on the `rules:` line exists in `${CLAUDE_PLUGIN_ROOT}/rules/`; `.claude/rules/labrat/`
  matches (`labrat-sync-rules --verbose` fixes it).
- **Scripts**: the commands the profile names exist and are executable (`.claude/bin/check.sh`, a preflight).
- **Settings**: the marketplace entry (and the `ref` it pins), `enabledPlugins`, and labrat's allow rules
  (`templates/claude/settings.json`, `labrat-branch` included) are present; no hook duplicates one labrat provides.
- **CLAUDE.md files**: references to what labrat removed (the `tester` agent: "Agents (coder, tester, …)" in the
  root's Tests section becomes "Agents (coder, reviewer, docs-updater)").
- **Formats** (what an older labrat wrote, converted to the current one):
  - `INITIATIVES.md` rows: each open row has a branch (propose `<type>-<slug>` for those without), and
    `labrat-next-item` finds the running initiative's next item (a row it cannot read is a format problem: show it).
  - `INITIATIVES_DONE.md` (before 0.2.0) and the `## Finished` section of `INITIATIVES.md` (before 0.6.0): the
    folders of their `merged` and `dropped` rows move to `.private/initiatives/done/`, each BACKLOG.md getting a
    `Closed: <status>` line; then the section (or the file, to the attic) goes. Their branches are left alone.
  - Closing items of open initiatives: a kind labrat no longer knows (`initiative-review` → `technical-review`);
    several `docs-update` items still work as they are (each names its component).
  - Review files waiting at a gate (initiative at `gate`) with the older **Left-overs** (`L…`) and **Next steps**
    (`N…`) sections: merge them into one **Follow-ups** list (`F1…`), keeping each element's proposed destination
    (a next step with none gets **to plan**), so the gate can ask about it.
  - Item Logs of open items with a **Blocking** line: fold it into the **Critical** line as `blocks: NN`.

Report the findings as a short list, then ask, for each group, whether to fix it (writing as in section 1, and moving
what is replaced to the attic).
