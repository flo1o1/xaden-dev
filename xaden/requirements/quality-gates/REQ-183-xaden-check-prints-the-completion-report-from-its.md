---
id: REQ-183
type: job
epic: quality-gates
priority: should
status: approved
updated: 2026-12-03
paths: template/scripts/check.sh, template/scripts/lib.sh, template/scripts/gate.sh, template/docs/rules/checks.md
---

# xaden check prints the completion report from its own results and verifies a pasted one

## Job

When an assistant ends a task with a completion report, I want the "Checks run" and "Checks skipped" lines to come from the last real run of `xaden check`, and a pasted report that does not match that run to fail, so I can trust the report instead of the assistant's wording.

## Acceptance criteria

- Given a full run of `xaden check`, then it records each check with its state (passed, failed, warned, skipped) and up to five lines of a failing check's output in `xaden/last-check` under the repository's git directory, never in the working tree; each worktree has its own record.
- Given `xaden check --report`, then after the run it prints the `COMPLETION REPORT` block with one line per check and state, the quoted failing lines, the skipped checks with their reason, and placeholders for the unresolved findings and the acceptance evidence; the exit status is the run's.
- Given `xaden check --verify-report <file>`, then nothing runs, and it fails when the pasted block lists a check with another state than the last run (for example passed when it failed or never ran, run when it was skipped), leaves a recorded check out, or when the last run is older than the current `HEAD` or working tree; a matching report passes.
- Given no recorded run, then `--verify-report` fails and says to run `xaden check --report` first.
- Given the rules (`docs/rules/checks.md`), then they tell the assistant to paste the block `xaden check --report` prints instead of writing the lines itself.

Not in scope: a check kind that reads a prior result (the issue's third point); `check.<kind>` lines cover it today.

Refs: issue 149 (flo1o1/xaden-dev).
