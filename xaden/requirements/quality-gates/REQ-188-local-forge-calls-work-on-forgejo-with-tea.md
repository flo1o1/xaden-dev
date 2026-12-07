---
id: REQ-188
type: job
epic: quality-gates
priority: should
status: in-progress
updated: 2026-12-07
paths: template/scripts/check.sh, scripts/adopt.sh, template/AGENTS.md
---

# Local forge calls work on Forgejo with tea

## Job

When my project is on Forgejo, I want to see the result of a delegated CI job in `xaden check` and let adopt open the pull request, so I can work as with `gh` on GitHub.

## Acceptance criteria

- Given forgejo and `tea` with a login for the host, then a delegated job (REQ-184) shows passed, failed, pending or not run, read from the commit statuses of HEAD.
- Given forgejo without `tea`, or `tea` that cannot read the statuses, then it shows `not verified (tea not available)` or `not verified (tea could not read the statuses)`, never passed.
- Given forgejo, `tea` and a yes to the question, then adopt pushes and creates the pull request with `tea`; without `tea` it only prints the push command, as without `gh` on GitHub.
- Given github, then `gh` is used as before.
- Given the template guidance, then it names no single tool for merging ("never merges, by any route").

`tea pr create --base` creates a pull request and `tea api` makes an authenticated call, so `tea api repos/{owner}/{repo}/commits/{sha}/statuses` reads the statuses Forgejo Actions writes per job; `tea actions runs list` has no commit filter, and `fj` (forgejo-cli) cannot list runs per commit (tea CLI reference and forgejo-cli source, read 2026-12-07).
