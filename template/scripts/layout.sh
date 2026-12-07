#!/usr/bin/env bash
# Where a project keeps its files (REQ-070, REQ-133). Sourced by lib.sh; do not execute it.
# One layout: the team content lives in the visible folder xaden/ (requirements, personas, security reviews, baselines,
# xaden.conf); the tooling stays in the installed Xaden and is selected by the version pinned in xaden/xaden.conf.
# shellcheck disable=SC2034 # the variables below are used by the scripts that source this file

TEAM_DIR_NAME="xaden"
CONF_NAME="xaden.conf"

# layout_init <project-root>: sets the locations the scripts read and write.
layout_init() {
  local root=$1
  TEAM_DIR="$root/$TEAM_DIR_NAME"
  REQ_DIR="$TEAM_DIR/requirements"
  PERSONAS_DIR="$TEAM_DIR/personas"
  REVIEWS_DIR="$TEAM_DIR/security-reviews"
  EXCEPTIONS_FILE="$TEAM_DIR/security-exceptions.md"
  DEFERRED_FILE="$TEAM_DIR/deferred-work.md"
  THREAT_MODEL_FILE="$TEAM_DIR/threat-model.md"
  RULES_FILE="${RULES_FILE:-$TEAM_DIR/RULES.md}"
  CLEAN_CODE_FILE="$TOOLS_DIR/docs/clean-code.md"
  RULES_DIR="$TOOLS_DIR/docs/rules"
  SECURITY_GUIDE_FILE="$TOOLS_DIR/docs/security.md"
}

# rule_file_hint <topic>: where the rule of a topic is read, for messages (REQ-126).
rule_file_hint() { printf 'xaden doc rules-%s' "$1"; }

# TOOLS_DIR: the template folder the running scripts belong to (the installed Xaden).
TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# --- xaden.conf: "key = value" lines, "#" comments. Parsed, never sourced. -------------

# conf_get <file> <key> [default]: the value of a key, or the default.
conf_get() {
  local value
  value="$(awk -v key="$2" '
    /^[ \t]*#/ { next }
    { at = index($0, "="); if (!at) next
      name = substr($0, 1, at - 1); gsub(/^[ \t]+|[ \t]+$/, "", name)
      if (name != key) next
      value = substr($0, at + 1); gsub(/^[ \t]+|[ \t]+$/, "", value); print value; exit }' "$1" 2>/dev/null)"
  printf '%s' "${value:-${3:-}}"
}

# conf_keys <file> <prefix>: the keys that start with the prefix, one per line.
conf_keys() {
  awk -v prefix="$2" '
    /^[ \t]*#/ { next }
    { at = index($0, "="); if (!at) next
      name = substr($0, 1, at - 1); gsub(/^[ \t]+|[ \t]+$/, "", name)
      if (index(name, prefix) == 1) print name }' "$1"
}

# conf_set <file> <key> <value>: replaces the key's line, or appends it.
conf_set() {
  local file=$1 key=$2 value=$3 tmp
  tmp="$(mktemp)"
  awk -v key="$key" -v value="$value" '
    { at = index($0, "=")
      name = at ? substr($0, 1, at - 1) : ""; gsub(/^[ \t]+|[ \t]+$/, "", name)
      if (!/^[ \t]*#/ && name == key) { print key " = " value; done = 1; next }
      print }
    END { if (!done) print key " = " value }' "$file" >"$tmp" && cat "$tmp" >"$file"
  rm -f "$tmp"
}

# The modes of the checks (REQ-068).
CHECK_MODES="advisory changed-files strict"

# project_mode <project-root>: the mode of the checks.
project_mode() {
  local mode
  mode="$(conf_get "$1/$TEAM_DIR_NAME/$CONF_NAME" mode strict)"
  case " $CHECK_MODES " in *" $mode "*) printf '%s' "$mode" ;; *) die "xaden/xaden.conf: mode must be one of: $CHECK_MODES (got: $mode)" ;; esac
}

