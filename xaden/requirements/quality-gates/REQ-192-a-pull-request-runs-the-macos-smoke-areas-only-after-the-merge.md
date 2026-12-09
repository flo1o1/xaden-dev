---
id: REQ-192
type: job
epic: quality-gates
priority: should
status: approved
updated: 2026-12-09
---

# A pull request runs no macOS job; macOS runs after the merge

## Job

When GitHub has no macOS runner free for a pull request, I want the pull request to stay mergeable, so I can land a change without re-running cancelled macOS jobs again and again.

## Acceptance criteria

- Given a pull request, then the smoke areas it selects (REQ-114) and the fast offline checks (`fast`) run on `ubuntu-latest` only; no job of the pull request waits for a macOS runner.
- Given a merge into `main`, then `fast` and every smoke area run on both systems, as before (REQ-088).
- Given the gate, then both names the ruleset on `main` requires, `check (ubuntu-latest)` and `check (macos-latest)`, still exist and pass only when every job that ran passed; the ruleset is unchanged.
- Given the maintainer guide, then it says that a macOS-only failure shows up on `main` after the merge, and that a change to scripts that behave differently on macOS should run its smoke area locally on macOS before the pull request.

Refs: REQ-114, REQ-088.
