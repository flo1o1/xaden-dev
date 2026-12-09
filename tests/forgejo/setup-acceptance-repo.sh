#!/usr/bin/env bash
# Sets up a Forgejo repository for the acceptance run of decision 0003 (REQ-189). Maintainer tool; tests/ never ships.
#
# Usage:
#   tests/forgejo/setup-acceptance-repo.sh setup <owner>/<repo> [--login <tea-login>] [--public]
#   tests/forgejo/setup-acceptance-repo.sh runner-label <checkout> <label>
#   tests/forgejo/setup-acceptance-repo.sh protect <owner>/<repo> [--login <tea-login>]
#
# setup: creates the repository (private unless --public) with a starter Python project in ./<repo>, turns Actions on,
#   and creates the label xaden-settings-accepted. What exists already is reported and kept, so running it twice changes
#   nothing. The tea login needs a token with repository and issue "Read and write" and user "Read and write" (creating a
#   repository is a user route in Forgejo).
# runner-label: after `xaden project adopt` (run by you: it asks questions and opens the pull request), writes the runner
#   label into `runs-on` of .forgejo/workflows/xaden.yml and xaden-settings.yml and into .github/actionlint.yaml (actionlint
#   rejects labels it does not know), commits and pushes the current branch.
# protect: after the adopt pull request is merged, protects main with the status checks of both Xaden workflows. Not
#   earlier: xaden-settings.yml runs from main, so before the merge its check never reports and nothing could be merged.
#
# Every API call goes through `tea api`, so the token stays in tea's login. The answers are checked for the fields this
# script needs instead of trusting tea's exit status.
set -euo pipefail

NAME_PATTERN='^[A-Za-z0-9._-]+$'
SETTINGS_LABEL=xaden-settings-accepted
# Forgejo names a check "<workflow> / <job> (<event>)"; the patterns match both events (decision 0003).
STATUS_CHECK_PATTERNS='["xaden / xaden (*)","xaden-settings / settings (*)"]'
TEA_LOGIN=""

die() { echo "ERROR: $*" >&2; exit 1; }
info() { echo "==> $*"; }
usage() { die "usage: $0 setup <owner>/<repo> [--login <tea-login>] [--public] | runner-label <checkout> <label> | protect <owner>/<repo> [--login <tea-login>]"; }

# api <tea api arguments...>: one API call with the chosen login; prints the response body.
# LC_ALL=C: tea 0.16 detects "no git repository here" only from git's English message and stops on a translated one.
api() {
  if [ -n "$TEA_LOGIN" ]; then LC_ALL=C tea api --login "$TEA_LOGIN" "$@"; else LC_ALL=C tea api "$@"; fi
}

# json_string <field>: the first string value of <field> in the JSON on stdin, empty when there is none.
json_string() { grep -oE "\"$1\":\"[^\"]*\"" | head -n 1 | sed -E "s/^\"$1\":\"(.*)\"$/\\1/" || true; }

# create_repository <owner> <repo> <private> <me>: prints the repository JSON, created when it does not exist yet.
create_repository() {
  local owner=$1 repo=$2 private=$3 me=$4 body path visibility
  body="$(api "/repos/$owner/$repo" 2>/dev/null || true)"
  if grep -q '"clone_url"' <<<"$body"; then
    info "repository $owner/$repo exists; kept" >&2
    printf '%s' "$body"
    return 0
  fi
  if [ "$owner" = "$me" ]; then path=/user/repos; else path="/orgs/$owner/repos"; fi
  body="$(api -X POST -d "{\"name\":\"$repo\",\"private\":$private,\"default_branch\":\"main\"}" "$path" 2>&1 || true)"
  grep -q '"clone_url"' <<<"$body" || die "could not create $owner/$repo: $body"
  if [ "$private" = true ]; then visibility=private; else visibility=public; fi
  info "repository $owner/$repo created ($visibility)" >&2
  printf '%s' "$body"
}

# enable_actions <owner> <repo>
enable_actions() {
  local body
  body="$(api -X PATCH -d '{"has_actions":true}' "/repos/$1/$2" 2>&1 || true)"
  grep -q '"has_actions":true' <<<"$body" || die "could not turn on Actions for $1/$2: $body"
  info "Actions on"
}

# push_starter_project <repo-json> <repo>: an empty repository gets a small Python project on main, cloned to ./<repo>.
push_starter_project() {
  local repo=$2 clone_url
  if ! grep -q '"empty":true' <<<"$1"; then
    info "repository has commits; starter project skipped"
    return 0
  fi
  clone_url="$(json_string clone_url <<<"$1")"
  [ -n "$clone_url" ] || die "the API answer names no clone_url"
  [ ! -e "$repo" ] || die "./$repo exists; run from another folder or remove it"
  git clone -q "$clone_url" "$repo" 2>/dev/null
  git -C "$repo" symbolic-ref HEAD refs/heads/main
  printf '[project]\nname = "%s"\nversion = "0.1.0"\nrequires-python = ">=3.10"\n' "$repo" >"$repo/pyproject.toml"
  printf 'def add(a: int, b: int) -> int:\n    return a + b\n' >"$repo/app.py"
  printf 'from app import add\n\n\ndef test_add() -> None:\n    assert add(2, 3) == 5\n' >"$repo/test_app.py"
  git -C "$repo" add -A
  git -C "$repo" -c core.hooksPath=/dev/null commit -q -m "feat: starter project for the Xaden acceptance run"
  git -C "$repo" push -q -u origin main
  info "starter project pushed to main (./$repo)"
}

