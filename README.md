# labrat

A [Claude Code](https://code.claude.com) plugin for building scientific software (libraries, simulation engines,
research tooling) with a team of agents, while you keep the decisions.

You plan an **initiative** with Claude in plan mode. labrat turns the plan into small backlog items, runs them
unattended (a coder, a tester and a reviewer per item, with automatic review rounds and a commit each), and stops
only when something needs you: a finding that would make later items build on a wrong base, a broken environment, or
the **review gates** at the end. There a technical critic, and optionally a scientific critic who knows your field's
literature, review the whole initiative, and you decide what happens to each finding.

```text
plan mode ──► initiative (plan + items) ──► /labrat:autorun ──► item ► item ► … ► docs ► technical review
                                                     │ blocking finding                          │
                                                     ▼                                           ▼
                                               /labrat:gate ◄────────────── gate: C and L ◄──────┘
                                                                               │ appended work → runs again
                                                                               ▼
                                                     optional science review ► gate: S ► final gate: N
```

## What you get

- **Unattended runs**: `/labrat:autorun` runs each item in a fresh headless session (small contexts, prompt cache
  friendly), in the background of your session, and notifies you at the stop.
- **Triage with a stop rule**: each review finding is fixed, logged as critical for the gate, rejected with a
  reason, or **blocking**, which stops the run so you can decide before later items build on it.
- **Staged gates**: critical findings and left-overs after each technical round; scientific findings after the
  optional science review; next steps once, at the final gate. Each element is asked about once.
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
      "source": { "source": "git", "url": "https://github.com/AElOuassouli/labrat.git", "ref": "v0.1.1" }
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
repository with an older copy of this workflow is adapted instead (`/labrat:init adapt`).

To upgrade, move the `ref` to a newer tag, run `claude plugin update labrat@labrat`, then `/labrat:init check`.

## Commands

| Command | What it does |
|---|---|
| `/labrat:init [new \| adapt \| check]` | Set up, adapt or check a repository |
| `/labrat:autorun [initiative]` | Run the items unattended, then the gate in this session |
| `/labrat:run [initiative] [NN]` | Run one item in this session |
| `/labrat:gate [initiative]` | Decide on a review, or on a blocked run |
| `/labrat:maintenance` | Solve the maintenance backlog and the Dependabot updates on a branch of its own |
| `/labrat:docs-update <component>` | Bring a component's docs up to date, uncommitted |
| `/labrat:science-review <component> [topic]` | A scientific critique of a component, with ideas |
| `/labrat:deps [filter]` | Apply the Dependabot updates on a new branch |

Planning needs no command: in plan mode, Claude follows the `labrat:planning` skill.

The whole workflow, the item format, the statuses and what each agent does: [docs/WORKFLOW.md](docs/WORKFLOW.md).

## Requirements

- Claude Code 2.1.330 or later (plugins with `bin/`, headless `--permission-prompts`, `--max-budget-usd`).
- `git`, `bash`, `jq`. Desktop notifications on macOS (`terminal-notifier` optional).
- `labrat-autorun` finds `claude` on the PATH, else the binary of the VS Code extension; set `LABRAT_CLAUDE`
  otherwise.
- The repository must be a trusted workspace (open Claude Code there once and accept the trust dialog): headless
  sessions ignore the allow rules of an untrusted workspace's settings.

## What labrat never does

It never pushes, tags, releases or rewrites history: commits stay on your branch for you to review, push and merge.
`/labrat:init` writes only inside the repository and moves what it replaces to `.private/attic/` instead of
deleting it. The scientific critic sends only generic concept queries to the web, never code or names from your
repository.

## License

[MIT](LICENSE)
