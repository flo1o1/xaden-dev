---
id: REQ-184
type: job
epic: quality-gates
priority: should
status: approved
updated: 2026-12-03
paths: template/scripts/check.sh, template/scripts/report-lib.sh, template/scripts/check-settings.sh
---

# A check can be delegated to a CI job and is never counted as passed

## Job

When a check of my project can only run inside a container or in the project's own CI (dependencies installed in an image, hardware in the loop), I want to declare it as delegated to a named CI job, so I can neither leave a silent gap nor map a command that only works on one machine, and still see whether that job passed for the commit I am on.

## Acceptance criteria

- Given `delegate.<kind> = ci:<job-id>` in `xaden/xaden.conf`, then `xaden check` does not report `<kind>` as a gap, never counts it as passed, and prints `DELEGATED: <kind> (CI job <job-id>: <state>)`.
- Given the job id is not a job of any workflow under `.github/workflows/` or `.forgejo/workflows/`, then the check fails in `strict` mode and in CI, and warns otherwise.
- Given a run outside CI with `gh` available, then the state is the conclusion of that job for the current commit (`passed`, `failed`, `pending`, or `not run for this commit`); without `gh` it is `not verified (gh not available)`. In CI the state is `runs in this CI` (the job runs in parallel and has no result yet).
- Given `xaden check --report` (REQ-183), then delegated checks are listed in their own section `Checks delegated`, with that state, apart from the checks run and skipped, and `--verify-report` compares them as well.
- Given a pull request that adds or changes a `delegate.*` line, then the settings check reports it like `mode`: it is a controlled key (REQ-137, REQ-160).
- A value other than `ci:<job-id>` fails the check with the valid form.

Not in scope: `container:<command>` (a mapped `check.<kind> = docker compose exec ...` covers a local container run today). Merging is guarded only when the job is a required status check of the branch protection; the guide says so, and that a private GitHub repository on the free plan has none.

Refs: issue 153 (flo1o1/xaden-dev); builds on REQ-183.
