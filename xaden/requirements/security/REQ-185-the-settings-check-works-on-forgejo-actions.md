---
id: REQ-185
type: quality
epic: security
priority: could
status: done
updated: 2026-12-09
paths: scripts/adopt/settings-gate.yml, template/scripts/forgejo-timeline.sh, template/scripts/label-accepted.sh
---

# The settings check works on Forgejo Actions

## Quality goal

The check of changed check settings (REQ-160) judges a pull request on Forgejo the way it does on GitHub: from the base side, without running anything of the pull request, and with the label rule (REQ-160, REQ-174) applied to Forgejo's own timeline. What cannot be determined still means "not accepted".

## Acceptance criteria

- Given the workflow `xaden-settings.yml` runs on Forgejo Actions (`GITHUB_SERVER_URL` is not `https://github.com`), then it reads the pull request's timeline from the Forgejo API with `curl` and the automatic token, page by page, instead of `gh`.
- Given a Forgejo timeline, then `forgejo-timeline.sh` turns it into the events `label-accepted.sh` reads: a `label` entry with body `1` becomes `labeled`, with an empty body `unlabeled`, its `user` becomes the actor, and every `pull_push` entry (forced or not) counts as a push, so a label counts only when it was added after the last push.
- Given a Forgejo timeline that cannot be read or converted, then the label does not count.
- Given GitHub, then nothing changes.
- Given a runner with jq 1.6 (Ubuntu 22.04 images), then the label rule works there too, and any jq error is printed as a `WARNING` in the job log while the label does not count (found in the acceptance run, decision 0003).
- Given the documentation, then it says that on Forgejo `pull_request_target` runs the workflow of the default branch, that the automatic token there has write permission (the workflow runs nothing of the pull request), that the job `settings` goes into the "Status check patterns" of the branch protection, and what one run on a self-hosted Forgejo instance confirmed (decision 0003).

Decision and sources: `xaden/decisions/0002-forgejo-settings-check.md`.

Refs: issue 145 (flo1o1/xaden-dev).
