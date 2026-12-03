---
id: REQ-177
type: job
epic: project-setup
priority: should
status: approved
updated: 2026-12-03
paths: scripts/adopt/ci.yml, scripts/adopt/settings-gate.yml
---

# Generated CI cancels superseded runs of a pull request

## Job

When I push to a pull request again, or add or remove a label, while an older run of the same pull request still waits or runs, I want the workflows that `xaden project adopt` generates to cancel that older run, so I can get the result for the current commit sooner on a small runner.

## Acceptance criteria

- Given the generated `.github/workflows/xaden.yml` and `.github/workflows/xaden-settings.yml`, then each has a `concurrency` group that holds the workflow name and the pull request number, and `cancel-in-progress` is true only for the `pull_request` and `pull_request_target` events.
- Given a push to the default branch, then its run gets a group of its own (the commit), so no other run is cancelled.
- Given the settings gate is cancelled by a newer `labeled` or `synchronize` event, then the newer run reads the current timeline, so the label rule (REQ-160) still judges the newest state.
- Given a project that adopted earlier, then its workflows change only through `xaden project pin`, which offers them as `-dist` files.

Refs: issue 142 (flo1o1/xaden-dev).
