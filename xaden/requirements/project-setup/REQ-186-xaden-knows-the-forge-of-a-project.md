---
id: REQ-186
type: job
epic: project-setup
priority: should
status: in-progress
updated: 2026-12-07
paths: scripts/adopt-lib.sh, scripts/adopt-scan.sh, scripts/fetch.sh, scripts/create.sh, template/scripts/lib.sh, template/scripts/check-settings.sh, template/scripts/stacks/common.sh
---

# Xaden knows the forge of a project

## Job

When I adopt or create a project hosted on a Forgejo instance, I want to get Xaden's workflows and files where Forgejo reads them, so I can run the checks without moving files.

## Acceptance criteria

- Given `forge = forgejo` or `forge = github` in `xaden/xaden.conf`, then Xaden uses that forge.
- Given no `forge` key, then Xaden takes the host of `origin`: `github.com` means github, any other host forgejo; no `origin` means github (the behaviour before this requirement).
- Given forgejo, then adopt, `xaden project pin` (with its `-dist` candidates) and `xaden new` write the workflows to `.forgejo/workflows/`, and the CODEOWNERS candidate to `.forgejo/CODEOWNERS-dist` with Go regular expressions.
- Given a repository with only `.forgejo/workflows/`, then the scan reports `forgejo-actions` as its CI.
- Given a changed `.forgejo/workflows/xaden.yml` or `xaden-settings.yml`, then the settings check catches it as it does under `.github/`; actionlint and zizmor lint both folders.
- Given github, then nothing changes.

Forgejo reads `.forgejo/workflows` and only without that folder `.github/workflows` (Forgejo Actions overview, read 2026-12-07). It reads CODEOWNERS from the root, `docs/` or `.forgejo/`, and each rule is a Go regular expression, not a gitignore pattern (Forgejo user guide, "Review requests and code owners", read 2026-12-07).
