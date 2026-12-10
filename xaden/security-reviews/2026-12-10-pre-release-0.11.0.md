# Security review 2026-12-10 — release 0.11.0

- Reviewer: AI assistant, at the user's request, before the tag.
- Version / commit: `git diff v0.10.2..origin/main` at the start of the release branch.
- Threat model: `xaden/threat-model.md`, ASVS L1.

## Scope

Shipped code changed in `scripts/scaffold-lib.sh` (new `move_claude_md`, `copy_files`), `scripts/adopt-lib.sh`,
`scripts/adopt.sh`, `scripts/create.sh` and `scripts/fetch.sh` (REQ-193; the tar fix of PR 172), and template text
(`template/AGENTS.md`, `template/prompts/00-index.md`, `template/docs/`). Not shipped: smoke tests, requirements, guides and
the maintainer `AGENTS.md`, read for consistency only.

## Evidence

- `move_claude_md` acts only on the root `CLAUDE.md` and `AGENTS.md` of the repository being adopted, or of the upgrade
  worktree of `xaden project pin`. Input is repository content the team already treats as assistant rules; it is moved, not
  executed or interpreted (`grep -vx`, `printf '%s'`).
- Links: when `AGENTS.md` is a link, or `CLAUDE.md` links anywhere but `AGENTS.md`, nothing is written or deleted and a warning
  names the reason, so no text is written through a link or lost. A `CLAUDE.md` that links to `AGENTS.md` is removed as a link
  (`rm -f`), never followed.
- Found during this review and fixed before the tag (PR 185): rewriting the footprint wrote to `xaden/footprint.txt.new`,
  which a repository could check in as a link to a file outside it, so `xaden project pin` could overwrite a file the person can
  write. Two places did this: the new `move_claude_md` and, since earlier releases, the removal of stale command files in
  `sync_commands` (REQ-080). Both now remove the path before they write it, and `mv` replaces the footprint itself. A smoke
  assert plants such a link and checks the target stays untouched (red before the fix, green after).
- Moving rules from `CLAUDE.md` into `AGENTS.md` changes no trust boundary: Claude Code already loaded `CLAUDE.md` as rules;
  other assistants now read the same text. The adopt plan (`--plan`) shows the move before anything is changed, and the change
  lands on its own branch for review (REQ-067, REQ-073).
- `copy_files` uses a private `mktemp` file instead of a tar pipe; its content is the repository copy `--plan` already made.
- Smoke: adoption-setup, adoption-versions, project-setup, requirements and assistant-guidance green locally; CI green on both
  systems (PR 184).

## Limitations

A scoped code review is not proof of security. A `CLAUDE.md` in a subfolder is not migrated and keeps hiding the
`AGENTS.md` files below it from Claude Code; this is documented behaviour, not a vulnerability. A `xaden/` folder that is itself
a link is out of scope, as for every other write into it.

## Findings

One low finding (write through a checked-in link beside the footprint, in new and in older code), fixed before the release.

## Remediation summary

Fixed in PR 185; no open finding.
