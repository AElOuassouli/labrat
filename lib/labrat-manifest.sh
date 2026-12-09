# Sourced by labrat's scripts, from the repository root: reads .private/initiatives/INITIATIVES.md.
# Cells may be plain (`foo`) or links (`[foo](foo/)`), with or without backticks.

labrat_manifest=.private/initiatives/INITIATIVES.md

# The rows of the open-initiatives table (the one before the first `## ` heading), as: slug|status|branch
labrat_initiatives() {
  [ -f "$labrat_manifest" ] || return 0
  awk -F'|' '
    /<!--/ { comment = 1 }
    comment { if (/-->/) comment = 0; next }
    /^## / { exit }
    $0 !~ /^[[:space:]]*\|/ || NF < 5 { next }
    {
      slug = $2
      if (match(slug, /\[[^]]*\]/)) slug = substr(slug, RSTART + 1, RLENGTH - 2)
      gsub(/[[:space:]`*]/, "", slug)
      status = $3; gsub(/[[:space:]`*]/, "", status)
      branch = $4; gsub(/[[:space:]`]/, "", branch)
      if (branch ~ /^(-|—|none)$/) branch = ""
      if (slug == "" || slug == "Initiative" || slug ~ /^:?-+:?$/) next
      print slug "|" status "|" branch
    }' "$labrat_manifest"
}

# The initiatives with a given status, one per line.
labrat_with_status() { labrat_initiatives | awk -F'|' -v wanted="$1" '$2 == wanted { print $1 }'; }

# The status of an initiative (empty if it has no row).
labrat_status_of() { labrat_initiatives | awk -F'|' -v wanted="$1" '$1 == wanted { print $2; exit }'; }

# The branch of an initiative (empty if none).
labrat_branch_of() { labrat_initiatives | awk -F'|' -v wanted="$1" '$1 == wanted { print $3; exit }'; }

# The profile's main branch (default main).
labrat_main_branch() {
  local main=""
  [ -f .claude/workflow.md ] &&
    main=$(awk -F: '/^main-branch:/ { gsub(/[[:space:]]/, "", $2); print $2; exit }' .claude/workflow.md)
  echo "${main:-main}"
}
