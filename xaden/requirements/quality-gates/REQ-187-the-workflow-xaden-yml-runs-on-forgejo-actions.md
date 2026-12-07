---
id: REQ-187
type: quality
epic: quality-gates
priority: should
status: in-progress
updated: 2026-12-07
paths: scripts/adopt/ci.yml, scripts/adopt/settings-gate.yml, scripts/adopt-lib.sh, scripts/fetch.sh
---

# The workflow xaden.yml runs on Forgejo Actions

## Quality goal

One `xaden.yml` serves both forges: on a Forgejo runner it installs its tools and judges a pull request as it does on GitHub.

## Acceptance criteria

- Given the workflow, then it installs its tools without `sudo` (into `$RUNNER_TEMP/bin`, added to `$GITHUB_PATH`).
- Given adopt, then both workflows run on `ubuntu-latest`. Given a team changed `runs-on` of `xaden.yml` to the label of its own runner, then the candidates of `xaden project pin` (`xaden.yml-dist`, `xaden-settings.yml-dist`) carry that label, so the label alone never makes a candidate; a label that is not a plain name becomes `ubuntu-latest`.
- Given `xaden-settings.yml` on Forgejo, then the token header for fetching the pull request is set for `$GITHUB_SERVER_URL`, not for github.com, so a private repository works; `jq` is checked before use.
- Given GitHub, then the jobs, their names and their results are unchanged.

The pinned commits of `actions/checkout`, `actions/setup-python` and `actions/setup-node` are the same tags on data.forgejo.org, the default action mirror of Forgejo runners (`git ls-remote`, 2026-12-07), so the `uses:` lines stay. A self-hosted runner chooses its own labels, which is why pin keeps the label in place. A key in `xaden.conf` was considered and left out: adopt writes the workflow before the project has a `xaden.conf`, so the key could not be set in time, and pin already reads the branch from the workflow the same way.
