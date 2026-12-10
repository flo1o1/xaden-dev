#!/usr/bin/env bash
# Scaffold-level helpers shared by create.sh, fetch.sh, the adopt scripts and xaden.sh. Source it.
# Requires template/scripts/lib.sh to be sourced first.

# The two answers every project-scoped command gives when there is no project to act on (REQ-132).
# shellcheck disable=SC2034 # read by xaden.sh, fetch.sh and aidd.sh
NO_REPOSITORY_MESSAGE="run this inside a project (no git repository here); start one with: xaden project create <name>, or adopt an existing repository with: xaden project adopt"
# shellcheck disable=SC2034 # read by xaden.sh, fetch.sh and aidd.sh
NOT_ADOPTED_MESSAGE="this repository has not adopted Xaden; run: xaden project adopt"

# change_worktree_path <project root> <slug> (REQ-168): where a command that opens a change worktree puts it:
# in the project's worktrees/ folder (REQ-090) when there is one, else beside the project as <repo>-<slug>.
change_worktree_path() {
  if [ -d "$1/worktrees" ]; then printf '%s/worktrees/%s\n' "$1" "$2"; else printf '%s/%s-%s\n' "$(dirname "$1")" "$(basename "$1")" "$2"; fi
}

# is_project_name <name>: true for a safe directory/package name (lowercase letters, digits,
# hyphens and dots; starts with a letter; no trailing dot and no empty part between dots;
# 2-51 characters). Matches the whole value with spelled-out classes: no line-by-line match (REQ-158), no locale ranges.
is_project_name() {
  case "$1" in *. | *..* | *[!abcdefghijklmnopqrstuvwxyz0123456789.-]* | [!abcdefghijklmnopqrstuvwxyz]*) return 1 ;; esac
  [ "${#1}" -ge 2 ] && [ "${#1}" -le 51 ]
}

