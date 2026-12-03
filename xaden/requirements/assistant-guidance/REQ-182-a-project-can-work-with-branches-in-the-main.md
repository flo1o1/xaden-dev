---
id: REQ-182
type: job
epic: assistant-guidance
priority: should
status: approved
updated: 2026-12-03
paths: template/docs/rules/git.md, template/scripts/layout.sh, scripts/adopt.sh, scripts/adopt-lib.sh, template/scripts/check-settings.sh
---

# A project can work with branches in the main checkout instead of worktrees

## Job

When my project runs in a place that sees only one checkout (a container stack with a bind mount of the working tree, fixed ports, a local database, a device), I want to set `workflow = branches` in `xaden/xaden.conf`, so I can work on one branch at a time in that checkout and the assistant never starts a worktree the running system cannot see.

## Acceptance criteria

- Given `xaden/xaden.conf` without `workflow` or with `workflow = worktrees`, then the generated rules are the same as before: one worktree per change under `worktrees/`.
- Given `workflow = branches`, then `xaden/RULES.md` and `xaden doc rules-git` tell the assistant to work on one branch per change in the main checkout, one change at a time, with a clean `git status` (commit or stash) before switching branches, and they state that cost; no rule or prompt tells it to create a worktree.
- Given either workflow, then the rules about never committing on `main`/`master`, the pull request the assistant opens and never merges, the `Refs:` trailer and all checks are the same.
- Given another value of `workflow`, then `xaden check` fails and names the valid ones.
- Given a pull request that changes `workflow`, then the settings check reports it like `mode` (REQ-137, REQ-160): it is a controlled key.
- Given `xaden project adopt --workflow worktrees|branches`, then the choice is written to `xaden/xaden.conf`, and `worktrees` also adds the git-ignored `worktrees/` folder (REQ-090). Without the option a terminal gets the question; `--yes` and no terminal keep `worktrees` without the folder. The options `--worktrees` and `--no-worktrees` are removed (breaking change).
- The commit hook's refusal on `main` names both ways to start a change.

Not in scope: a hook that warns when a branch is switched with uncommitted changes (git already refuses a switch that would overwrite them; the rest is rule text), and a suggestion of `branches` from `adopt --scan` when a compose file bind-mounts the repository.

Refs: issue 152 (flo1o1/xaden-dev); replaces the adopt options of REQ-090.