# remote_host <url>: the host of a git remote URL, empty for a local path or file:// URL.
remote_host() {
  local host
  case "$1" in
    file://* | /* | ./* | ../*) return 0 ;;
    *://*) host="${1#*://}"; host="${host#*@}"; host="${host%%[:/]*}" ;;
    *@*:*) host="${1#*@}"; host="${host%%:*}" ;;
    *:*) host="${1%%:*}" ;;
    *) return 0 ;;
  esac
  printf '%s' "$host"
}

# project_forge <project-root>: github or forgejo (REQ-186). The key forge in xaden.conf wins; otherwise the host of
# origin decides: github.com is github, any other host forgejo, and no origin or a local one github.
project_forge() {
  local forge host
  forge="$(conf_get "$1/$TEAM_DIR_NAME/$CONF_NAME" forge)"
  case "$forge" in
    github | forgejo) printf '%s' "$forge"; return 0 ;;
    "") ;;
    *) die "xaden/xaden.conf: forge must be github or forgejo (got: $forge)" ;;
  esac
  host="$(remote_host "$(git -C "$1" remote get-url origin 2>/dev/null || true)")"
  case "$host" in "" | github.com | *.github.com) printf github ;; *) printf forgejo ;; esac
}

# ci_workflow_dir <project-root>: the folder of Xaden's CI workflows: where xaden.yml is already, otherwise where the
# forge reads workflows (REQ-186). Forgejo reads .forgejo/workflows, and .github/workflows only when that is missing.
ci_workflow_dir() {
  local dir
  for dir in .forgejo/workflows .github/workflows; do
    if [ -f "$1/$dir/xaden.yml" ]; then printf '%s' "$dir"; return 0; fi
  done
  if [ "$(project_forge "$1")" = forgejo ]; then printf .forgejo/workflows; else printf .github/workflows; fi
}

# The ways to work on a change (REQ-182): a worktree per change, or one branch at a time in the checkout.
WORKFLOWS="worktrees branches"

# project_workflow <project-root>: the workflow of the project; worktrees when xaden.conf names none.
project_workflow() {
  local workflow
  workflow="$(conf_get "$1/$TEAM_DIR_NAME/$CONF_NAME" workflow worktrees)"
  case " $WORKFLOWS " in *" $workflow "*) printf '%s' "$workflow" ;; *) die "xaden/xaden.conf: workflow must be one of: $WORKFLOWS (got: $workflow)" ;; esac
}

# workflow_text <workflow>: filter; keeps the text between <!-- workflow:<workflow> --> and <!-- /workflow -->,
# drops the other workflows' text and the marker lines (REQ-182).
workflow_text() {
  awk -v want="$1" '
    /^<!-- workflow:[a-z]+ -->$/ { mode = substr($0, 15); sub(/ -->$/, "", mode); skip = (mode != want); next }
    /^<!-- \/workflow -->$/ { skip = 0; next }
    !skip'
}

# --- the rules and prompts of an adopted project --------------------------------------
# The tooling is not copied into the repository, so the texts that name project paths are
# rewritten to the commands and folders an adopted project has.

# shellcheck disable=SC2016 # backticks are Markdown, not command substitution
# adopted_text <project-name>: filter; the template's rules or prompts for an adopted project.
adopted_text() {
  sed -e "s/^# AGENTS.md — {{PROJECT_NAME}}$/# Xaden rules/" -e "s/{{PROJECT_NAME}}/$1/g" \
    -e 's#scripts/check-requirements\.sh#xaden check#g' \
    -e 's#scripts/check-traceability\.sh#xaden check#g' \
    -e 's#scripts/check-docs\.sh#xaden check#g' \
    -e 's#scripts/context-status\.sh#xaden context#g' \
    -e 's#scripts/persona\.sh#xaden project persona#g' \
    -e 's#scripts/release\.sh#xaden project release#g' \
    -e 's#scripts/req\.sh#xaden req#g' \
    -e 's#scripts/check\.sh#xaden check#g' \
    -e 's#--cone docs/requirements scripts#--cone docs/requirements#g' \
    -e 's#docs/requirements#xaden/requirements#g' \
    -e 's#docs/personas#xaden/personas#g' \
    -e 's#docs/security-reviews#xaden/security-reviews#g' \
    -e 's#docs/security-exceptions\.md#xaden/security-exceptions.md#g' \
    -e 's#docs/deferred-work\.md#xaden/deferred-work.md#g' \
    -e 's#docs/threat-model\.md#xaden/threat-model.md#g' \
    -e 's#docs/architecture\.md#xaden/architecture.md#g' \
    -e 's#docs/decisions/#xaden/decisions/#g' \
    -e 's#docs/clean-code\.md#`xaden doc clean-code`#g' \
    -e 's#docs/security\.md#`xaden doc security`#g' \
    -e 's#docs/optional-tools\.md#`xaden doc optional-tools`#g' \
    -e 's#docs/rules/\([a-z-]*\)\.md#xaden doc rules-\1#g' \
    -e 's#`prompts/\([a-z0-9-]*\)\.md`#`xaden prompt \1`#g' \
    -e 's#prompts/\([a-z0-9-]*\)\.md#`xaden prompt \1`#g'
}

