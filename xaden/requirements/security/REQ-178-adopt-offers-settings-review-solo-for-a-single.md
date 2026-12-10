---
id: REQ-178
type: job
epic: security
priority: should
status: dropped
updated: 2026-12-08
paths: scripts/adopt.sh, scripts/adopt-lib.sh
---

# Adopt offers settings-review solo for a single-author history

## Job

When I adopt Xaden in a repository that only I have committed to, I want `xaden project adopt` to offer `settings-review = solo`, so I can accept my own check-settings changes (REQ-174) without having to find the setting myself.

## Acceptance criteria

- Given a history with at most one commit author (none in a new repository) and a terminal, when `xaden project adopt` runs, then it asks whether to set `settings-review = solo` and says that this is a self-review that keeps the pause and the record, not a second pair of eyes.
- Given the answer yes, then `xaden/xaden.conf` holds `settings-review = solo`, and `xaden project adopt --plan` shows that line.
- Given the answer no, or a history with two or more authors, then no `settings-review` line is written; with two or more authors nothing is asked.
- Given `--yes` or no terminal, then nothing is set without being asked: adopt names `--settings-review solo` instead.
- Given `--settings-review solo`, then the line is written without the question; `--settings-review team` writes nothing and asks nothing; any other value stops adopt with an error.

Refs: issue 154 (flo1o1/xaden-dev), follow-up of REQ-174.

Dropped by REQ-190: the label counts from the author in every project, so there is no `settings-review` setting.
