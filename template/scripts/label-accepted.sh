#!/usr/bin/env bash
# Prints "true" when the label that accepts changed check settings counts, "false" otherwise (REQ-160).
# It counts only when the latest event of the label on the pull request is "labeled" and it happened after the last push (the later of the head commit's committer date and the latest
# force-push event of the timeline). Anything that cannot be determined (no jq, unreadable JSON, a bad argument) prints "false":
# unknown must not mean accepted. A missing jq or a jq error is also reported on stderr, so the job log says why. The workflow xaden-settings.yml fetches the timeline and sets SETTINGS_ACCEPTED from this.
# Who added the label does not matter, the pull request's author included (REQ-190): <author-login> and [review] are ignored,
# kept so that an older xaden-settings.yml can still call this script.
# Usage: scripts/label-accepted.sh <timeline.json | -> <author-login> <head-commit-epoch> [label]
#   timeline.json: the output of `gh api --paginate repos/<owner>/<repo>/issues/<n>/timeline` (one or several JSON arrays)
set -uo pipefail

# label_accepted <timeline file or -> <author, ignored> <head epoch> <label>: prints true or false, always returns 0.
label_accepted() {
  local file="$1" head_epoch="$3" label="$4" answer errors
  grep -Eq '^[0-9]{1,12}$' <<<"$head_epoch" || { echo false; return 0; }
  command -v jq >/dev/null 2>&1 || { echo "WARNING: label rule: jq is not installed; the label does not count" >&2; echo false; return 0; }
  errors="$(mktemp)" || { echo false; return 0; }
  # $wanted, not $label: label is a keyword in jq 1.6 (Ubuntu 22.04 runners), where $label does not compile (REQ-185).
  answer="$(jq -rs --argjson head "$head_epoch" --arg wanted "$label" '
      [ .[] | if type == "array" then .[] else . end ] as $events
      | ([ $events[] | select(.event == "head_ref_force_pushed") | .created_at | fromdateiso8601 ] + [$head] | max) as $pushed
      | ([ $events[] | select((.event == "labeled" or .event == "unlabeled") and .label.name == $wanted) ]
          | sort_by(.created_at) | last) as $last
      | if $last != null and $last.event == "labeled" and ($last.actor.login // "") != ""
           and (($last.created_at | fromdateiso8601) > $pushed)
        then "true" else "false" end' "$file" 2>"$errors")" || answer=false
  # A jq error must show in the job log, not only as "label does not count" (REQ-185).
  [ ! -s "$errors" ] || sed 's/^/WARNING: label rule: /' "$errors" >&2
  rm -f "$errors"
  [ "$answer" = "true" ] && echo true || echo false
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  [ $# -ge 3 ] || { echo "usage: scripts/label-accepted.sh <timeline.json | -> <author-login> <head-commit-epoch> [label]" >&2; echo false; exit 0; }
  label_accepted "$1" "$2" "$3" "${4:-xaden-settings-accepted}"
fi
