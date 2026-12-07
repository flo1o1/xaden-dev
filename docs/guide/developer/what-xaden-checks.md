# What Xaden checks

Read this before you trust a green result: which checks ran, which did not, and what you can change.

A project keeps your own tests and linters: Xaden runs only the commands you map with `check.<kind>` in `xaden/xaden.conf`,
plus Xaden's own checks.

## The checks

| Check | Adopted project | If the tool is missing | Network | Pre-commit hook |
|-------|-----------------|------------------------|---------|-----------------|
| Requirements format, traceability, documentation structure | yes (no guides to check) | no tool | no | yes, except expired security exceptions |
| `gitleaks` secret scan | yes | skipped; fails with `--strict` and in CI | no | yes |
| `semgrep` with local rules | yes, rules from the pinned Xaden | skipped; fails with `--strict` and in CI | no | yes |
| `shellcheck` on shell files | yes, under the mode and baseline | skipped; fails with `--strict` and in CI | no | yes |
| `actionlint` on workflows | yes, optional, under the mode and baseline | not run | no | yes |
| `zizmor` on workflows | yes, optional, under the mode and baseline | not run | no | yes |
| `jscpd` duplication | only with `.jscpd.json` | skipped | no | no |
| `ruff` (Python lint and format) | only what `check.lint` maps | fails | no | yes |
| `mypy` (Python types) | only what `check.typecheck` maps | fails | no | no |
| `pytest` (Python tests) | only what `check.test` maps | fails | no | no |
| `npm run` (Node lint, typecheck, test) | only what the same three keys map | fails | no | lint only |
| `bandit` (Python security) | **unless mapped**: `check.security` | skipped; fails with `--strict` and in CI | no | no |
| `pip-audit` (Python dependencies) | **unless mapped**: `check.audit` | skipped; fails with `--strict` and in CI | yes | no |
| `npm audit` (Node dependencies) | **unless mapped**: `check.audit` | skipped; fails with `--strict` and in CI | yes | no |

The local semgrep rules are one file per language in the pinned Xaden's `.semgrep/` folder (REQ-144): `rules.yml` for Python and JavaScript/TypeScript, `go.yml` for Go, and so on. A file in a language without such a file gets no SAST finding, so a green run says nothing about it.

A skipped check makes the run INCOMPLETE, never a success. The three audit rows are check kinds of an adopted project like `test` and
`lint`: `check.audit` (every stack) and `check.security` (Bandit, Python only). `xaden project adopt` finds an existing command (a Makefile
target `audit` or `security`, an npm script `audit`); `xaden project add-preset python` maps `pip-audit` and `bandit -q -r . -x ./.venv,./node_modules,./tests`,
`xaden project add-preset node` maps `npm audit --audit-level=high`. The audits never run in the pre-commit hook (they need the network and are slow); the
generated CI workflow installs the pinned tools before `xaden check --strict`. An audit finding names no file, so it cannot be baselined: it
fails in `changed-files` and `strict` and warns in `advisory`.

## What an adopted project is told

A new adoption expects the audits: `expect` names `audit` (and `security` for Python), so an unmapped one is a gap until you map it. An
adoption from before keeps its `expect` line; `xaden core upgrade` and `xaden project pin` never add to it, so no run turns red by an update. Its full run
prints a `NOT COVERED:` line for each check Xaden knows for your stack and nothing
maps, and names the key that would map it:

```
NOT COVERED: pip-audit; a project made by xaden project create runs it. Map it with check.audit in xaden/xaden.conf (see "What Xaden checks")
```

The line only informs. When `expect` in `xaden/xaden.conf` names the kind (`expect = test,lint,audit`), a missing mapping is a gap
instead: a warning in `advisory` and `changed-files`, a failure in `strict`.

A project made by `xaden project create` never prints this line for what its stacks run.

## The completion report comes from the run

An assistant ends each task with a completion report (checks run, checks skipped, unresolved findings, acceptance evidence). The first two
come from the tool, not from the assistant's wording (REQ-183): `xaden check --report` runs the full check and then prints the block from
its results, one line per check with its state (passed, failed, warned, skipped), up to five quoted lines of each failing check and the
reason of each skipped one. The assistant pastes it and fills in the findings and the evidence.

Every full run keeps its results in `xaden/last-check` inside the repository's git directory, so nothing lands in the working tree and each
worktree has its own. `xaden check --verify-report <file>` runs nothing and fails when the pasted block differs from that run (a check
reported as passed that failed or never ran, a skipped check reported as run, a check left out) or when the run is older than the current
commit or working tree. A stop hook of your assistant can run it.

## A check that runs only in CI

Some checks cannot run on the host: the dependencies live in a container image, or the tests need hardware. Instead of leaving a gap or
mapping a command that works on one machine only, delegate the check to a job of your own CI (REQ-184):

```
delegate.e2e = ci:integration
```