# adopted_rules_text: filter; the sections of the rules that need files an adopted project does not
# have (the guides, the drop zone, the release script) are replaced, then the paths are rewritten.
# shellcheck disable=SC2016 # backticks are Markdown, not command substitution
adopted_rules_text() {
  awk '
    /^## 8\./ { skipping = 1
      print "## 8. Documentation (mandatory)\n"
      print "- Keep your own documentation (README, user and admin documentation, changelog) true"
      print "  in the same change as the code. Xaden requires no particular guides."
      print "- Never invent system requirements or commands; run what you document or mark it \"untested\".\n"
      next }
    /^## / { skipping = 0 }
    skipping { next }
    /^Before you finish a feature, read `docs\/rules\/docs\.md`/ { next }
    /^- Semantic Versioning in `VERSION`/ { getline; next }
    /^- Prompts live in `prompts\/`/ { getline
      print "- Task prompts: `xaden prompt <name>` prints one (kickoff, feature, bugfix, refactor, code-review,"
      print "  security-review, release, requirements-update, persona, documentation). A prompt of the same name in"
      print "  `xaden/prompts/` overrides the default. Follow the printed prompt."; next }
    /^- `inbox\/` is the user/ { getline; getline; next }
    { print }' | adopted_text "this project"
}

# shellcheck disable=SC2016 # backticks are Markdown, not command substitution
# render_rules [workflow]: the content of xaden/RULES.md, from the rules of the Xaden that
# is running: the template's AGENTS.md for an adopted project. The topics moved to docs/rules/
# (REQ-126) are read with `xaden doc rules-<topic>`, which applies the same filter.
render_rules() {
  printf '<!-- Generated from Xaden %s by `xaden project adopt` and `xaden project pin`. Generated, do not edit: change the rules by upgrading Xaden. -->\n\n' \
    "$(tr -d '[:space:]' <"$TOOLS_DIR/../VERSION" 2>/dev/null || tr -d '[:space:]' <"$TOOLS_DIR/VERSION")"
  workflow_text "${1:-worktrees}" <"$TOOLS_DIR/AGENTS.md" | adopted_rules_text
}

# render_rule_topic <topic> [workflow]: one file of docs/rules/ for an adopted project (xaden doc rules-<topic>).
render_rule_topic() {
  printf '%s' "$1" | grep -Eq '^[a-z-]+$' || die "invalid rules topic: $1"
  [ -f "$TOOLS_DIR/docs/rules/$1.md" ] || die "no such rules topic: $1"
  workflow_text "${2:-worktrees}" <"$TOOLS_DIR/docs/rules/$1.md" | adopted_rules_text
}

# resolve_prompt <name>: path of the prompt for an adopted project: the team's own in
# xaden/prompts/ first, else the installed default, rewritten for an adopted project (a temporary
# file the caller removes).
resolve_prompt() {
  local name=$1 file
  printf '%s' "$name" | grep -Eq '^[a-z0-9-]+$' || die "invalid prompt name: $name"
  if [ -f "$TEAM_DIR/prompts/$name.md" ]; then printf '%s' "$TEAM_DIR/prompts/$name.md"; return 0; fi
  [ -f "$TOOLS_DIR/prompts/$name.md" ] || die "no such prompt: $name"
  file="$(mktemp)"
  adopted_text "this project" <"$TOOLS_DIR/prompts/$name.md" >"$file"
  printf '%s' "$file"
}
