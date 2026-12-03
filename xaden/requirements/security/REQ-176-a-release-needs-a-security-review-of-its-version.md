---
id: REQ-176
type: quality
epic: security
priority: must
status: approved
updated: 2026-12-03
---

# A release needs a security review of its version

## Quality goal

No version is tagged without a recorded security review. The release prompt asks for the review (step 5), but nothing stopped a release without it: 0.9.1 and 0.9.2 were tagged first and reviewed afterwards. The release scripts check it, so skipping it is not possible by forgetting.

## Acceptance criteria

- Given `xaden project release` (and the scaffold's `scripts/release-scaffold.sh`), when no file in the security reviews folder has the version about to be released as a whole word in its name (`2026-12-03-pre-release-0.9.3.md`, not `0.9.30`), then the release fails before anything changes and names the folder and the expected name.
- Given such a file, then the release goes on as before.
- Given a pre-release (`0.10.0-alpha`), then a report naming that version is required, like for any release.
- The check is not switchable by a setting: an owner who reviews a release writes one file; the report may be short.
