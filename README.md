# labrat 🐀

A [Claude Code](https://code.claude.com) plugin for building scientific software (libraries, simulation engines,
research tooling) with a team of agents, while you keep the decisions.

You plan an **initiative** with Claude in plan mode. labrat turns the plan into small backlog items, runs them
unattended on the initiative's branch (a coder and a reviewer per item, with automatic review rounds and a commit
each), and stops only when something needs you: a finding that would make later items build on a wrong base, a
broken environment, or the **review gates** at the end. There a technical critic, and optionally a scientific critic
who knows your field's literature, review the whole initiative, and you decide what happens to each finding.

```mermaid
flowchart LR
  plan["plan mode"] --> initiative["initiative<br/>(plan + items)"] --> autorun["/labrat:autorun"]
  autorun --> items["item ► item ► … ► docs"] --> technical["technical review"]
  items -- "finding that blocks<br/>later items" --> blocked["/labrat:gate"]
  blocked -- "continue, or a fix item first" --> autorun
  technical --> gate1["gate: C and F"]
  gate1 -- "appended work<br/>runs again" --> autorun
  gate1 --> science["optional<br/>science review"] --> gate2["gate: S and F"] --> merge["your tests, merge"]
```

## What you get

- **Unattended runs**: `/labrat:autorun` runs each item in a fresh headless session (small contexts), in the
  background of your session, and notifies you after each item (its commit, duration and cost; a click opens its
  session) and at the stop. It checks the branch first: it creates the initiative's branch from a clean main
  branch, or asks you.
- **Findings classified by the agent that read the code**: the reviewer tags each finding as a fix (sent back to the
  coder), or critical (logged for the gate), and marks the critical ones that **block** later items, which stops the
  run so you can decide before later items build on them.
- **Gates**: after each review, you decide the critical findings (`C`, or `S` for the science review) and where each
  follow-up (`F`) goes: appended to the initiative, maintenance, a future initiative, or dropped.
- **A scientific critic**: definitions, semantics, tests as evidence (independent oracles, seeded properties), the
  literature of your field, and the claims your docs make, per component's **Domain** notes.
- **One profile per repository** (`.claude/workflow.md`): components, preflight, critical and blocking criteria,
  environment failures, docs places, commit scopes. Everything else is generic and versioned here.
- **Shared rule sets**: Python, Rust, Vue, SQL, Docker, and numerics (seeds, tolerances, determinism, units,
  oracles), copied into `.claude/rules/labrat/` at session start, as the profile asks.

## Install

labrat is its own marketplace. Pin it per repository, in `.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "labrat": {
      "source": { "source": "git", "url": "https://github.com/AElOuassouli/labrat.git", "ref": "v0.7.0" }
    }
  },
  "enabledPlugins": { "labrat@labrat": true }
}
```

or, for yourself only:

```sh
claude plugin marketplace add AElOuassouli/labrat
claude plugin install labrat@labrat
```

Then, in the repository, run `/labrat:init`. It surveys the repository, asks about its scientific domains and its
rules, and writes the profile, the CLAUDE.md files, the settings, a `check.sh` and the `.private/` workspace. A
repository with an older, copied version of this workflow is migrated instead (`/labrat:migrate`).

## Upgrade

1. Let the current run finish or stop (no `labrat-autorun` running).
2. In the repository, point the marketplace at the new tag:

   ```sh
   claude plugin marketplace add AElOuassouli/labrat@v0.7.0 --scope project
   ```

   This rewrites the `ref` in `.claude/settings.json` and Claude Code's own record of the marketplace. Editing the
   `ref` by hand is not enough: `claude plugin marketplace update` refreshes from that record, which keeps the old
   tag, and the plugin then reports that it is already at the latest version. For a personal install, leave out
   `--scope project`.
3. `claude plugin update labrat@labrat --scope project` (without `--scope project` for a personal install).
4. Restart Claude Code in the repository: plugins, hooks and rules load at session start.
5. Run `/labrat:init check`: it reports what is stale and converts the files an older version wrote, with your
   approval. The [CHANGELOG](CHANGELOG.md) lists what each version changes.

To try an untagged version: `claude --plugin-dir /path/to/labrat`, and `LABRAT_PLUGIN_DIR=/path/to/labrat` for
`labrat-autorun`.

## Commands

