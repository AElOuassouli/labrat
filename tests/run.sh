#!/usr/bin/env bash
# Tests for labrat's scripts, on fixture repositories in a temporary folder. No dependencies beyond git, jq, bash.
# Usage: tests/run.sh
set -uo pipefail
labrat=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
bin=$labrat/bin
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export LABRAT_NOTIFY=0
passed=0 failed=0

check() { # name, expected, actual
  if [ "$2" = "$3" ]; then passed=$((passed + 1)); else
    failed=$((failed + 1)); printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$1" "$2" "$3"
  fi
}

# A repository with a profile, a manifest and one initiative `foo` (branch feat-foo).
# Usage: repo <name> <manifest initiative cell> <status>; then rows with backlog_row.
repo() {
  local dir=$work/$1
  mkdir -p "$dir/.private/initiatives/foo" "$dir/.private/maintenance" "$dir/.claude"
  cd "$dir" || exit 1
  git init -q -b main
  printf '.private/\n' >.gitignore
  printf 'profile: 1\nmain-branch: main\nrules: numerics\n' >.claude/workflow.md
  git add -A && git commit -qm init
  cat >.private/initiatives/INITIATIVES.md <<EOF
# Initiatives

| Initiative | Status | Branch | Goal |
| --- | --- | --- | --- |
| $2 | $3 | \`feat-foo\` | g |

## To plan

| Initiative | Description |
| --- | --- |
| running | not a row of the table above |
EOF
  printf '## Open\n\n| # | Item | Component | Status | Depends on | Summary |\n|---|---|---|---|---|---|\n' \
    >.private/initiatives/foo/BACKLOG.md
}
backlog_row() { # number, item cell, status, dependencies
  local file=.private/initiatives/foo/BACKLOG.md
  printf '| %s | %s | core | %s | %s | s |\n' "$1" "$2" "$3" "$4" >>"$file"
}
done_section() { printf '\n## Done\n\n| # | Item | Component | Finished | Cost | Summary |\n|---|---|---|---|---|---|\n' >>.private/initiatives/foo/BACKLOG.md; }
done_row() { printf '| %s | %s | core | 2026-12-01 10:00 | — | s |\n' "$1" "$2" >>.private/initiatives/foo/BACKLOG.md; }
item() { touch ".private/initiatives/foo/$1"; }

# --- labrat-next-item

repo plain foo running
item 01-core-a.md; item 02-core-b.md
backlog_row 01 01-core-a.md todo ""
backlog_row 02 02-core-b.md todo 01
check "next-item: plain cells" ".private/initiatives/foo/01-core-a.md" "$("$bin"/labrat-next-item)"

repo linked "[foo](foo/)" running
item 01-core-a.md
backlog_row 01 "[01-core-a.md](01-core-a.md)" todo ""
check "next-item: link cells" ".private/initiatives/foo/01-core-a.md" "$("$bin"/labrat-next-item)"

repo fallback foo running
item 01-core-a.md
backlog_row 01 "core a" todo ""
check "next-item: cell names no file, falls back to NN-*.md" ".private/initiatives/foo/01-core-a.md" "$("$bin"/labrat-next-item)"

repo missing foo running
backlog_row 01 "core a" todo ""
out=$("$bin"/labrat-next-item); status=$?
check "next-item: no item file exits 1" "1" "$status"
case "$out" in *"no item file"*) out=ok ;; esac
check "next-item: no item file never prints a folder" "ok" "$out"

repo doing foo running
item 01-core-a.md; item 02-core-b.md
backlog_row 01 01-core-a.md todo ""
backlog_row 02 02-core-b.md doing ""
check "next-item: doing first" ".private/initiatives/foo/02-core-b.md" "$("$bin"/labrat-next-item)"

repo deps foo running
item 01-core-a.md; item 02-core-b.md; item 03-core-c.md
backlog_row 02 02-core-b.md todo 01
backlog_row 03 03-core-c.md todo "01, 02"
done_section; done_row 01 01-core-a.md
check "next-item: dependencies in Done" ".private/initiatives/foo/02-core-b.md" "$("$bin"/labrat-next-item)"

repo unmet foo running
item 02-core-b.md
backlog_row 02 02-core-b.md todo 01
check "next-item: unmet dependency" "02 blocked by 01" "$("$bin"/labrat-next-item)"

repo gate foo gate
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
check "next-item: gate holds the queue" "foo waits at its review gate: /labrat:gate" "$("$bin"/labrat-next-item)"

repo blocked foo blocked
check "next-item: blocked holds the queue" "foo is blocked: see its BACKLOG.md and the last item's Log" "$("$bin"/labrat-next-item)"

repo planning foo planning
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
check "next-item: the only planning initiative" ".private/initiatives/foo/01-core-a.md" "$("$bin"/labrat-next-item)"

repo draft foo draft
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
out=$("$bin"/labrat-next-item); status=$?
check "next-item: a draft is never picked" "1|no running or planning initiative; drafts (finish them in plan mode): foo" \
  "$status|$out"
out=$("$bin"/labrat-next-item foo); status=$?
check "next-item: a named draft is refused" "1|foo is a draft: finish its plan in plan mode" "$status|$out"
out=$("$bin"/labrat-next-item foo 01); status=$?
check "next-item: a draft's NN is refused" "1" "$status"
out=$("$bin"/labrat-next-item .private/initiatives/foo/01-core-a.md); status=$?
check "next-item: a draft's item path is refused" "1|foo is a draft: finish its plan in plan mode" "$status|$out"
mkdir -p .private/initiatives/bar && touch .private/initiatives/bar/01-core-z.md
printf '## Open\n\n| # | Item | Component | Status | Depends on | Summary |\n|---|---|---|---|---|---|\n| 01 | 01-core-z.md | core | todo |  | s |\n' \
  >.private/initiatives/bar/BACKLOG.md
awk '{ print } /^\| foo \| draft/ { print "| bar | planning | `feat-bar` | g |" }' .private/initiatives/INITIATIVES.md \
  >"$work/manifest" && mv "$work/manifest" .private/initiatives/INITIATIVES.md
check "next-item: a planning initiative beside a draft" ".private/initiatives/bar/01-core-z.md" "$("$bin"/labrat-next-item)"

repo explicit foo running
item 01-core-a.md; item 12-core-l.md
check "next-item: explicit NN" ".private/initiatives/foo/12-core-l.md" "$("$bin"/labrat-next-item foo 12)"

repo empty foo running
check "next-item: backlog empty" "backlog empty: foo" "$("$bin"/labrat-next-item)"

repo maintenance foo running
printf '## Open\n\n| # | Item | Component | Status | Depends on | Summary |\n|---|---|---|---|---|---|\n| 03 | 03-core-m.md | core | todo | | s |\n' \
  >.private/maintenance/BACKLOG.md
touch .private/maintenance/03-core-m.md
check "next-item: maintenance" ".private/maintenance/03-core-m.md" "$("$bin"/labrat-next-item maintenance)"

repo templates foo running
cp "$labrat/templates/private/INITIATIVES.md" .private/initiatives/INITIATIVES.md
cp "$labrat/templates/private/BACKLOG.md" .private/initiatives/foo/BACKLOG.md
check "next-item: the templates' example rows are not rows" "no running or planning initiative" "$("$bin"/labrat-next-item)"
check "next-item: the BACKLOG template's example row is not a row" "backlog empty: foo" "$("$bin"/labrat-next-item foo)"

# --- labrat-branch

repo branch-on foo running
git switch -q -c feat-foo
check "branch: already on it" "on feat-foo" "$("$bin"/labrat-branch)"

repo branch-create foo running
check "branch: created from a clean main (no upstream)" "created feat-foo from main" "$("$bin"/labrat-branch)"
check "branch: now on it" "feat-foo" "$(git branch --show-current)"

repo branch-switch foo running
git branch feat-foo
check "branch: switched to an existing branch" "switched to feat-foo" "$("$bin"/labrat-branch foo)"

repo branch-pull foo running
git clone -q --bare . "$work/branch-pull-origin.git"
git remote add origin "$work/branch-pull-origin.git" && git fetch -q origin && git branch -q -u origin/main
rm -rf "$work/branch-pull-origin.git"
check "branch: pull fails, goes on from local main" "created feat-foo from main (pull failed: from the local main)" "$("$bin"/labrat-branch)"

repo branch-dirty foo running
touch stray.txt
out=$("$bin"/labrat-branch); status=$?
check "branch: dirty main asks" "1|main has uncommitted changes, the branch of foo is feat-foo" "$status|$out"

repo branch-other foo running
git switch -q -c other
out=$("$bin"/labrat-branch); status=$?
check "branch: another branch asks" "1|on other, the branch of foo is feat-foo" "$status|$out"

repo branch-none foo running
sed -i.bak 's/`feat-foo`/ /' .private/initiatives/INITIATIVES.md
out=$("$bin"/labrat-branch); status=$?
check "branch: no branch named asks" "1|no branch for foo in .private/initiatives/INITIATIVES.md" "$status|$out"

repo branch-draft foo draft
out=$("$bin"/labrat-branch foo); status=$?
check "branch: a draft gets no branch" "1|foo is a draft: finish its plan in plan mode|no" \
  "$status|$out|$(git show-ref --verify --quiet refs/heads/feat-foo && echo yes || echo no)"

repo branch-gate foo gate
git switch -q -c feat-foo
check "branch: an initiative at gate" "on feat-foo" "$("$bin"/labrat-branch)"

repo branch-maint foo running
today=$(date +%F)
check "branch: maintenance creates its branch from a clean main" "created chore-maintenance-$today from main" \
  "$("$bin"/labrat-branch maintenance)"
check "branch: maintenance on its branch" "on chore-maintenance-$today" "$("$bin"/labrat-branch maintenance)"
git switch -q main
check "branch: maintenance numbers a second branch of the day" "created chore-maintenance-$today-2 from main" \
  "$("$bin"/labrat-branch maintenance)"
git switch -q -c other
out=$("$bin"/labrat-branch maintenance); status=$?
check "branch: maintenance from another branch asks" \
  "1|on other, maintenance runs on a chore-maintenance-<date> branch from main" "$status|$out"

repo maintenance-archived foo running
mkdir -p .private/maintenance/done
printf '## Open\n\n| # | Item | Component | Status | Depends on | Summary |\n|---|---|---|---|---|---|\n| 04 | 04-core-n.md | core | todo | 03 | s |\n' \
  >.private/maintenance/BACKLOG.md
touch .private/maintenance/04-core-n.md .private/maintenance/done/03-core-m.md
check "next-item: a dependency archived in done/ is done" ".private/maintenance/04-core-n.md" \
  "$("$bin"/labrat-next-item maintenance)"

# --- labrat-close

export LABRAT_GH=false
close_fixture() { # name: initiative foo with branch feat-foo holding one commit, logs and usage rows
  repo "$1" foo review
  printf '# Backlog: foo\n\nScience review: no\n\n## Open\n' >.private/initiatives/foo/BACKLOG.md
  git switch -q -c feat-foo && echo x >x.txt && git add x.txt && git commit -qm "feat: x" && git switch -q main
  mkdir -p .private/logs
  touch .private/logs/20261201-100000-foo-01.json .private/logs/20261201-100000-foo-01-resume1.json \
    .private/logs/20261201-100000-foo-01.err .private/logs/20261201-110000-foo-bar-01.json
  printf '%s\n' "2026-12-01 10:00:00 start .private/initiatives/foo/01-core-a.md" \
    "2026-12-01 11:00:00 start .private/initiatives/foo-bar/01-core-a.md" >.private/logs/autorun.log
  printf '%s\n' "finished,folder,item,session,duration_s,cost_usd,resumes,outcome" \
    "2026-12-01 10:30:00,foo,01-core-a.md,s1,1800,1.5000,0,committed" \
    "2026-12-01 11:30:00,foo-bar,01-core-a.md,s2,600,2.0000,0,committed" \
    "2026-12-01 12:00:00,foo,02-core-b.md,s3,1200,1.0000,1,gate" >.private/usage.csv
}

close_fixture close-merged
git merge -q --no-ff -m "merge feat-foo" feat-foo
git switch -q feat-foo
out=$("$bin"/labrat-close foo); status=$?
check "close: merged exits 0" "0" "$status"
check "close: back on main" "main" "$(git branch --show-current)"
check "close: the local branch is deleted" "no" "$(git show-ref --verify --quiet refs/heads/feat-foo && echo yes || echo no)"
check "close: the folder moved to done/" "no|yes" \
  "$([ -d .private/initiatives/foo ] && echo yes || echo no)|$([ -f .private/initiatives/done/foo/BACKLOG.md ] && echo yes)"
check "close: the Closed line" "Closed: merged $(date +%F)" "$(grep '^Closed:' .private/initiatives/done/foo/BACKLOG.md)"
check "close: the manifest row is gone" "no" "$(grep -q '| foo |' .private/initiatives/INITIATIVES.md && echo yes || echo no)"
check "close: the manifest keeps its other tables" "yes" "$(grep -q '^## To plan' .private/initiatives/INITIATIVES.md && echo yes)"
check "close: the folder's logs are deleted, the others kept" "20261201-110000-foo-bar-01.json" \
  "$(cd .private/logs && ls *.json *.err 2>/dev/null)"
check "close: the journal keeps the other folders' lines" "1|foo-bar" \
  "$(grep -c . .private/logs/autorun.log)|$(grep -oE 'foo-bar' .private/logs/autorun.log)"
check "close: the totals" "closed foo (merged): 2 sessions, 50 min, \$2.50" "$(printf '%s\n' "$out" | tail -1)"

close_fixture close-unmerged
out=$("$bin"/labrat-close foo); status=$?
check "close: not merged asks" "1|merge of feat-foo not found on main" "$status|$(printf '%s\n' "$out" | tail -1)"
check "close: not merged changes nothing" "yes|yes|3" \
  "$([ -d .private/initiatives/foo ] && echo yes)|$(git show-ref --verify --quiet refs/heads/feat-foo && echo yes)|$(ls .private/logs | grep -c json)"

close_fixture close-squash
git merge -q --squash feat-foo >/dev/null && git commit -qm "feat: x (squash)"
out=$("$bin"/labrat-close foo --confirmed); status=$?
check "close: confirmed squash merge closes" "0|yes" "$status|$([ -d .private/initiatives/done/foo ] && echo yes)"
check "close: a squash-merged branch is kept, never -D" "yes" "$(git show-ref --verify --quiet refs/heads/feat-foo && echo yes)"
check "close: the kept branch is named" "yes" "$(printf '%s\n' "$out" | grep -q '^kept the local branch feat-foo' && echo yes)"

close_fixture close-dropped
out=$("$bin"/labrat-close foo --dropped); status=$?
check "close: dropped" "0|Closed: dropped $(date +%F)" "$status|$(grep '^Closed:' .private/initiatives/done/foo/BACKLOG.md)"

repo close-draft foo draft
sed -i.bak 's/`feat-foo`/—/' .private/initiatives/INITIATIVES.md && rm -f .private/initiatives/INITIATIVES.md.bak
out=$("$bin"/labrat-close foo); status=$?
check "close: a draft with no branch closes as dropped" "0|Closed: dropped $(date +%F)" \
  "$status|$(grep '^Closed:' .private/initiatives/done/foo/BACKLOG.md)"

close_fixture close-dirty
touch stray.txt
out=$("$bin"/labrat-close foo); status=$?
check "close: a dirty tree asks" "1|uncommitted changes: commit or stash them first" "$status|$out"

repo close-maint foo running
cat >.private/maintenance/BACKLOG.md <<'EOF2'
# Backlog: maintenance

## Open

| # | Item | Component | Status | Depends on | Summary |
|---|---|---|---|---|---|
| 05 | 05-core-e.md | core | todo | | s |

## Done

| # | Item | Component | Finished | Cost | Summary |
|---|---|---|---|---|---|
| 03 | 03-core-c.md | core | 2026-12-01 10:00 | $1.00 | s |
| 04 | [04-core-d.md](04-core-d.md) | core | 2026-12-01 11:00 | — | s |
EOF2
touch .private/maintenance/03-core-c.md .private/maintenance/04-core-d.md .private/maintenance/05-core-e.md
git switch -q -c chore-maintenance-2026-12-01 && echo y >y.txt && git add y.txt && git commit -qm "chore: y"
git switch -q main && git merge -q --no-ff -m "merge maintenance" chore-maintenance-2026-12-01
out=$("$bin"/labrat-close maintenance); status=$?
check "close: maintenance exits 0" "0" "$status"
check "close: maintenance done items move to done/" "03-core-c.md 04-core-d.md" "$(ls .private/maintenance/done | xargs)"
check "close: maintenance open items stay" "05-core-e.md" "$(cd .private/maintenance && ls [0-9]*.md)"
check "close: maintenance Done rows are removed, Open rows kept" "1" "$(grep -c '^| [0-9]' .private/maintenance/BACKLOG.md)"
check "close: maintenance branch deleted" "no" \
  "$(git show-ref --verify --quiet refs/heads/chore-maintenance-2026-12-01 && echo yes || echo no)"

# --- labrat-version-check

installed=$(jq -r .version "$labrat/.claude-plugin/plugin.json")
tagged() { # tags...: a bare repository with those tags; prints its path
  local dir=$work/tags-$RANDOM
  git init -q -b main "$dir" && git -C "$dir" commit -q --allow-empty -m init
  for tag in "$@"; do git -C "$dir" tag "$tag"; done
  echo "$dir"
}
out=$(LABRAT_REPOSITORY=$(tagged v0.1.0 "v$installed" v1.0.0-rc1) "$bin"/labrat-version-check); status=$?
check "version-check: up to date" "0|labrat up to date (v$installed)" "$status|$out"
out=$(LABRAT_REPOSITORY=$(tagged v0.1.0 "v$installed" v99.0.0 v9.10.0) "$bin"/labrat-version-check); status=$?
check "version-check: a newer version" "1|labrat v$installed installed, v99.0.0 available" "$status|$out"
out=$(LABRAT_REPOSITORY=$work/nowhere "$bin"/labrat-version-check); status=$?
check "version-check: unreachable never blocks" "0|labrat v$installed installed: could not reach $work/nowhere, not checked" \
  "$status|$out"

# --- labrat-guard-git

guard() { # agent_type, command; prints the exit code
  jq -cn --arg a "$1" --arg c "$2" '{tool_name: "Bash", tool_input: {command: $c}} + (if $a == "" then {} else {agent_type: $a} end)' |
    "$bin"/labrat-guard-git 2>/dev/null
  echo $?
}
for case in \
  "2|coder|git commit -m x" \
  "2|labrat:coder|git add -A && git commit -qm x" \
  "2|coder|git -C sub -c user.name=x commit -m x" \
  "2|coder|sh -c \"git commit -m x\"" \
  "2|coder|echo \$(git stash)" \
  "2|coder|/usr/bin/git push origin main" \
  "2|docs-updater|git reset --soft HEAD~1" \
  "2|reviewer|git checkout -- file.py" \
  "2|coder|git branch -D old" \
  "0|coder|git status --porcelain" \
  "0|reviewer|git diff -- src/commit.py" \
  "0|reviewer|git log --grep commit --format=%B" \
  "0|coder|git branch --show-current" \
  "0|coder|.claude/bin/check.sh core" \
  "0||git commit -m orchestrator" \
  "0|deps-updater|git merge --no-ff --no-commit origin/dependabot/x" \
  "0|labrat:deps-updater|git commit --no-edit" \
  "0|Explore|git commit -m other-plugin"; do
  expected=${case%%|*}; rest=${case#*|}; agent=${rest%%|*}; command=${rest#*|}
  check "guard-git: [${agent:-main}] $command" "$expected" "$(guard "$agent" "$command")"
done

# --- labrat-sync-rules

repo rules foo running
mkdir -p .claude/rules/labrat && echo old >.claude/rules/labrat/rust.md
CLAUDE_PROJECT_DIR=$PWD "$bin"/labrat-sync-rules
check "sync-rules: copies the named set" "yes" "$(cmp -s "$labrat/rules/numerics.md" .claude/rules/labrat/numerics.md && echo yes)"
check "sync-rules: removes the others" "no" "$([ -f .claude/rules/labrat/rust.md ] && echo yes || echo no)"

# --- labrat-docs-facts: Unreleased entries, subsections included, under either heading style

changelog_entries() { # changelog text → the count docs-facts reports
  local dir=$work/facts-$RANDOM
  mkdir -p "$dir/core" && cd "$dir" || exit 1
  git init -q -b main
  printf '# core\n' >core/README.md
  printf '%s\n' "$1" >core/CHANGELOG.md
  git add -A && git commit -qm init
  "$bin"/labrat-docs-facts core | sed -n 's/^== CHANGELOG Unreleased entries: //p'
}
check "docs-facts: '# Unreleased' with '## Added' subsections" "3" "$(changelog_entries '# Changelog

# Unreleased

## Added

- a
- b

## Fixed

- c

# 1.0.0

## Added

- old')"
check "docs-facts: '## [Unreleased]' with '### Added' subsections" "2" "$(changelog_entries '# Changelog

## [Unreleased]

### Added

- a

### Fixed

- b

## [1.0.0] - 2026-01-01

- old')"
check "docs-facts: empty Unreleased" "0" "$(changelog_entries '# Changelog

## [Unreleased]

## [1.0.0] - 2026-01-01

- old')"

# --- labrat-autorun, with a fake claude that writes a chosen state line per session

fake=$work/fake-claude
export CLAUDE_CONFIG_DIR=$work/claude-config
cat >"$fake" <<'EOF'
#!/usr/bin/env bash
# Writes the next line of $FAKE_STATES as the session's state; `move` also moves the row to Done; `commit` moves it
# and commits "feat: item <NN>" with one critical finding; `none` (or no line left) writes no state; `hang` writes
# `committed x` and does not exit; `idle` writes its transcript once, then neither a state nor anything else.
n=$(cat "$FAKE_COUNT" 2>/dev/null || echo 0); n=$((n + 1)); echo "$n" >"$FAKE_COUNT"
echo "$*" >>"$FAKE_ARGS"
echo "background=${CLAUDE_CODE_DISABLE_BACKGROUND_TASKS:-}" >>"$FAKE_ARGS"
line=$(sed -n "${n}p" "$FAKE_STATES")
item=$(printf '%s' "$*" | grep -oE 'run --auto [^ ]+ [0-9]+' | awk '{print $4}')
id=$(printf '%s' "$*" | grep -oE -- '--(session-id|resume) [^ ]+' | head -1 | awk '{print $2}')
grep -E "^\| $item " .private/initiatives/foo/BACKLOG.md | head -1 | awk -F'|' '{gsub(/ /, "", $5); print $5}' \
  >>"$work_rows"
move() {
  sed -E -i.bak "/^\| $item /s/\| (todo|doing) \|/| done-moved |/" .private/initiatives/foo/BACKLOG.md
  printf '| %s | x | core | 2026-12-07 10:00 | — | s |\n' "$item" >>.private/initiatives/foo/BACKLOG.md
}
case "$line" in
  move) move; echo "committed x" >.private/autorun.state ;;
  commit) move; echo "$item" >>work.txt; git add work.txt; git commit -qm "feat: item $item"
          echo "committed x 1" >.private/autorun.state ;;
  hang) move; echo "committed x" >.private/autorun.state; exec sleep 60 ;;
  idle) dir=$CLAUDE_CONFIG_DIR/projects/$(pwd -P | sed 's/[^A-Za-z0-9]/-/g'); mkdir -p "$dir"
        echo '{}' >"$dir/$id.jsonl"; exec sleep 60 ;;
  slow) sleep 3; echo "gate r" >.private/autorun.state ;;
  none|"") ;;
  *) echo "$line" >.private/autorun.state ;;
esac
echo "{\"session_id\":\"$id\",\"total_cost_usd\":1.8}"
EOF
sed -i.bak "s|\$work_rows|$work/rows|" "$fake"
chmod +x "$fake"
autorun() { # states...; prints exit code
  printf '%s\n' "$@" >"$work/states"; rm -f "$work/count" "$work/args" "$work/rows"
  FAKE_STATES=$work/states FAKE_COUNT=$work/count FAKE_ARGS=$work/args LABRAT_CLAUDE=$fake \
    "$bin"/labrat-autorun >/dev/null 2>&1
  echo $?
}

repo autorun-gate foo running
git switch -q -c feat-foo
item 01-core-a.md; item 02-core-b.md
backlog_row 01 01-core-a.md todo ""
backlog_row 02 02-core-b.md todo 01
done_section
check "autorun: committed then gate exits 0" "0" "$(autorun move "gate review.md")"
check "autorun: the Done row gets the session's cost" "| 01 | x | core | 2026-12-07 10:00 | \$1.80 | s |" \
  "$(grep '^| 01 | x ' .private/initiatives/foo/BACKLOG.md)"
check "autorun: two sessions" "2" "$(cat "$work/count")"
check "autorun: passes the default model and budget" "yes" \
  "$(grep -q -- '--model sonnet' "$work/args" && grep -q -- '--max-budget-usd 10' "$work/args" && echo yes)"
check "autorun: no branch-moving rule in the allowlist" "no" "$(grep -q 'git switch' "$work/args" && echo yes || echo no)"
check "autorun: no merge rule outside maintenance" "no" "$(grep -q 'git merge:' "$work/args" && echo yes || echo no)"
check "autorun: lean sessions, no MCP server and labrat's tools only" "yes" \
  "$(grep -q -- '--strict-mcp-config' "$work/args" &&
     grep -q -- '--tools Bash,Read,Edit,Write,Grep,Glob,Agent,SendMessage,WebSearch,WebFetch' "$work/args" && echo yes)"
check "autorun: user settings kept when the repository doesn't enable labrat" "no" \
  "$(grep -q -- '--setting-sources' "$work/args" && echo yes || echo no)"
check "autorun: usage.csv has a header and a row per item" "3" "$(grep -c . .private/usage.csv)"
check "autorun: the usage row" "foo,01-core-a.md,1.8000,0,committed" \
  "$(sed -n 2p .private/usage.csv | awk -F, '{print $2 "," $3 "," $6 "," $7 "," $8}')"
check "autorun: the usage row's session and duration" "yes" \
  "$(sed -n 2p .private/usage.csv | awk -F, '$4 ~ /^[0-9a-f-]{36}$/ && $5 ~ /^[0-9]+$/ { print "yes" }')"

repo autorun-loop foo running
git switch -q -c feat-foo
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
check "autorun: an item that comes back stops it" "5" "$(autorun "committed x" "committed x")"
check "autorun: one session before the loop guard" "1" "$(cat "$work/count")"

repo autorun-blocked foo running
git switch -q -c feat-foo
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
check "autorun: blocked exits 3" "3" "$(autorun "blocked x reason")"

repo autorun-nostate foo running
git switch -q -c feat-foo
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
check "autorun: no state exits 5 after the resumes" "5" "$(autorun none)"
check "autorun: three resumes" "4" "$(cat "$work/count")"
check "autorun: no state, three resumes in the journal" "3" "$(grep -c ' resume ' .private/logs/autorun.log)"

repo autorun-resume foo running
git switch -q -c feat-foo
item 01-core-a.md; item 02-core-b.md
backlog_row 01 01-core-a.md todo ""
backlog_row 02 02-core-b.md todo 01
done_section
check "autorun: a session without a state is resumed, then goes on" "0" "$(autorun none move "gate r")"
check "autorun: the resume continues the same session" "yes" \
  "$(id=$(sed -n 1p "$work/args" | grep -oE -- '--session-id [^ ]+' | awk '{print $2}')
     [ -n "$id" ] && sed -n 3p "$work/args" | grep -q -- "--resume $id .*-p Your session ended" && echo yes)"
check "autorun: the resume gets the budget left" "yes" \
  "$(sed -n 3p "$work/args" | grep -q -- '--max-budget-usd 8.20' && echo yes)"
check "autorun: sessions run with background tasks off" "3" "$(grep -c '^background=1$' "$work/args")"
check "autorun: the row is doing when its session starts" "doing" "$(head -1 "$work/rows")"
check "autorun: the Done row gets the item's cost, resumes included" "| 01 | x | core | 2026-12-07 10:00 | \$3.60 | s |" \
  "$(grep '^| 01 | x ' .private/initiatives/foo/BACKLOG.md)"

repo autorun-hang foo running
git switch -q -c feat-foo
item 01-core-a.md; item 02-core-b.md
backlog_row 01 01-core-a.md todo ""
backlog_row 02 02-core-b.md todo 01
done_section
began=$(date +%s)
check "autorun: a session that hangs after its state is stopped, and the run goes on" "0" \
  "$(LABRAT_EXIT_GRACE=1 autorun hang "gate r")"
check "autorun: the hang costs the grace, not the session" "yes" "$([ $(($(date +%s) - began)) -lt 30 ] && echo yes)"

repo autorun-idle foo running
git switch -q -c feat-foo
item 01-core-a.md; item 02-core-b.md
backlog_row 01 01-core-a.md todo ""
backlog_row 02 02-core-b.md todo 01
done_section
began=$(date +%s)
check "autorun: an idle session is stopped and resumed" "0" "$(LABRAT_IDLE_TIMEOUT=2 autorun idle move "gate r")"
check "autorun: idle stop in the journal" "1" "$(grep -c 'no transcript write' .private/logs/autorun.log)"
check "autorun: the idle stop is quick" "yes" "$([ $(($(date +%s) - began)) -lt 30 ] && echo yes)"

repo autorun-detach foo running
git switch -q -c feat-foo
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
printf '%s\n' slow >"$work/states"; rm -f "$work/count" "$work/args"
FAKE_STATES=$work/states FAKE_COUNT=$work/count FAKE_ARGS=$work/args LABRAT_CLAUDE=$fake \
  "$bin"/labrat-autorun >/dev/null 2>&1 &
launcher=$!
for _ in 1 2 3 4 5 6 7 8 9 10; do [ -d .private/autorun.lock ] && break; sleep 0.2; done
kill -TERM "$launcher" 2>/dev/null; wait "$launcher" 2>/dev/null
for _ in $(seq 1 50); do [ -d .private/autorun.lock ] || break; sleep 0.2; done
check "autorun: the driver outlives its launcher" "gate r" "$(cat .private/autorun.state 2>/dev/null)"

repo autorun-branch foo running
git switch -q -c other
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
check "autorun: wrong branch exits 4 before any session" "4|0" "$(autorun "committed x")|$(cat "$work/count" 2>/dev/null || echo 0)"

repo autorun-draft foo draft
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
check "autorun: a draft stops it before any session" "0|0" "$(autorun "committed x")|$(cat "$work/count" 2>/dev/null || echo 0)"
check "autorun: the stop names the draft" "yes" \
  "$(tail -1 .private/logs/autorun.log | grep -q 'drafts (finish them in plan mode): foo' && echo yes)"

repo autorun-budget foo running
git switch -q -c feat-foo
item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
printf '%s\n' "gate r" >"$work/states"; rm -f "$work/count" "$work/args"
FAKE_STATES=$work/states FAKE_COUNT=$work/count FAKE_ARGS=$work/args LABRAT_CLAUDE=$fake LABRAT_MAX_BUDGET_USD=0 \
  LABRAT_MODEL= "$bin"/labrat-autorun >/dev/null 2>&1
check "autorun: budget 0 and an empty model pass neither" "no" \
  "$(grep -qE -- '--max-budget-usd|--model' "$work/args" && echo yes || echo no)"

echo '{"enabledPlugins": {"labrat@labrat": true}}' >.claude/settings.json
check "autorun: project settings only when the repository enables labrat" "0" "$(autorun "gate r")"
check "autorun: --setting-sources project,local" "yes" \
  "$(grep -q -- '--setting-sources project,local' "$work/args" && echo yes)"
printf '%s\n' "gate r" >"$work/states"; rm -f "$work/count" "$work/args"
FAKE_STATES=$work/states FAKE_COUNT=$work/count FAKE_ARGS=$work/args LABRAT_CLAUDE=$fake LABRAT_LEAN=0 \
  "$bin"/labrat-autorun >/dev/null 2>&1
check "autorun: LABRAT_LEAN=0 passes no lean flag" "no" \
  "$(grep -qE -- '--strict-mcp-config|--tools|--setting-sources' "$work/args" && echo yes || echo no)"

# --- notifications (macOS only), with a fake terminal-notifier that records its arguments

if [ "$(uname)" = Darwin ]; then
  mkdir -p "$work/notifier"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@" ---- >>"$FAKE_NOTES"\n' >"$work/notifier/terminal-notifier"
  chmod +x "$work/notifier/terminal-notifier"
  notify_run() { # extra env assignments...; runs autorun with notifications on, prints the recorded arguments
    printf '%s\n' commit "gate r" >"$work/states"; rm -f "$work/count" "$work/args" "$work/notes"
    env "$@" PATH="$work/notifier:$PATH" LABRAT_NOTIFY= FAKE_NOTES=$work/notes FAKE_STATES=$work/states \
      FAKE_COUNT=$work/count FAKE_ARGS=$work/args LABRAT_CLAUDE=$fake "$bin"/labrat-autorun >/dev/null 2>&1
    cat "$work/notes"
  }
  repo autorun-notify foo running
  git switch -q -c feat-foo
  item 01-core-a.md; item 02-core-b.md
  backlog_row 01 01-core-a.md todo ""
  backlog_row 02 02-core-b.md todo 01
  done_section
  touch .claude/labrat-icon.png
  notes=$(notify_run)
  first=$(printf '%s\n' "$notes" | sed '/^----$/q')
  check "notify: two notifications, the item and the stop" "2" "$(printf '%s\n' "$notes" | grep -c '^----$')"
  check "notify: title names the project" "yes" \
    "$(printf '%s\n' "$first" | grep -qxF 'Labrat 🐀 (autorun-notify)' && echo yes)"
  check "notify: subtitle is the item" "yes" "$(printf '%s\n' "$first" | grep -qxF 'foo/01' && echo yes)"
  check "notify: subject, duration, cost, critical" "yes" \
    "$(printf '%s\n' "$first" | grep -qxF '✓ feat: item 01 · 1 min · $1.80 · 1 critical' && echo yes)"
  check "notify: the project's picture" "yes" \
    "$(printf '%s\n' "$first" | grep -qx -- '.*/autorun-notify/.claude/labrat-icon.png' && echo yes)"
  check "notify: a click opens the session" "yes" \
    "$(printf '%s\n' "$first" | grep -qxE 'vscode://anthropic.claude-code/open\?session=[0-9a-f-]{36}' && echo yes)"

  # caffeinate, faked: it records its arguments
  mkdir -p "$work/awake"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >>"$FAKE_AWAKE"\n' >"$work/awake/caffeinate"
  chmod +x "$work/awake/caffeinate"
  awake_run() { # extra env assignments...; prints the recorded caffeinate calls
    printf '%s\n' "gate r" >"$work/states"; rm -f "$work/count" "$work/args" "$work/awake.log"
    env "$@" PATH="$work/awake:$PATH" FAKE_AWAKE=$work/awake.log FAKE_STATES=$work/states FAKE_COUNT=$work/count \
      FAKE_ARGS=$work/args LABRAT_CLAUDE=$fake "$bin"/labrat-autorun >/dev/null 2>&1
    cat "$work/awake.log" 2>/dev/null
  }
  repo autorun-awake foo running
  git switch -q -c feat-foo
  item 01-core-a.md; backlog_row 01 01-core-a.md todo ""
  awake=$(awake_run)
  check "caffeinate: -i, tied to the driver's pid" "yes" \
    "$(printf '%s\n' "$awake" | grep -qxE -- "-i -w [0-9]+" && [ "${awake##* }" != $$ ] && echo yes)"
  check "caffeinate: LABRAT_CAFFEINATE sets the flags" "-is" "$(awake_run LABRAT_CAFFEINATE=-is | awk '{print $1}')"
  check "caffeinate: LABRAT_CAFFEINATE=0 turns it off" "" "$(awake_run LABRAT_CAFFEINATE=0)"

  repo autorun-notify-off foo running
  git switch -q -c feat-foo
  item 01-core-a.md; item 02-core-b.md
  backlog_row 01 01-core-a.md todo ""
  backlog_row 02 02-core-b.md todo 01
  done_section
  notes=$(notify_run LABRAT_NOTIFY_ITEMS=0)
  check "notify: LABRAT_NOTIFY_ITEMS=0 keeps only the stop" "1" "$(printf '%s\n' "$notes" | grep -c '^----$')"
  check "notify: no picture without the file" "no" \
    "$(printf '%s\n' "$notes" | grep -q -- '-contentImage' && echo yes || echo no)"
fi

echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
