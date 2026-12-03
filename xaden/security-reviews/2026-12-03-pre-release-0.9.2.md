# Security review 2026-12-03 — releases 0.9.1 and 0.9.2 (after the fact)

- Reviewer: AI assistant, at the user's request, after both releases were tagged. The release prompt asks for this review before the tag; it was skipped for 0.9.1 and 0.9.2.
- Version / commit: `git diff v0.9.0..v0.9.2` (tag `v0.9.2`, merge commit `36ea419`).
- Threat model: `xaden/threat-model.md`, ASVS L1.

## Scope

Reviewed every non-documentation change since `v0.9.0`:

- REQ-174 (0.9.1): `template/scripts/label-accepted.sh`, `template/scripts/check-settings.sh`, `scripts/adopt/settings-gate.yml`.
- REQ-175 (0.9.2): `local_requirement_numbers` in `template/scripts/requirements-lib.sh` and its caller in `template/scripts/req.sh`.

Tests, changelog, guides and the requirement files were read for consistency only. Download and signature code, and everything unchanged since `v0.9.0`, are out of scope. Web, authentication and session controls do not apply.

## Evidence

- REQ-174: the workflow reads `settings-review` from `xaden/xaden.conf` of the checked-out base branch, so a pull request cannot enable `solo` for itself. Only the exact value `solo` counts; `team`, `SOLO` and everything else mean team (smoke test `REQ-174`).
- `settings-review` is a controlled key of `check-settings.sh`, so a pull request that adds or changes it is reported and fails without the label.
- `label-accepted.sh` still requires the label to be the latest event, added after the last push (head commit date or force push); `solo` only drops the author comparison. An unknown mode prints `false`.
- The mode reaches the script as a quoted argument and `jq --argjson solo` only ever receives `true` or `false`; no injection path.
- An older pinned Xaden without the fifth argument stays at team behaviour (fails closed).
- REQ-175: `number` comes from a `sed` expression that matches digits only, so the numeric comparisons cannot be fed text. Worktree paths and branch names are printed to stderr only.
- `STRICT=1 scripts/check-scaffold.sh` passed for 0.9.1 (15 checks, 1685 smoke assertions); both release pull requests passed CI on Linux and macOS. `xaden/security-exceptions.md` does not exist, so there are no exceptions to expire.

## Limitations

A scoped code review is not proof of security. For 0.9.2 only the diff was read; its tests were not rerun for this review. Not tested: hostile local refs and worktree paths with control characters or newlines.

## Findings

No confirmed exploitable finding.

#### Accepted risk (REQ-174, by design)

With `settings-review = solo` the pull request's author can accept their own settings change, so the label is a self-review. Anyone with the right to label (and to merge) can then change `check.*` commands that run in CI. This is the project's own choice in its base branch and is documented in the guide "What Xaden checks". Teams with a second maintainer should leave the default.

#### Low (REQ-175)

`local_requirement_numbers` passes `%(refname:short)` as a bare argument to `git ls-tree`. A local branch whose ref name starts with `-` (possible with `git update-ref`, not with `git branch`) would be read as an option. It needs a hostile local ref, which already means local code execution, so no change is required. Using `%(refname)` (`refs/heads/...`) closes it. A worktree path with a newline would also split a record in the `while read` loop and skew the number; the effect is a wrong next number, caught by the duplicate-number check in `xaden check`.

## Remediation summary

None required. Optional hardening: use the full ref name in `local_requirement_numbers`. Re-review if `settings-review` gains values or the label rules change.