# is_remote_url <url>: true for a Git remote Xaden may add (REQ-161): https://host/path, ssh://host/path or
# user@host:path, with a short list of characters, a host that does not start with "-" and no password in the
# address. Matches the whole value (a case pattern, not grep); ext::, file:, options and control characters fail.
is_remote_url() {
  local url=$1 authority
  case "$url" in
    *[!A-Za-z0-9._~:/@%+=?#,-]* | "") return 1 ;;
    https://?* | ssh://?*)
      authority=${url#*://}
      authority=${authority%%/*}
      case "$authority" in "" | -* | *@-* | *:*@*) return 1 ;; esac ;;
    -* | *://* | *::*) return 1 ;;
    ?*@?*:?*) case "${url#*@}" in -* | :*) return 1 ;; esac ;;
    *) return 1 ;;
  esac
}

# --- versions and checksums (REQ-071, REQ-072) ------------------------------------------

# sha256_stdin: filter; the SHA-256 (hex) of stdin.
sha256_stdin() {
  if has_command sha256sum; then sha256sum | awk '{ print $1 }'; else shasum -a 256 | awk '{ print $1 }'; fi
}

# extract_tree <repo> <tree-ish> <dest>: unpack the committed tree of <repo> into <dest>.
# Through a file, not a pipe: macOS tar stops at the end marker, and git archive, still writing its
# padding, then dies of SIGPIPE under pipefail (exit 141).
extract_tree() {
  local file rc=0
  file="$(mktemp)" || return 1
  if ! { git -C "$1" archive --format=tar -o "$file" "$2" && tar -xf "$file" -C "$3"; }; then rc=1; fi
  rm -f "$file"
  return "$rc"
}

# copy_files <src> <dest> <tar-args...>: copy what `tar -c <tar-args...>` selects in <src> into <dest>.
# Through a file for the same reason as extract_tree (a tar-to-tar pipe dies of SIGPIPE on macOS).
copy_files() {
  local src=$1 dest=$2 file rc=0
  shift 2
  file="$(mktemp)" || return 1
  if ! { tar -cf "$file" -C "$src" "$@" && tar -xf "$file" -C "$dest"; }; then rc=1; fi
  rm -f "$file"
  return "$rc"
}

# tree_checksum <dir> [like]: SHA-256 over the paths and contents of the files of an Xaden tree.
# A git checkout counts the files its last commit puts into a release archive (maintainer files are
# export-ignored, REQ-094), an extracted release all files; both give the same value for the same
# release; it fails when the tree holds a link or special file (REQ-139). Two checksum versions exist
# (REQ-147): a bare hex value (version 1, every pin and signature made so far) hashes paths and contents;
# "mode1:<hex>" also hashes whether each file is executable. The version is the one <like> is written in
# (an existing pin or signed checksum); without <like> it is mode1. The CI workflow of an adopted project
# recomputes both with the same find, sed, sort and sha256 steps (scripts/adopt/ci.yml).
tree_checksum() {
  local dir=$1 like=${2:-} staging="" checksum odd with_mode=1
  case "$like" in "" | mode1:*) ;; *) with_mode=0 ;; esac
  if [ -e "$dir/.git" ]; then
    staging="$(mktemp -d)"
    extract_tree "$dir" HEAD "$staging" || { rm -rf "${staging:?}"; return 1; }
    dir=$staging
  fi
  # A link or special file is not hashed by the find below, so it could carry code the checksum skips (REQ-139).
  odd="$(cd "$dir" && find . ! -type f ! -type d | head -n 1)"
  if [ -n "$odd" ]; then
    [ -z "$staging" ] || rm -rf "${staging:?}"
    echo "ERROR: ${odd#./} is neither a regular file nor a folder; the checksum of a tree needs plain files only" >&2
    return 1
  fi
  checksum="$(
    cd "$dir" || exit
    find . -type f | sed 's|^\./||' |
      LC_ALL=C sort |
      while IFS= read -r file; do
        mode=""
        if [ "$with_mode" = 1 ]; then if [ -x "$file" ]; then mode=" x"; else mode=" -"; fi; fi
        printf '%s%s  %s\n' "$(sha256_stdin <"$file")" "$mode" "$file"
      done |
      sha256_stdin
  )"
  [ -z "$staging" ] || rm -rf "${staging:?}"
  if [ "$with_mode" = 1 ]; then printf 'mode1:%s\n' "$checksum"; else printf '%s\n' "$checksum"; fi
}

# checksum_matches <dir> <checksum>: true when the tree has that checksum, in the version it is written in.
checksum_matches() { [ "$(tree_checksum "$1" "$2")" = "$2" ]; }

# The installed versions of Xaden besides the one that runs: one folder per version.
xaden_home() { printf '%s' "${XADEN_HOME:-${XDG_DATA_HOME:-${HOME:?HOME is not set}/.local/share}/xaden}"; }
versions_dir() { printf '%s/versions' "$(xaden_home)"; }

# --- signed releases only (REQ-103) ------------------------------------------------------

# load_signature_policy <conf>: sets SIGNATURE_REQUIRED to 1 when the project says
# "require-signature = true", else 0. A key that is absent means false; a key that is present with
# any other value, an empty one included, dies: the control must not turn off by a typo.
# Not a command substitution on purpose: die has to end the calling script.
SIGNATURE_REQUIRED=0
# shellcheck disable=SC2034 # SIGNATURE_REQUIRED is read by scripts/fetch.sh and scripts/xaden.sh
load_signature_policy() {
  local value
  SIGNATURE_REQUIRED=0
  conf_keys "$1" require-signature | grep -qx require-signature || return 0
  value="$(conf_get "$1" require-signature)"
  case "$value" in
    true) SIGNATURE_REQUIRED=1 ;;
    false) SIGNATURE_REQUIRED=0 ;;
    *) die "xaden/xaden.conf: require-signature must be true or false (got: $value)" ;;
  esac
}

# signed_record <version>: where the checksum the maintainer signed for an installed version is kept.
# Next to the versions folder, not inside it: the folder's checksum must stay the release's.
signed_record() { printf '%s/%s.signed' "$(versions_dir)" "$1"; }

# pick_checksum <checksums> <like>: the one of the signed <checksums> (one per line) in the checksum version
# of <like>, a pin or nothing. A release signed before mode1 has only version 1, which then stands for both.
pick_checksum() {
  local picked
  case "$2" in
    "" | mode1:*) picked="$(printf '%s\n' "$1" | grep -m1 '^mode1:' || true)" ;;
    *) picked="$(printf '%s\n' "$1" | grep -m1 -v '^mode1:' || true)" ;;
  esac
  [ -n "$picked" ] || picked="$(printf '%s\n' "$1" | head -n 1)"
  printf '%s' "$picked"
}

# signed_like <version>: the signed checksum on record for an installed version, in the newest checksum version
# it has, or nothing; it tells tree_checksum which version a new pin of that release is written in (REQ-147).
signed_like() {
  local record
  record="$(signed_record "$1")"
  [ -f "$record" ] || return 0
  pick_checksum "$(cat "$record")" ""
}

# installation_authenticated <version> <dir> [pinned-checksum]: true when the files in <dir> are
# exactly what the maintainer signed for <version> (and, when given, what the project pins). A git
# checkout or worktree never is: tree_checksum hashes its last commit, not the files that run.
installation_authenticated() {
  local record signed
  [ ! -e "$2/.git" ] || return 1
  record="$(signed_record "$1")"
  [ -f "$record" ] || return 1
  # the record holds every checksum version the maintainer signed (REQ-147); the pin picks the one to match
  if [ -n "${3:-}" ]; then
    grep -qxF "$3" "$record" && checksum_matches "$2" "$3"
    return
  fi
  while IFS= read -r signed; do
    [ -z "$signed" ] || ! checksum_matches "$2" "$signed" || return 0
  done <"$record"
  return 1
}

# The version that runs when you type `xaden`: a link to one folder of versions/ (REQ-097). The
# `xaden` command links to current/scripts/xaden.sh, so an upgrade only moves this one link.
current_link() { printf '%s/current' "$(xaden_home)"; }

# switch_current <version>: points `current` at an installed version; nothing else changes, so a
# failed download or check before this call leaves the old version active.
# shortcut: ln -sfn replaces the link in two steps (not one rename), fine for a command nobody runs
# in the same microsecond; upgrade to a rename if that ever bites.
switch_current() {
  [ -x "$(versions_dir)/$1/scripts/xaden.sh" ] || die "Xaden $1 is not installed in $(versions_dir)"
  ln -sfn "versions/$1" "$(current_link)"
}

# is_xaden_link <path>: true for a symbolic link to some Xaden's scripts/xaden.sh (this layout or an older one).
is_xaden_link() { [ -L "$1" ] && case "$(readlink "$1")" in */scripts/xaden.sh) true ;; *) false ;; esac; }

# newest_version <version...>: the highest MAJOR.MINOR.PATCH of those given.
newest_version() { printf '%s\n' "$@" | sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1; }

# --- what an adopted project records outside xaden/ (REQ-073, REQ-080) ---------------------

FOOTPRINT_FILE="xaden/footprint.txt"

# note_footprint <dir> <kind> <path>: records a path outside xaden/ so `xaden project remove` can undo it.
note_footprint() {
  mkdir -p "$1/xaden"
  grep -qxF "$2 $3" "$1/$FOOTPRINT_FILE" 2>/dev/null || printf '%s %s\n' "$2" "$3" >>"$1/$FOOTPRINT_FILE"
}

# move_claude_md <dir>: Claude Code skips every AGENTS.md while a CLAUDE.md exists (REQ-193). Appends the text of
# the root CLAUDE.md, without its @AGENTS.md lines, to AGENTS.md under "## Moved from CLAUDE.md", deletes CLAUDE.md
# and drops the CLAUDE.md entries of older adoptions from the footprint. A CLAUDE.md that links to AGENTS.md is
# deleted; any other link, on either file, stays as it is with a warning, so no text is lost.
move_claude_md() {
  local dir=${1:?move_claude_md needs a directory} rest link="" gap=""
  local claude="$dir/CLAUDE.md" agents="$dir/AGENTS.md" footprint="$dir/$FOOTPRINT_FILE"
  [ ! -L "$claude" ] || link="$(readlink "$claude")"
  if [ -L "$agents" ] || { [ -n "$link" ] && [ "$link" != AGENTS.md ] && [ "$link" != ./AGENTS.md ]; }; then
    warn "CLAUDE.md or AGENTS.md is a symbolic link, so Xaden leaves both as they are; Claude Code skips AGENTS.md while CLAUDE.md exists"
    return 0
  fi
  if [ -f "$claude" ] && [ ! -L "$claude" ]; then
    rest="$(grep -vx '@AGENTS.md' "$claude" || true)"
    if [ -n "$(printf '%s' "$rest" | tr -d '[:space:]')" ]; then
      if [ -s "$agents" ]; then
        gap=$'\n'
        [ -z "$(tail -c 1 "$agents")" ] || gap=$'\n\n'
      fi
      printf '%s## Moved from CLAUDE.md\n\n%s\n' "$gap" "$rest" >>"$agents"
      info "moved the text of CLAUDE.md to the end of AGENTS.md: Claude Code reads AGENTS.md only while no CLAUDE.md exists"
    fi
  fi
  if [ -e "$claude" ] || [ -L "$claude" ]; then rm -f "$claude"; info "deleted CLAUDE.md"; fi
  if [ -f "$footprint" ] && grep -Eq '^(created-)?line CLAUDE\.md$' "$footprint"; then
    rm -f "$footprint.new" # a checked-in link there must not be written through
    grep -Ev '^(created-)?line CLAUDE\.md$' "$footprint" >"$footprint.new" || true
    mv "$footprint.new" "$footprint"
  fi
}

# command_name <prompt>: the slash command that starts a prompt. Every Xaden command carries the
# xaden- prefix (REQ-087), so it is told apart from the commands of other tools.
command_name() {
  case "$1" in
    code-review) echo xaden-review ;;
    security-review) echo xaden-security ;;
    requirements-update) echo xaden-requirements ;;
    documentation) echo xaden-docs ;;
    *) echo "xaden-$1" ;;
  esac
}

