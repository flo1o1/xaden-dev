---
id: REQ-190
type: quality
epic: security
priority: must
status: approved
updated: 2026-12-08
---

# The author accepts their own settings changes

## Quality goal

Xaden never requires a second person. The label `xaden-settings-accepted` accepts a change of the check settings no matter who adds it, the pull request's author included. What stays: the pause (no mapped command runs before the label), the label counts only after the last push, and the label is the record. Supersedes REQ-174 and REQ-178.

## Acceptance criteria

- Given a pull request that changes check settings, when anyone with write access, its author included, adds `xaden-settings-accepted` after the last push, then `xaden.yml` and `xaden-settings.yml` pass.
- Given a label added before the last push, or removed again, then it does not count (unchanged).
- Given `settings-review` in `xaden/xaden.conf` (any value), then it is ignored and no longer a checked setting; `xaden project pin` and `xaden check` print a one-line note that the line can be deleted.
- Given `xaden project adopt`, then it neither asks about nor writes `settings-review`; the option `--settings-review` is removed, and any use stops adopt with an error that names the removal.
- Given the guides, the reference and the threat model, then they name no second reviewer, second account or "someone other than the author"; the threat model says the gate is a pause with a record, not a second pair of eyes.

## Not in scope

- Branch protection or CODEOWNERS rules a team sets up on its own forge.
