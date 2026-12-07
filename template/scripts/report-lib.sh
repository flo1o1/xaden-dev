#!/usr/bin/env bash
# The completion report from the results of the last full run of xaden check (REQ-183).
# Source it; do not execute it. check.sh records each check in CHECK_RECORD while it runs
# (record_check in lib.sh); save_check_record keeps the run under the git directory, so it is
# never committed and every worktree has its own.
#
# Record format, one line each, fields separated by a tab:
#   head <commit>          the HEAD the run checked
#   tree <hash>            working_tree_state at the end of the run
#   time <UTC timestamp>
#   <state> <label> <reason>   state: passed, failed, warned, skipped or delegated (REQ-184); reason only for skipped
#   	> <line>                 up to five lines of a failing or warned check's output

# check_record_file: where the last full run is kept; empty outside a git repository.
check_record_file() {
  local git_dir
  git_dir="$(git rev-parse --absolute-git-dir 2>/dev/null)" || return 0
  printf '%s/xaden/last-check' "$git_dir"
}

# working_tree_state: one hash for HEAD, the status and the diff of the working tree.
# shortcut: an untracked file counts by name only, not by content; hash its content when that matters.
working_tree_state() {
  { git rev-parse HEAD 2>/dev/null; git status --porcelain=v1 --untracked-files=all; git diff HEAD 2>/dev/null; } | git hash-object --stdin
}

# save_check_record <rows> <file>: the header and the rows of this run as the last full run.
save_check_record() {
  mkdir -p "$(dirname "$2")"
  { printf 'head\t%s\n' "$(git rev-parse HEAD 2>/dev/null || echo none)"
    printf 'tree\t%s\n' "$(working_tree_state)"
    printf 'time\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    cat "$1"; } >"$2.tmp" && mv "$2.tmp" "$2"
}

# recorded_states <record>: "state: label" for each check of a record, sorted.
recorded_states() {
  awk -F '\t' '$1 ~ /^(passed|failed|warned|skipped|delegated)$/ { print $1 ": " $2 }' "$1" | LC_ALL=C sort -u
}

# print_completion_report <record>: the COMPLETION REPORT block of AGENTS.md §5 (docs/rules/checks.md).
print_completion_report() {
  awk -F '\t' '
    $1 == "head" { head = substr($2, 1, 12) }
    $1 == "time" { time = $2 }
    $1 ~ /^(passed|failed|warned)$/ { run = run "  " $1 ": " $2 "\n"; last = "run"; next }
    $1 == "skipped" { skipped = skipped "  skipped: " $2 " — " $3 "\n"; last = "skipped"; next }
    $1 == "delegated" { delegated = delegated "  delegated: " $2 "\n"; last = "delegated"; next }
    /^\t> / && last == "run" { run = run "    " substr($0, 2) "\n" }
    END {
      printf "COMPLETION REPORT\n"
      printf "Checks run:          xaden check (%s, %s)\n%s", head, time, run
      if (skipped == "") printf "Checks skipped:      none\n"; else printf "Checks skipped:\n%s", skipped
      if (delegated != "") printf "Checks delegated:\n%s", delegated
      printf "Unresolved findings: <finding — where, why open; or: none>\n"
      printf "Acceptance evidence: <REQ-nnn — test name or command output that shows it is met>\n"
    }' "$1"
}

# verify_completion_report <record> <report>: fails when the pasted report does not match the
# last full run, or the run is older than HEAD and the working tree.
verify_completion_report() {
  local record=$1 report=$2 expected pasted
  [ -f "$record" ] || die "no recorded run of xaden check here; run: xaden check --report"
  [ -f "$report" ] || die "no such report: $report"
  grep -q '^COMPLETION REPORT' "$report" || die "$report holds no COMPLETION REPORT block"
  if [ "$(awk -F '\t' '$1 == "head" { print $2 }' "$record")" != "$(git rev-parse HEAD 2>/dev/null || echo none)" ] ||
    [ "$(awk -F '\t' '$1 == "tree" { print $2 }' "$record")" != "$(working_tree_state)" ]; then
    die "the last run of xaden check is older than the current commit or working tree; run: xaden check --report"
  fi
  expected="$(recorded_states "$record")"
  pasted="$(awk '/^  (passed|failed|warned|skipped|delegated): / { line = substr($0, 3); sub(/ — .*$/, "", line); sub(/[ \t]+$/, "", line); print line }' "$report" | LC_ALL=C sort -u)"
  if [ "$expected" != "$pasted" ]; then
    warn "the report does not match the last run of xaden check:"
    diff <(printf '%s\n' "$expected") <(printf '%s\n' "$pasted") | sed -n 's/^< /  last run:  /p; s/^> /  report:    /p' >&2
    die "paste the block that xaden check --report prints"
  fi
  ok "the report matches the last run of xaden check ($(printf '%s\n' "$expected" | grep -c .) checks)"
}