# protect_main <owner> <repo>: no direct push to main, both Xaden checks required, no approvals required (REQ-190).
protect_main() {
  local body
  if grep -q '"rule_name":"main"' <<<"$(api "/repos/$1/$2/branch_protections" 2>/dev/null || true)"; then
    info "protection of main exists; kept"
    return 0
  fi
  body="$(api -X POST -d "{\"rule_name\":\"main\",\"branch_name\":\"main\",\"enable_push\":false,\"enable_status_check\":true,\"status_check_contexts\":$STATUS_CHECK_PATTERNS,\"required_approvals\":0}" "/repos/$1/$2/branch_protections" 2>&1 || true)"
  grep -q '"rule_name":"main"' <<<"$body" || die "could not protect main: $body"
  info "main protected: status checks $STATUS_CHECK_PATTERNS"
}

# create_settings_label <owner> <repo>
create_settings_label() {
  local body
  if grep -q "\"name\":\"$SETTINGS_LABEL\"" <<<"$(api "/repos/$1/$2/labels?limit=50" 2>/dev/null || true)"; then
    info "label $SETTINGS_LABEL exists; kept"
    return 0
  fi
  body="$(api -X POST -d "{\"name\":\"$SETTINGS_LABEL\",\"color\":\"#d93f0b\",\"description\":\"Accepts changed Xaden check settings, added after the last push\"}" "/repos/$1/$2/labels" 2>&1 || true)"
  grep -q "\"name\":\"$SETTINGS_LABEL\"" <<<"$body" || die "could not create the label $SETTINGS_LABEL: $body"
  info "label $SETTINGS_LABEL created"
}

setup_main() {
  local slug="${1:-}" owner repo private=true me body clone_url
  shift || true
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --login) [ -n "${2:-}" ] || usage; TEA_LOGIN=$2; shift ;;
      --public) private=false ;;
      *) usage ;;
    esac
    shift
  done
  owner="${slug%%/*}" repo="${slug#*/}"
  if [ "$owner/$repo" != "$slug" ] || ! grep -Eq "$NAME_PATTERN" <<<"$owner" || ! grep -Eq "$NAME_PATTERN" <<<"$repo"; then
    die "'$slug' must be <owner>/<repo> with letters, digits, dot, underscore or hyphen"
  fi
  [ -z "$TEA_LOGIN" ] || grep -Eq "$NAME_PATTERN" <<<"$TEA_LOGIN" || die "invalid tea login name '$TEA_LOGIN'"
  command -v tea >/dev/null || die "tea is not installed (https://gitea.com/gitea/tea)"
  me="$(api /user 2>/dev/null | json_string login)"
  [ -n "$me" ] || die "tea has no working login for this instance; run 'tea login add' first"
  body="$(create_repository "$owner" "$repo" "$private" "$me")"
  enable_actions "$owner" "$repo"
  push_starter_project "$body" "$repo"
  create_settings_label "$owner" "$repo"
  clone_url="$(json_string clone_url <<<"$body")"
  info "done: ${clone_url%.git}"
  echo "Next: cd $repo && xaden project adopt; $0 runner-label <adopt checkout> <your runner label>; merge the adopt pull request; $0 protect $owner/$repo"
}

protect_cmd() {
  local slug="${1:-}" owner repo
  shift || true
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --login) [ -n "${2:-}" ] || usage; TEA_LOGIN=$2; shift ;;
      *) usage ;;
    esac
    shift
  done
  owner="${slug%%/*}" repo="${slug#*/}"
  if [ "$owner/$repo" != "$slug" ] || ! grep -Eq "$NAME_PATTERN" <<<"$owner" || ! grep -Eq "$NAME_PATTERN" <<<"$repo"; then
    die "'$slug' must be <owner>/<repo> with letters, digits, dot, underscore or hyphen"
  fi
  [ -z "$TEA_LOGIN" ] || grep -Eq "$NAME_PATTERN" <<<"$TEA_LOGIN" || die "invalid tea login name '$TEA_LOGIN'"
  protect_main "$owner" "$repo"
}

runner_label_main() {
  local checkout="${1:-}" label="${2:-}" workflow
  if [ -z "$checkout" ] || [ "$#" -ne 2 ]; then usage; fi
  grep -Eq '^[A-Za-z0-9._:-]+$' <<<"$label" || die "runner label '$label' must be letters, digits, dot, underscore, colon or hyphen"
  [ -f "$checkout/.forgejo/workflows/xaden.yml" ] || die "$checkout has no .forgejo/workflows/xaden.yml; run xaden project adopt first"
  for workflow in xaden.yml xaden-settings.yml; do
    [ -f "$checkout/.forgejo/workflows/$workflow" ] || continue
    sed -i.bak "s/^    runs-on: .*/    runs-on: $label/" "$checkout/.forgejo/workflows/$workflow"
    rm -f "$checkout/.forgejo/workflows/$workflow.bak"
  done
  mkdir -p "$checkout/.github"
  if ! grep -qx "    - $label" "$checkout/.github/actionlint.yaml" 2>/dev/null; then
    printf 'self-hosted-runner:\n  labels:\n    - %s\n' "$label" >"$checkout/.github/actionlint.yaml"
  fi
  if git -C "$checkout" diff --quiet -- .forgejo/workflows && [ -z "$(git -C "$checkout" status --porcelain -- .github/actionlint.yaml)" ]; then
    info "both workflows already run on $label"
    return 0
  fi
  git -C "$checkout" add .forgejo/workflows .github/actionlint.yaml
  git -C "$checkout" commit -q -m "ci: run the Xaden workflows on the runner label $label"
  git -C "$checkout" push -q origin HEAD
  info "runner label $label committed and pushed on $(git -C "$checkout" branch --show-current)"
}

case "${1:-}" in
  setup) shift; setup_main "$@" ;;
  runner-label) shift; runner_label_main "$@" ;;
  protect) shift; protect_cmd "$@" ;;
  *) usage ;;
esac
