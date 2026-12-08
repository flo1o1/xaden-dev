---
id: REQ-192
type: job
epic: quality-gates
priority: should
status: approved
updated: 2026-12-08
---

# A pull request runs the macOS smoke areas only after the merge

## Job

When GitHub has no macOS runner free for a pull request, I want the pull request to stay mergeable, so I can land a change without re-running cancelled macOS jobs again and again.

## Acceptance criteria

- Given a pull request, then the smoke areas it selects (REQ-114) run on `ubuntu-latest` only; on `macos-latest` only the fast offline checks run (`fast`).
- Given a merge into `main`, then every smoke area runs on both systems, as before (REQ-088).
- Given the gate, then both names the ruleset on `main` requires, `check (ubuntu-latest)` and `check (macos-latest)`, still exist and pass only when every job that ran passed; the ruleset is unchanged.
- Given the maintainer guide, then it says that a macOS-only smoke failure shows up on `main` after the merge, and that a change to scripts that behave differently on macOS should run its smoke area locally on macOS before the pull request.

Refs: REQ-114, REQ-088.
