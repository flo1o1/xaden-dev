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

## Acceptance run 2026-12-09

Instance: Forgejo 17.0.2 (self-hosted), Forgejo Runner 13.2.2 with Docker-in-Docker, job image
`ghcr.io/catthehacker/ubuntu:act-22.04` (jq 1.6, no `gh`), label `xaden-ubuntu`, Xaden 0.10.0, repository set up with
`tests/forgejo/setup-acceptance-repo.sh`.

Confirmed:

- `xaden.yml` installs and runs without `sudo`; the pin and the signature step work (`require-signature = true`).
- Check names: `xaden / xaden (pull_request)`, `xaden / xaden (push)`, `xaden-settings / settings (pull_request_target)`;
  the patterns `xaden / xaden (*)` and `xaden-settings / settings (*)` match them.
- The job token fetches `refs/pull/N/head` of a private repository and reads the timeline API (HTTP 200).
- `concurrency` cancels the older run of a pull request.
- A pull request without findings is green; a lint error makes `xaden` red; a changed `mode` makes both red with
  `check settings changed` and runs no mapped command.

Found and fixed:

- `label-accepted.sh` used the jq variable `$label`, a keyword in jq 1.6, and hid jq's error: the label never counted.
- actionlint rejects custom runner labels without `.github/actionlint.yaml`.
- The branch protection must come after the adopt pull request; before, the settings check cannot report.
- Creating a repository through the API needs the token scope `user: Read and write`.
- tea 0.16 recognises a missing repository only by git's English message (`LC_ALL=C`).
- Forgejo warns that `permissions:` is not supported and runs the job anyway.

Run to the end with Xaden 0.10.1 (2026-12-10):

- `xaden project pin 0.10.1` kept `runs-on: xaden-ubuntu` in both workflows and wrote no `-dist` file.
- After the pin pull request, the label counts on jq 1.6: `accepted by the label xaden-settings-accepted` in the
  `settings` job, and the changed `mode` runs as changed.
- A push after the label makes `settings` red again (`a label added earlier does not count`). The `xaden` job still
  counts the label by presence, as designed (quick result only); the required `settings` check blocks the merge.
- `delegate.e2e = ci:xaden` with `e2e` in `expect`: `xaden check` reports `DELEGATED: e2e (CI job xaden: passed)`,
  read with `tea` from the commit statuses.

Found: a repository pinned to 0.10.0 on a runner with jq 1.6 cannot accept the upgrade pull request to 0.10.1 through
the label, because `settings` runs the Xaden of the base branch, which still has the jq error. A repository admin merges
that one pull request with the override of the branch protection; from 0.10.1 on the label works.