# command_kinds <assistants>: the command file layouts a comma separated list of assistants needs
# (REQ-080, REQ-081). Layouts checked against the vendors' documentation on 2026-10-16:
#   claude   .claude/commands/<name>.md          (REQ-080)
#   copilot  .github/prompts/<name>.prompt.md    https://code.visualstudio.com/docs/copilot/customization/prompt-files
#            front matter description/argument-hint; input is written ${input:task:...}; run as /<name>
#   skills   .agents/skills/<name>/SKILL.md      Mistral Vibe: https://docs.mistral.ai/vibe/code/cli/skills
#            (user-invocable, default true; the folder must be trusted); Codex CLI: https://learn.chatgpt.com/docs/build-skills
#            (name and description required; run as $<name> or /skills). Both read the same files.
# Codex documents no repository level custom slash commands or prompts, so a skill is its only mechanism.
command_kinds() {
  local kinds="" assistant kind
  for assistant in $(printf '%s' "$1" | tr ',' ' '); do
    case "$assistant" in
      claude) kind=claude ;;
      copilot) kind=copilot ;;
      vibe | codex) kind=skills ;;
      *) continue ;;
    esac
    case " $kinds " in *" $kind "*) ;; *) kinds="$kinds $kind" ;; esac
  done
  printf '%s' "${kinds# }"
}

