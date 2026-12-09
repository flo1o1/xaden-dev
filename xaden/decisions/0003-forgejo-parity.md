# 0003 A project on Forgejo gets what a project on GitHub gets

Date: 2026-12-07. Status: accepted. Requirements: REQ-186, REQ-187, REQ-188, REQ-189. Follows 0002.

## Context

Until now only `xaden-settings.yml` worked on Forgejo (0002). Adopt wrote every workflow to `.github/workflows/`, `xaden.yml`
installed its tools with `sudo`, and the local calls to the forge (CI status in `xaden check`, the pull request after adopt) used `gh`.
The target is a self-hosted Forgejo with its own runner.

## Findings (2026-12-07)

1. Workflows. Forgejo reads `.forgejo/workflows`, and `.github/workflows` only when that folder is missing (Forgejo Actions
   overview).
2. CODEOWNERS. Forgejo reads it from the root, `docs/` or `.forgejo/`; a rule is a Go regular expression, not a gitignore
   pattern (Forgejo user guide, "Review requests and code owners").
3. Actions. The pinned commits of `actions/checkout` v7.0.1, `actions/setup-python` v7.0.0 and `actions/setup-node` v7.1.0 are
   the same tags on data.forgejo.org, the default mirror of Forgejo runners (`git ls-remote`). The `uses:` lines stay.
4. Runners. A self-hosted runner has the labels its owner registers; Codeberg hosts Actions only in a limited way (Codeberg docs,
   ci/actions). `runs-on: ubuntu-latest` may match no runner.
5. CLI. `tea` creates a pull request (`tea pr create --base --head --title`) and makes authenticated API calls with
   placeholders (`tea api /repos/{owner}/{repo}/commits/<sha>/status`), which returns the combined status Forgejo Actions writes
   per job. `tea actions runs list` has no commit filter. `fj` (forgejo-cli) creates pull requests but cannot list runs per commit.
6. Token header. `settings-gate.yml` set the token header for `https://github.com/` only, so on a private Forgejo repository the
   fetch of `refs/pull/<n>/head` had no credentials.

## Decision

- One place decides the forge: `project_forge` in `template/scripts/layout.sh`. The key `forge` in `xaden.conf` wins; otherwise
  the host of `origin` (github.com is GitHub, any other host Forgejo, no remote or a local one GitHub). `ci_workflow_dir` puts the
  workflows where `xaden.yml` is already, otherwise where the forge reads them.
- One `xaden.yml` for both forges. The tools go to `$RUNNER_TEMP/bin` instead of `/usr/local/bin` with `sudo`. The token header
  goes to `$GITHUB_SERVER_URL`, which both forges set.
- The runner label lives in the workflow, not in `xaden.conf`: adopt writes the workflow before the project has a `xaden.conf`,
  and pin already reads the branch from the workflow. Pin carries the label into its candidates.
- `tea` for the local calls, chosen by the user over curl. The combined status is read without `jq`, which is not a prerequisite:
  `status` and `context` are paired by their order in each status object (marked `shortcut:` in `check.sh`).

## Consequences

- Not yet run on a Forgejo instance. Still to confirm there: `xaden.yml` on the runner image (no `sudo`, `install` present), the
  basic-auth header with the job token, the context names `<workflow> / <job> (<event>)` and the status check patterns in the
  guide, and `tea api` against the instance. Until that run is recorded here, REQ-186 to REQ-189 stay in-progress.
- The test repository for that run is set up with `tests/forgejo/setup-acceptance-repo.sh` (repository, Actions, protection
  of `main`, the settings label, then the runner label after adopt), so the run can be repeated on another instance.
- A project that keeps its own workflows under `.github/` on Forgejo must move them or Xaden's, because Forgejo ignores
  `.github/workflows` once `.forgejo/workflows` exists. The guide says so.