| Command | What it does |
|---|---|
| `/labrat:init [new \| check]` | Set up or check a repository |
| `/labrat:migrate` | Turn a repository with an older, copied version of this workflow into a labrat one |
| `/labrat:autorun [initiative]` | Run the items unattended, then the gate in this session |
| `/labrat:run [initiative] [NN]` | Run one item in this session |
| `/labrat:gate [initiative]` | Decide on a review, or on a blocked run |
| `/labrat:close [initiative \| maintenance]` | After the merge: check it, delete the local branch, archive in `done/`, delete the logs |
| `/labrat:maintenance` | Check labrat's version, then run the maintenance backlog, the Dependabot updates and the docs update unattended on a branch of its own |
| `/labrat:docs-update <component>` | Bring a component's docs up to date, uncommitted |
| `/labrat:science-review <component> [topic]` | A scientific critique of a component, with ideas |
| `/labrat:deps [filter]` | Apply the Dependabot updates on a new branch |

Planning needs no command: in plan mode, Claude follows the `labrat:planning` skill.

The whole workflow, the item format, the statuses and what each agent does: [docs/WORKFLOW.md](docs/WORKFLOW.md).

## Settings of unattended runs

| Variable | Default | Effect |
|---|---|---|
| `LABRAT_MODEL` | `sonnet` | Model of each item session's orchestrator (it routes findings and reads no code); empty for your default model. The agents keep their own models |
| `LABRAT_MAX_BUDGET_USD` | `10` | Spending cap per item session; `0` for none |
| `LABRAT_MAX_ITEMS` | `20` | Item sessions per `labrat-autorun` call |
| `LABRAT_PERMISSION_MODE` | `auto` | Permission mode of the sessions (`dontAsk` for the allowlist only) |
| `LABRAT_ALLOWED_TOOLS` | | Extra allow rules, space-separated |
| `LABRAT_NOTIFY` | | `0` turns the desktop notifications off |
| `LABRAT_NOTIFY_ITEMS` | | `0` drops the notification after each item, keeping the one at the stop |
| `LABRAT_MAX_RESUMES` | `3` | Resumes of an item session that ended without writing its state, within the item's budget; `0` for none |
| `LABRAT_EXIT_GRACE` | `60` | Seconds a session may run on after writing its state before the driver stops it |
| `LABRAT_IDLE_TIMEOUT` | `1800` | Seconds without a write to a session's transcripts before the driver stops it (then resumes it); `0` for none |
| `LABRAT_CAFFEINATE` | `-i` | macOS: the flags of a `caffeinate` that keeps the Mac awake while the driver runs and exits with it, so the Mac may sleep once the run stops (at a gate, a blocked run, the end); `-is` also prevents system sleep on AC power, `0` turns it off. Closing the lid still sleeps, except on AC power with an external display |
| `LABRAT_DETACH` | | `0` keeps the driver attached to the process that started it (by default it survives that process closing) |
| `LABRAT_LEAN` | | `0` starts the sessions with your whole setup. By default they load no MCP server and only the built-in tools labrat uses, and leave your user settings (and the plugins they enable) out when the repository's `.claude/settings.json` enables labrat: that keeps each session's and agent's starting context small |

Each item session adds a row to `.private/usage.csv` (folder, item, session id, duration, cost, resumes, outcome), for
usage statistics; `/labrat:close` prints a closed folder's totals.

## Requirements

- Claude Code 2.1.330 or later (plugins with `bin/`, headless `--permission-prompts`, `--max-budget-usd`).
- `git`, `bash` (the macOS one is enough), `jq`. Desktop notifications on macOS (`terminal-notifier` optional: it
  adds the click that opens the session, and the project's picture, `.claude/labrat-icon.png`, if the repository
  has one).
- `labrat-autorun` finds `claude` on the PATH, else the binary of the VS Code extension; set `LABRAT_CLAUDE`
  otherwise.
- The repository must be a trusted workspace (open Claude Code there once and accept the trust dialog): headless
  sessions ignore the allow rules of an untrusted workspace's settings.

## What labrat never does

It never pushes, tags, releases or rewrites history: commits stay on your branch for you to review, push and merge.
`/labrat:init` writes only inside the repository and moves what it replaces to `.private/attic/` instead of
deleting it. The scientific critic is instructed to send only generic concept queries to the web, never code or
names from your repository.

## Development

`tests/run.sh` tests the scripts on fixture repositories (no dependencies beyond `git`, `jq` and `bash`).

## License

[MIT](LICENSE)
