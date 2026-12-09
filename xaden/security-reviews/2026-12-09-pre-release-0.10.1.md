# Security review 2026-12-09 — release 0.10.1

- Reviewer: AI assistant, at the user's request, before the tag (release run unattended by the user's instruction).
- Version / commit: `git diff v0.10.0..origin/main` at the start of the release branch.
- Threat model: `xaden/threat-model.md`, ASVS L1.

## Scope

Shipped code changed only in `template/scripts/label-accepted.sh` (REQ-185). Not shipped: `tests/forgejo/setup-acceptance-repo.sh`
(maintainer tool under `tests/`, `export-ignore`), smoke tests, `.github/workflows/scaffold-ci.yml` (the scaffold's own CI,
REQ-192). Guides, changelog and decision 0003 were read for consistency only.

## Evidence

- The jq variable is renamed from `$label` to `$wanted`; the program is otherwise unchanged. Inputs stay as before: the label name
  through `--arg`, the head time through `--argjson` after a digits-only check, the timeline as a file. No input is evaluated
  as code.
- jq's stderr now goes to a temporary file from `mktemp` and is printed with the prefix `WARNING: label rule:`; the file is
  removed afterwards. The printed text is jq's own message about the timeline JSON; the timeline comes from the forge API of the
  same repository and holds no secret. The token is never passed to jq.
- Fail closed is unchanged: any jq error, a missing jq or a bad argument still prints `false`, so the label does not count.
- Smoke asserts: a jq error prints the warning; no jq program in `template/scripts` or `scripts` uses a jq keyword as a variable
  name. The acceptance run on Forgejo 17.0.2 with jq 1.6 showed the old failure in the job log (decision 0003).

- `STRICT=1 scripts/check-scaffold.sh` on the release branch: 15 of 15 checks, 1793 smoke assertions.

## Limitations

A scoped code review is not proof of security. jq 1.6 was not run locally; the fix is confirmed on the runner after the release
(acceptance scenario d).

## Findings

No confirmed exploitable finding.

## Remediation summary

None required.
