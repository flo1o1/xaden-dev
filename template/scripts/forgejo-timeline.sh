#!/usr/bin/env bash
# Converts the timeline of a Forgejo pull request into the events label-accepted.sh reads (REQ-185), so the
# label rule of REQ-160 and REQ-190 stays in one place. Forgejo lists a label change as type "label" with body "1"
# (added) or "" (removed) and user.login as the actor; it becomes "labeled" or "unlabeled" with actor.login. Every
# "pull_push" (forced or not) becomes "head_ref_force_pushed", which label-accepted.sh reads as "a push happened then".
# Times with an offset (Forgejo writes +01:00) become UTC with Z, the only form jq's fromdateiso8601 reads.
# Other entries are dropped. Input that is not a JSON array (or several, one per page) prints nothing and exits 1,
# so the label does not count.
# Usage: scripts/forgejo-timeline.sh <timeline.json | ->
set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 1
jq -cs '
  def utc: if test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(Z|[+-][0-9]{2}:[0-9]{2})$") | not then error("bad time")
    elif endswith("Z") then .
    else (.[0:19] + "Z" | fromdateiso8601) as $local
      | (if .[19:20] == "+" then 1 else -1 end) as $sign
      | ((.[20:22] | tonumber) * 3600 + (.[23:25] | tonumber) * 60) as $offset
      | $local - $sign * $offset | todateiso8601 end;
  [ .[] | if type == "array" then .[] else error("not a timeline") end
    | if .type == "label" and (.label.name | type) == "string" then
        { event: (if .body == "1" then "labeled" else "unlabeled" end), label: { name: .label.name },
          actor: { login: (.user.login // "") }, created_at: (.created_at | utc) }
      elif .type == "pull_push" then
        { event: "head_ref_force_pushed", created_at: (.created_at | utc) }
      else empty end ]' "${1:--}"