# command_path <kind> <name>: where the command file of that layout lives.
command_path() {
  case "$1" in
    claude) echo ".claude/commands/$2.md" ;;
    copilot) echo ".github/prompts/$2.prompt.md" ;;
    skills) echo ".agents/skills/$2/SKILL.md" ;;
  esac
}

# command_text <kind> <name> <prompt> <title>: the whole file. Never the prompt text itself, so a
# team prompt in xaden/prompts/ is the one every assistant runs.
command_text() {
  local kind=$1 name=$2 prompt=$3 title=$4
  case "$kind" in
    claude)
      # shellcheck disable=SC2016 # $ARGUMENTS is text for the assistant, not for this shell
      printf -- '---\ndescription: %s\n---\n\nRun `xaden prompt %s` and follow it. Task input: $ARGUMENTS\n' "$title" "$prompt" ;;
    copilot)
      # shellcheck disable=SC2016 # ${input:...} is Copilot's variable syntax
      printf -- '---\ndescription: %s\nargument-hint: what the task is\n---\n\nRun `xaden prompt %s` and follow it. Task input: ${input:task:describe the task}\n' "$title" "$prompt" ;;
    skills)
      # shellcheck disable=SC2016 # the backticks are Markdown for the assistant, not command substitution
      printf -- '---\nname: %s\ndescription: %s. Use only when the user asks for it by name (%s).\n---\n\nRun `xaden prompt %s` and follow it. Task input: whatever the user wrote after the name.\n' \
        "$name" "$title" "$name" "$prompt" ;;
  esac
}

