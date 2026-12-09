---
id: REQ-189
type: quality
epic: release-and-docs
priority: should
status: in-progress
updated: 2026-12-09
paths: tests/forgejo/setup-acceptance-repo.sh, docs/guide/developer/add-xaden-to-a-repository.md, docs/guide/developer/what-xaden-checks.md, xaden/decisions/0003-forgejo-parity.md
---

# Setting up Xaden on Forgejo is documented and was run once

## Quality goal

A team on a self-hosted Forgejo can follow the guide to the same protection as on GitHub, and the guide says what was run on a real instance.

## Acceptance criteria

- Given "Add Xaden to a repository", then a section "On Forgejo" covers the `forge` key, the runner label in `runs-on`, enabling Actions and a runner, branch protection with the status checks `xaden` and `settings`, CODEOWNERS and `tea login`.
- Given a self-hosted instance, then the guide names what the runner needs from outside: the Xaden release, the shellcheck and gitleaks releases and the action mirror (data.forgejo.org or the instance's own `DEFAULT_ACTIONS_URL`).
- Given "What Xaden checks", then it no longer says that `xaden.yml` is not ported.
- Given decision 0003, then it records the findings behind REQ-186 to REQ-188 and the result of one run on a self-hosted Forgejo instance with its own runner: adopt, a pull request with both checks green, a changed setting red, and green again after the author adds the label (REQ-190).
- Given the test repository for that run, then `tests/forgejo/setup-acceptance-repo.sh` sets it up through the Forgejo API with `tea`: the repository (private by default) with a starter project, Actions on, protection of `main` with the status checks of both workflows, the label `xaden-settings-accepted`, and after adopt the runner label in both workflows. Each step keeps what already exists.
- Given that run has not happened, then REQ-186 to REQ-189 stay `status: in-progress`.
