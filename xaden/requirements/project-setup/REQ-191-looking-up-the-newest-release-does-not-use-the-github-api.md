---
id: REQ-191
type: job
epic: project-setup
priority: must
status: approved
updated: 2026-12-08
---

# Looking up the newest release does not use the GitHub API

## Job

When I run `xaden core upgrade`, `xaden project pin --check` or the installer, I want the lookup of the newest Xaden release to work even after many lookups from my network, so I can upgrade even when the GitHub API quota of my network is used up.

## Acceptance criteria

- Given the default lookup URL, then Xaden reads the newest version from the redirect of `https://github.com/flo1o1/xaden-dev/releases/latest` to `.../releases/tag/v<version>`, not from `api.github.com`, whose unauthenticated limit is 60 calls per hour per IP address.
- Given `XADEN_LATEST_URL`, then the version is read from the last path segment of the URL the lookup ends at (`.../tag/v1.2.3` or `.../tag/1.2.3`).
- Given a lookup that fails (no network, HTTP error such as 403 or 429), when the person asked for it by hand, then Xaden prints one readable message naming the URL and that GitHub may limit lookups, not a bare curl error, and exits non-zero.
- Given the scheduled update check (REQ-084), then a failed lookup stays silent and keeps the old cache.
- Given `scripts/get-xaden.sh`, then it uses the same lookup and the same message.

Refs: REQ-084.
