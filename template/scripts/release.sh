#!/usr/bin/env bash
# Cuts a release: bumps VERSION (SemVer), stamps CHANGELOG and docs, commits, tags. Never pushes.
# Refuses to release while the guides, SECURITY.md or the threat model contain TODO markers.
# Usage: scripts/release.sh <major|minor|patch|pre|final> [--pre <id>]
#   major = breaking change, minor = backwards-compatible feature, patch = bug fix
#   --pre <id> makes a pre-release (0.0.0 minor --pre alpha: 0.1.0-alpha); pre = the next one
#   (alpha, alpha.2, or --pre beta); final = drops the suffix (REQ-166). Each pre-release gets its own changelog section.
set -euo pipefail

# SCRIPTS: where the tooling lives. ROOT: the repository it works on; PROJECT_ROOT lets
# another repository (e.g. the scaffold itself) reuse these scripts.
SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${PROJECT_ROOT:-$(cd "$SCRIPTS/.." && pwd)}"
# shellcheck source=SCRIPTDIR/lib.sh
source "$SCRIPTS/lib.sh"
cd "$ROOT"
layout_init "$ROOT"

# stamp_release <version>: writes the version into the changelog and VERSION; an adopted project has no guides to stamp (REQ-066).
stamp_release() {
  stamp_changelog CHANGELOG.md "$1" && printf '%s\n' "$1" >VERSION
}

main() {
  local part=${1:-} pre_id="" usage current next fragments fragment
  local release_files=(VERSION CHANGELOG.md)
  if [ ! -f VERSION ] || [ ! -f CHANGELOG.md ]; then
    die "xaden project release stamps VERSION and CHANGELOG.md; this repository has no such pair. Create them (VERSION: 0.0.0, CHANGELOG.md with a '## [Unreleased]' section) or release with your own process"
  fi
  usage="scripts/release.sh <major|minor|patch|pre|final> [--pre <id>]"
  [ -n "$part" ] || die "usage: $usage"
  shift
  if [ "${1:-}" = "--pre" ]; then pre_id=${2:-}; [ -n "$pre_id" ] || die "usage: $usage"; shift 2; fi
  [ "$#" -eq 0 ] || die "usage: $usage"
  git rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository"
  [ -z "$(git status --porcelain)" ] || die "working tree not clean; commit or stash first"

  current="$(tr -d '[:space:]' <VERSION)"
  next="$(bump_version "$current" "$part" "$pre_id")"
  ensure_tag_absent "v$next" # all validation happens before the first change (REQ-024)
  require_security_review "$REVIEWS_DIR" "$next"
  fragments="$(changelog_fragments .)"
  while IFS= read -r fragment; do
    [ -z "$fragment" ] || release_files+=("$fragment")
  done <<<"$fragments"

  "$SCRIPTS/check.sh" --strict # every required tool must run (REQ-019)
  "$SCRIPTS/check-requirements.sh" --release || die "replace template placeholders in the requirements first"
  "$SCRIPTS/check-docs.sh" --release ||
    die "documentation incomplete (files named above): guides via /xaden-docs; fill SECURITY.md and docs/threat-model.md"
  stamp_release_or_restore stamp_release "$next" "${release_files[@]}"
  commit_release_or_restore "chore(release): v$next" "${release_files[@]}"
  tag_release_or_report "v$next"
  info "released v$next (not pushed; run: git push --follow-tags)"
}

main "$@"