`xaden check` then reports `DELEGATED: e2e (CI job integration: <state>)` and never counts it as passed. The job id must be a job in a
workflow under `.github/workflows/` or `.forgejo/workflows/`; a missing one fails the check in `strict` mode, with `--strict` and in CI,
and warns otherwise. The state is what this machine can tell for the current commit: with `gh` it is the job's result (`passed`,
`failed`, `pending`, `not run for this commit`), without `gh` it is `not verified`, and in CI it is `runs in this CI`, because the job
runs alongside. `xaden check --report` lists delegated checks in their own section. A delegated kind closes the gap of `expect`.

Only a required status check guards the merge: add the job to the branch protection (or the ruleset). A private GitHub repository on
the free plan has no branch protection; there the state in the report is the only evidence. Changing a `delegate.*` line is reviewed
like any other check setting.

## Make the gates blocking

Four settings turn the checks from advice into a gate:

```
mode = strict
expect = test,lint,typecheck
missing-tools = fail
require-signature = true
```

- `mode = strict`: any new finding fails, in any file ([Check modes and baselines](check-modes-and-baselines.md)).
- `expect` naming every kind of check your stack should have: a kind without a command fails instead of passing unnoticed.
- `missing-tools = fail`: a check whose tool is missing fails the run, locally and in the pre-commit, instead of ending INCOMPLETE (CI and releases already fail on a missing tool, REQ-154).
- `require-signature = true`: every Xaden your project runs came from a signed release ([Verify releases](../admin/verify-releases.md)).

Loosening any of the four is an approval point.

## A change to the checks is reviewed as code

The settings that decide how a project is checked live in the repository, so a pull request could loosen them and pass by its own rules.
In a pull request run, CI compares `mode`, `missing-tools`, `hook-checks`, `expect`, `check.*`, `findings-status.*`, `require-signature`, `settings-review`, `version`, `checksum`, the AIDD pin (`aidd-cli`, `aidd-release`, `aidd-integrity`, `aidd-commit`), the
baselines and the Xaden workflows (`xaden.yml`, `xaden-settings.yml`, under `.github/workflows/` or `.forgejo/workflows/`) with the merge base. A difference fails the run with `check settings changed` and the changed lines,
and no mapped command runs: a `check.lint = ...` line from a pull request never executes before someone read it. A baseline that grew counts as a change. A key with leading whitespace counts too, because the settings reader ignores the whitespace.

A person other than the pull request's author reads the lines and adds the label `xaden-settings-accepted` after the last push; the run then continues with the changed settings. A label from the author, added before the last push (or before a force push), or removed again does not count, and a label the workflow cannot evaluate does not count either.
A project with one maintainer sets `settings-review = solo` in `xaden/xaden.conf`; then the label counts from the author as well, still only after the last push and only while it is on the pull request (REQ-174). That is a self-review: it keeps the pause and the record, not a second pair of eyes. The workflow reads the value from the base branch, so a pull request cannot switch it on for itself; any other value, or none, means a person other than the author.
The workflow `xaden project adopt` writes passes the label as `SETTINGS_ACCEPTED`; an older workflow needs the new one (`xaden project pin` writes it beside yours as `xaden.yml-dist`).

The workflow `xaden-settings.yml` (REQ-160) makes this judgment independent of the pull request. It runs on `pull_request_target`, so GitHub reads it from the base branch and a pull request can neither edit nor delete it. It installs the Xaden version pinned on the base branch, verifies its checksum, fetches the pull request as git objects and compares both sides with `git show`: nothing of the pull request is checked out or run. An unknown scope (no merge base, a ref that is missing) fails the run. Make the job `settings` a required status check of the default branch, next to `xaden`. A project adopted before this workflow existed gets it from `xaden project pin` as `.github/workflows/xaden-settings.yml-dist`; rename it, merge it, and add the required check.

On Forgejo Actions (REQ-185) the same `xaden-settings.yml` works: Forgejo also runs `pull_request_target` from the default branch, so a
pull request cannot change its checker, and the workflow reads the timeline from the Forgejo API with `curl` instead of `gh`
(`template/scripts/forgejo-timeline.sh` turns Forgejo's label and push entries into the events of the label rule; every push, forced or
not, counts as a push). Add `settings` to the "Status check patterns" of the branch protection. One difference: the automatic token
has write permission there (the workflow runs nothing of the pull request, so no code of the pull request gets it). The main workflow
`xaden.yml` runs on Forgejo as well (REQ-187); the setup is in [Add Xaden to a repository](add-xaden-to-a-repository.md#on-forgejo).
The Forgejo path is tested against the API's format and with stand-ins for `tea`, not yet on a Forgejo instance; the reasons are in
`xaden/decisions/0002-forgejo-settings-check.md` and `xaden/decisions/0003-forgejo-parity.md`.

Limits: the label `xaden-settings-accepted` is as strong as the right to label (it counts only from a person other than the author, after the last push), and the settings check of `xaden.yml` is still there for a quick local result but is not what the ruleset trusts. Protect `xaden/xaden.conf`, `xaden/baselines/` and the workflow folder with required review as well (CODEOWNERS and branch protection).
A repository that was not adopted at the merge base, and every run outside a pull request, compares nothing.

In pre-commit, a `check.*` line that differs from the last commit is shown and runs only after a yes; without a terminal it is skipped, and `xaden check` runs it later.
