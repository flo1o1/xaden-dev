# Security review 2026-12-10 — release 0.10.2

- Reviewer: AI assistant, at the user's request, before the tag.
- Version / commit: `git diff v0.10.1..origin/main` at the start of the release branch.
- Threat model: `xaden/threat-model.md`, ASVS L1.

## Scope

Shipped code changed only in `scripts/fetch.sh` and `scripts/get-xaden.sh` (REQ-191): the lookup of the newest release. Not
shipped: smoke tests, the requirement file and the changelog fragment, read for consistency only. Merged from `main` after
the review started (#182, REQ-189): guide text, decision 0003 and requirement status only, no code.

## Evidence

- The lookup sends a HEAD request to `https://github.com/flo1o1/xaden-dev/releases/latest`, follows the redirect and keeps only
  the final URL (`curl -fsLI -o /dev/null -w '%{url_effective}'`). Nothing else is sent, as before; the person still agrees first.
- Only the last path segment is used, and only when it matches `v?[0-9][0-9.]*` at the end of the URL. A redirect to another host
  or an unexpected path yields an empty version, which fails with a message. The value is then checked by `require_version`
  (`is_semver`) in `fetch.sh` and by the `[0-9]*.[0-9]*.[0-9]*` case in `get-xaden.sh` before any download.
- The version only selects which archive is fetched; the archive is still verified against the signed checksum before it is
  opened. A forged redirect can at most name another signed release, as a forged API answer could before.
- Errors: curl runs with `-f` without `-S`, so no raw curl output reaches the person; a failed lookup by hand prints the URL and
  the likely rate limit, the scheduled check stays silent (REQ-084).
- Smoke asserts: the update check reads the stubbed redirect; a failed lookup by hand exits non-zero with the readable message.
  Green in CI on both systems (PR 176).

## Limitations

A scoped code review is not proof of security. The installer path of `get-xaden.sh` has no smoke test for the lookup; it was
checked by hand against github.com.

## Findings

No confirmed exploitable finding.

## Remediation summary

None required.
