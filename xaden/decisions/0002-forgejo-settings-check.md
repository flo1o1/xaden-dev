# 0002 The settings check on Forgejo Actions

Date: 2026-12-03. Status: accepted. Requirement: REQ-185 (issue 145).

## Context

`xaden-settings.yml` (REQ-160) judges changed check settings from the base branch, so a pull request cannot change the
check that judges it. It relies on four GitHub properties. Before porting it, each was checked against Forgejo.

## Findings

1. Trigger. Forgejo Actions has `on.pull_request_target`. It runs "in the context of the default branch of the base
   repository": changes to the workflow in the pull request are ignored, and `actions/checkout` checks out the default
   branch (Forgejo Actions reference, `on.pull_request_target`, read 2026-12-03). A pull request therefore cannot change its
   checker, as on GitHub. Difference: the automatic token has write permission to the repository there (read only for a pull
   request from a fork). The workflow runs nothing of the pull request, so the token reaches no code the pull request controls.
2. Label events. `labeled` and `unlabeled` are event types of `on.pull_request` and `on.pull_request_target`. The timeline
   (`GET /api/v1/repos/{owner}/{repo}/issues/{index}/timeline`) lists a label change as `type: "label"` with `body: "1"`
   when it was added and `body: ""` when it was removed, `user.login` as the actor and `created_at`; a push is
   `type: "pull_push"` with `is_force_push` in its body (checked on codeberg.org, forgejo/forgejo issues 10000 and 10200).
3. The pull request as data. `refs/pull/<index>/head` exists (`git ls-remote` on codeberg.org).
4. Tooling. A Forgejo runner has no `gh`; `curl` and `jq` are enough for the API.

## Decision

One workflow for both platforms. On Forgejo (`GITHUB_SERVER_URL` other than `https://github.com`) the timeline comes from
the Forgejo API with `curl`, and `template/scripts/forgejo-timeline.sh` converts it into the events `label-accepted.sh`
already reads, so the label rule stays in one place. Every `pull_push` counts as a push, forced or not: Forgejo records each
push, which is a firmer "after the last push" than a commit date.

## Consequences

- Not yet run on a Forgejo instance: the conversion is tested against the documented and observed format, the workflow
  is not. The guide says so.
- The main workflow `xaden.yml` is not ported here; it uses GitHub actions by commit hash. That is a separate change, decided in
  0003 (REQ-187).
