# Security review 2026-12-08 — release 0.10.0

- Reviewer: AI assistant, at the user's request, before the tag. The user approved running the release unattended; fixes would need their approval.
- Version / commit: `git diff v0.9.2..bf544dc` (code `main` at the start of the release branch).
- Threat model: `xaden/threat-model.md`, ASVS L1.

## Scope

Every non-documentation change since `v0.9.2`:

- REQ-176: `template/scripts/release.sh` refuses a version without a security review.
- REQ-177: concurrency groups in the scaffold's own CI.
- REQ-181: `xaden project add-preset --only` and detection of existing tool configuration (`scripts/adopt-lib.sh`, `scripts/xaden.sh`).
- REQ-182: the `workflow` setting (`template/scripts/layout.sh`, `render_rules`).
- REQ-183: `xaden check --report` and `--verify-report` (`template/scripts/report-lib.sh`, `template/scripts/lib.sh`, `template/scripts/check.sh`).
- REQ-184: `delegate.<kind> = ci:<job-id>` and the CI status lookup (`template/scripts/check.sh`).
- REQ-185 to REQ-188: Forgejo (`scripts/adopt/settings-gate.yml`, `scripts/adopt/ci.yml`, `template/scripts/forgejo-timeline.sh`, `project_forge` and `ci_workflow_dir` in `template/scripts/layout.sh`, `scripts/fetch.sh`, `scripts/adopt.sh`, `scripts/adopt-lib.sh`, `template/scripts/check-settings.sh`, `template/scripts/stacks/common.sh`).
- REQ-190: the label rule (`template/scripts/label-accepted.sh`, `scripts/adopt/settings-gate.yml`, `template/scripts/check-settings.sh`).
- Fixes: `extract_tree` (archive through a file, `scripts/scaffold-lib.sh`), grep from here-strings (SC2337).

Tests, guides, changelog and requirement files were read for consistency only. Web, authentication and session controls do not apply.

## Evidence

- Settings gate: `check-settings.sh` compares `workflow` and `delegate.*` as controlled keys, and the workflow files under both `.github/workflows/` and `.forgejo/workflows/`, so a pull request cannot move or add a Xaden workflow on either forge unnoticed (smoke test `REQ-186 a pull request that adds .forgejo/workflows/xaden.yml`).
- `label-accepted.sh` (REQ-190) still requires the label to be the latest label event and newer than the last push (head commit date or force push, any Forgejo push); unreadable input, no `jq`, a bad commit time or missing arguments print `false`. The ignored author and review arguments are never evaluated, so no input reaches `jq` beyond the timeline file, the label name (`--arg`) and the digits-only head time (`--argjson`).
- Forgejo timeline: `settings-gate.yml` sends the job token only to `GITHUB_SERVER_URL`, both in the `curl` calls and in the git `extraheader` (no longer hard-coded to github.com, REQ-187). It pages at most 100 times. On github.com it keeps using `gh`.
- `delegate.<kind>`: the kind must match `^[a-z][a-z0-9-]*$` and the value `^ci:[A-Za-z0-9_-]+$`, so the job id reaching `awk -v`, `gh` and `tea api` is plain text. The commit is `git rev-parse HEAD`. The API answers are only matched and classified, never executed; in CI the state is "runs in this CI".
- Runner label (REQ-187): `runner_label` accepts only `^[A-Za-z0-9._:-]+$` before it goes into a `sed` replacement, so `/`, `&` and newlines cannot reach it; anything else falls back to `ubuntu-latest`.
- `ci.yml` installs shellcheck and gitleaks into `$RUNNER_TEMP/bin` instead of `/usr/local/bin` with `sudo`; downloads and checksums are unchanged.
- `project_forge` only chooses between `github` and `forgejo` (another value stops the command); `remote_host` only feeds that choice. A wrong choice changes which folder adopt writes and whether `gh` or `tea` is called locally; it does not change what CI checks.
- `--only` (REQ-181) is validated with `^[a-z-]+(,[a-z-]+)*$` and against the preset's tool list.
- `--verify-report` reads the given file and `.git/xaden/last-check`; it writes nothing.
- `STRICT=1 scripts/check-scaffold.sh` on the release branch: the first run failed only on ShellCheck 0.12 SC2337 in the two git hooks (fixed in `8addf67`); the second run passed 15 of 15 checks with 1772 smoke assertions. `xaden/security-exceptions.md` does not exist, so there are no exceptions to expire.

## Limitations

A scoped code review is not proof of security. Not tested: the Forgejo path on a real instance (decision 0003 lists what the acceptance run must confirm), hostile Forgejo API answers beyond the shapes in the smoke fixtures, and remote URLs with control characters.

## Findings

No confirmed exploitable finding.

#### Accepted risk (REQ-190, by design)

The author of a pull request may add `xaden-settings-accepted` and so accept their own settings change, including a changed `check.*` command that then runs in CI. The gate is a deliberate pause with a record (the label event after the last push), not a second pair of eyes. This replaces the opt-in `settings-review = solo` of REQ-174 for every project; the guide "What Xaden checks" and the threat model say so. A team that wants a second person sets up required review on its forge.

#### Informational (REQ-183)

`.git/xaden/last-check` is a local file; anyone who can write the repository can write it, so `--verify-report` shows that a report matches the last recorded run, not that the run happened. It is documented as a consistency aid.

#### Informational (REQ-186)

`forge` is not a controlled key of the settings gate. It only steers local tooling and where adopt, create and pin write; CI reads both workflow folders either way, so changing it in a pull request does not weaken a check.

## Remediation summary

None required. Re-review when the Forgejo acceptance run shows behaviour that differs from decision 0003.
