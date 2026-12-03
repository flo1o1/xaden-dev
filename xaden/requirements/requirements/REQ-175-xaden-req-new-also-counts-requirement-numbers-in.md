---
id: REQ-175
type: job
epic: requirements
priority: should
status: approved
updated: 2026-12-03
paths: template/scripts/req.sh, template/scripts/requirements-lib.sh
---

# xaden req new also counts requirement numbers in other worktrees and local branches

## Job

When I draft requirements in several worktrees on one machine at the same time, I want `xaden req new` to also count the drafts in the other worktrees and local branches, so I can keep every `REQ-nnn` unique without pushing first.

## Acceptance criteria

- Given two worktrees from the same `main`, when the first has drafted a requirement that is neither committed nor pushed and the second then runs `xaden req new`, then the second gets a different number.
- Given a local branch holds a higher number than the working tree, when `xaden req new` runs, then it numbers above it and names the branch.
- Given a worktree path from `git worktree list` no longer exists, when `xaden req new` runs, then it skips that path and still works.
- Given an existing project, then no existing requirement file, number or index entry changes.

Refs: issue 155 (flo1o1/xaden-dev), follow-up of REQ-169.