# sync_commands <dir> <tools-dir> <assistants> [old-tools-dir]: makes the command files of those
# assistants match the prompts of those tools (REQ-080, REQ-081). A file Xaden wrote and the person did
# not edit (it equals what the old tools would write) is brought up to date. An edited one stays as it
# is and the new text goes next to it as <file>-dist (REQ-100). A file Xaden did not write is left alone.
# Only the files the footprint lists as Xaden's own are removed when their prompt is gone.
sync_commands() {
  local dir=$1 tools=$2 assistants=$3 old=${4:-} kind prompt name file wanted="" stale new_text old_text current
  for kind in $(command_kinds "$assistants"); do
    for prompt in "$tools"/prompts/*.md; do
      prompt="$(basename "$prompt" .md)"
      [ "$prompt" != 00-index ] || continue
      name="$(command_name "$prompt")"
      file="$(command_path "$kind" "$name")"
      wanted="$wanted $file"
      new_text="$(command_text "$kind" "$name" "$prompt" "$(sed -n 's/^title: //p' "$tools/prompts/$prompt.md" | head -n 1)")"
      if [ -e "$dir/$file" ]; then
        if ! grep -qxF "file $file" "$dir/$FOOTPRINT_FILE" 2>/dev/null; then
          info "skipped $file: it exists already and stays as it is"
          continue
        fi
        current="$(cat "$dir/$file")"
        [ "$current" != "$new_text" ] || continue
        old_text=""
        if [ -n "$old" ] && [ -f "$old/prompts/$prompt.md" ]; then
          old_text="$(command_text "$kind" "$name" "$prompt" "$(sed -n 's/^title: //p' "$old/prompts/$prompt.md" | head -n 1)")"
        fi
        if [ "$current" = "$old_text" ]; then
          printf '%s\n' "$new_text" >"$dir/$file"
        else
          printf '%s\n' "$new_text" >"$dir/$file-dist"
          note_footprint "$dir" file "$file-dist"
          info "kept $file, which you edited; the new version is in $file-dist"
        fi
        continue
      fi
      mkdir -p "$dir/$(dirname "$file")"
      printf '%s\n' "$new_text" >"$dir/$file"
      note_footprint "$dir" file "$file"
    done
  done
  stale="$(grep -E '^file (\.claude/commands/[a-z0-9-]+\.md|\.github/prompts/[a-z0-9-]+\.prompt\.md|\.agents/skills/[a-z0-9-]+/SKILL\.md)$' "$dir/$FOOTPRINT_FILE" 2>/dev/null | cut -d' ' -f2 || true)"
  for file in $stale; do
    case " $wanted " in *" $file "*) continue ;; esac
    rm -f "${dir:?}/$file"
    (cd "$dir" && rmdir -p "$(dirname "$file")" 2>/dev/null) || true
    rm -f "$dir/$FOOTPRINT_FILE.new" # a checked-in link there must not be written through
    grep -vxF "file $file" "$dir/$FOOTPRINT_FILE" >"$dir/$FOOTPRINT_FILE.new" || true
    mv "$dir/$FOOTPRINT_FILE.new" "$dir/$FOOTPRINT_FILE"
  done
}
