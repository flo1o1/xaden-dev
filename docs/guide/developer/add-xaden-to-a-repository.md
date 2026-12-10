# Add Xaden to a repository

Put Xaden beneath a repository you already have, without changing its build, its tests, its documentation or its CI.
The result is one pull request that your team reviews.

## Before you start

- Xaden is installed ([Install Xaden](../admin/install-xaden.md)).
- You work in a clone of the repository, and it has at least one commit or is empty. A folder that is no Git repository yet is fine too (see below).

## Adopt the repository

```bash
cd ~/code/shop
xaden project adopt
```

- `xaden project adopt`: reads the repository and reports its stack, test runner, linters, CI system and git hooks. Then it prints exactly which files it would create or touch and asks once.

On a yes it works on a new branch, `chore/adopt-xaden`, in its own folder next to the repository (`shop-adopt-xaden`), so nothing
lands on your default branch. When it is done, push the branch and open the pull request. If `gh` is installed, Xaden offers to do
both.

Check that it worked: in the new folder, `xaden check` ends with `OK: all checks passed`, or with a warning that names every skipped
check.

## A folder without a Git repository

In a folder that is no repository, `xaden project adopt` asks `Set up a Git repository in <folder> now?`. A yes runs `git init -b main` in the folder you are in and goes on as in an empty repository: the files that are there stay untracked, and the adoption lands on `chore/adopt-xaden`. `xaden project adopt --init` does the same without the question, also in a script. Xaden runs `git init` only: no commit, no remote. The closing hint names `git remote add origin <url>`. Xaden never sets up a repository in your home folder or in `/`, and `--scan` and `--plan` stay previews: they ask nothing and set up nothing.

## Look first, change nothing

```bash
xaden project adopt --scan
xaden project adopt --plan
```

- `xaden project adopt --scan`: reports what the repository has and changes no file. It also lists rules in an existing `AGENTS.md` or `CLAUDE.md` that contradict `xaden/RULES.md`, with file and line. You decide what to do about them.
- `xaden project adopt --plan`: prints the exact diff and the list of files that would be created or changed, and writes nothing.

What Xaden cannot recognise it says so, and it never guesses a command. Name one yourself with `--check test="make verify"`.
Without a terminal (a script, a CI job) `xaden project adopt` stops after the plan and prints the command that applies it: `xaden project adopt --yes`.

## What it adds, and nothing else

- A visible folder `xaden/` with `xaden.conf` (the pinned Xaden version and checksum, the mode of the checks and the commands Xaden runs), `RULES.md` (the rules for assistants, generated from the pinned version: do not edit), `requirements/`, `personas/`, `security-reviews/`, `baselines/`, an optional `prompts/` and `footprint.txt`. It is plain Markdown plus one settings file.
- A short marked block in `AGENTS.md`. Text you wrote there stays untouched.
- Slash commands for the assistants your team uses, one file for each prompt and nothing else: Claude Code `.claude/commands/<name>.md`, GitHub Copilot `.github/prompts/<name>.prompt.md`, Mistral Vibe and Codex CLI `.agents/skills/<name>/SKILL.md` (one skill that both read). Xaden offers an assistant when it finds a file or folder of its own (`.claude/`, `.github/copilot-instructions.md` or `.github/prompts/`, `.vibe/`, `.codex/`); `--assistants claude,copilot,vibe,codex` answers in advance. A file of the same name that exists already stays as it is.
- No `CLAUDE.md`. Claude Code 2.1.277 and later reads `AGENTS.md` itself, but only in a folder you trust and only while no `CLAUDE.md` exists in the project or a folder above it (REQ-193). So when your repository has a `CLAUDE.md` at its root, Xaden moves its text, without `@AGENTS.md` lines, to the end of `AGENTS.md` under `## Moved from CLAUDE.md`, outside the markers, and deletes `CLAUDE.md`; `--plan` shows it. A `CLAUDE.md` that is a link to `AGENTS.md` is deleted; any other link stays, with a warning. Xaden pre-selects Claude when it finds `CLAUDE.md` or `.claude/` and asks you to confirm; `--assistants claude` answers in advance. `xaden project pin` does the same for a project an older Xaden adopted.
- A separate workflow, `.github/workflows/xaden.yml` (`.forgejo/workflows/xaden.yml` on Forgejo, see [On Forgejo](#on-forgejo)), in its own commit. It installs the pinned Xaden version, verifies its checksum, runs `xaden check --strict` and checks the messages of the commits the push or pull request brings (`xaden verify-commits --ci`). Your existing workflows are not edited. `--skip-ci` leaves it out.
- The way changes are worked on, `workflow` in `xaden/xaden.conf` (REQ-182). `worktrees` (the default): one worktree per change, and a `worktrees/` folder in its own commit where they live; a single `worktrees/.gitignore` makes git ignore everything in it. `branches`: one branch at a time in the main checkout, for a project whose running system sees only that folder (a container with a bind mount, fixed ports, a local database, a device); the generated rules then never ask for a worktree, and a second change waits until the first is pushed. `--workflow worktrees` or `--workflow branches` answers in advance; `--yes` and no terminal keep `worktrees` without the folder. Changing `workflow` later is reviewed like `mode`: run `xaden project rules` after it.
- On request, a candidate `.github/CODEOWNERS-dist` (`.forgejo/CODEOWNERS-dist` on Forgejo) in its own commit (REQ-141): `xaden/xaden.conf`, `xaden/baselines/`, `AGENTS.md` and `.github/workflows/` assigned to the owner you name with `--codeowner @user` (or `@org/team`), or type at the question. Xaden never guesses the owner and never writes `CODEOWNERS` itself; merge the lines into yours. It bites only with the branch settings in [Make the owners bite](#make-the-owners-bite).
- Xaden's checks in your git hooks, chained into the hook manager you have (see [Hooks and CI that do not fit](#hooks-and-ci-that-do-not-fit)).

Your `README.md`, `docs/`, `scripts/`, `CHANGELOG.md` and build files are never changed.

## Keep project rules in AGENTS.md

Put shared project rules in `AGENTS.md`, outside the `<!-- xaden:begin -->` and `<!-- xaden:end -->`
markers (REQ-173). All assistants can read that file. Link longer project-owned documents from there,
for example your architecture or contribution guide, rather than duplicating their content.
Do not add a `CLAUDE.md`: while one exists, Claude Code skips every `AGENTS.md`. Put Claude-specific
notes in `AGENTS.md` too; `@file` imports work there.

Xaden owns only the marked block in `AGENTS.md`. `xaden/RULES.md` is generated from the pinned Xaden
version: do not edit it. `xaden project pin` regenerates `xaden/RULES.md` and leaves your project's
`AGENTS.md` unchanged. Running adoption again in an already adopted repository is refused without
rewriting your rules.

On removal, only the managed block is removed from `AGENTS.md`; project rules outside it remain.
A `created-block AGENTS.md` entry in `xaden/footprint.txt` records that Xaden first created the file,
not ownership of the whole file forever. If the team added text outside the block, the file stays.

## The commit convention decides how hard the `Refs:` rule is

`xaden/xaden.conf` holds `commit-convention`, `conventional` or `other`. With `conventional`, the commit hook and CI reject a `feat` commit without `Refs: REQ-nnn`, a `fix` without a requirement ID or `none`, and any unknown ID. With `other` they only warn, so a team with its own commit format (a ticket number in the subject, for example) can adopt without a fight.

The scan chooses from your history and shows its evidence, for example `conventional (3 of 3 subjects)`:

- no history at all: `conventional`;
- 5 or more commits: `conventional` when at least 60 percent of the last 30 subjects follow Conventional Commits;
- fewer than 5 commits: `conventional` only when every subject follows them, because a few commits say too little about a share.

When the answer is `other`, the scan says so and names the setting. To enforce the rule, set `commit-convention = conventional` in `xaden/xaden.conf` (a change that tightens a gate, so your team reviews it), or adopt with `xaden project adopt --commit-convention conventional`. `xaden project adopt --commit-convention other` does the opposite. A full `xaden check` in a project with `other` prints one `TIP:` line about it.

## CI is the gate, the hooks are a convenience

`git commit --no-verify`, a clone that never ran `xaden project setup` and an unattended assistant all skip the local hooks. The workflow
`xaden.yml` therefore checks every commit a push or pull request brings, with the same rules as the commit hook (see the commit
convention above): a wrong format, a `feat` without `Refs: REQ-nnn`, or an unknown ID fails the job and the log names the commit.
With `commit-convention = other` the same findings are warnings. Commits from before the adoption are never checked, not even on the first push of the default branch: the check starts after the commit that added `xaden/xaden.conf`.

The check needs the full history. In a shallow checkout (the default depth of `actions/checkout` is 1) it fails with exit status 2 and names `fetch-depth: 0`, whatever the convention, because a range it cannot read is not a range with nothing wrong in it. The workflow Xaden writes already sets `fetch-depth: 0`; a workflow you edited or another CI system must do the same.

A failing job only stops a merge when the repository requires it. In GitHub, add a branch ruleset (or branch protection) for your default
branch with "Require status checks to pass" and select the `xaden` job. Xaden changes no repository setting. A project adopted before this
check existed gets the step through `xaden project pin`, on the branch it prepares for the upgrade pull request.

`xaden project pin` also never rewrites a workflow you may have edited beyond that step. When yours differs from the one the new version
generates (for example it lacks the step that records the pinned checksum, which a project with `require-signature = true` needs on a
fresh runner, or the Python audit tools), the new workflow comes as `.github/workflows/xaden.yml-dist` on the same branch, and `pin`
prints the `diff` command. Merge what you need in the pull request and delete the `-dist` file.

## Your own tools keep running

The scan maps the commands it finds (`npm test`, `make lint`, `pytest`, `ruff check .` and similar) to `check.test`, `check.lint` and
`check.typecheck` in `xaden/xaden.conf`, and `xaden check` runs them. A Makefile target or npm script named `audit` (and a Makefile
target `security`) maps to `check.audit` and `check.security` the same way; without one, the new adoption expects both and reports a gap until you
map them ([What Xaden checks](what-xaden-checks.md)). Xaden's own language presets stay unused.

Existing findings never block your team. When the plan is applied, Xaden runs your check commands once and records what they
report. How strict the checks are from then on is explained in [Check modes and baselines](check-modes-and-baselines.md).

## Hooks and CI that do not fit

Xaden chains into husky, plain git hooks, pre-commit and lefthook, and keeps what your hooks already do. It never sets
`core.hooksPath` over a manager. husky hooks are files in the repository, so that step is its own commit. The others live inside
`.git`, so each teammate runs `xaden project setup` once after cloning.

A hook manager or CI system outside this list stops the run with exit code 4 and a manual step. Adopt without that part with
`--skip-hooks` or `--skip-ci`.

## Make the owners bite

A `CODEOWNERS` entry only asks for a review; the repository settings make it binding. On the default branch (Settings, Rules, a
branch ruleset, or branch protection) turn on "Require a pull request before merging", "Require review from Code Owners" and
"Require status checks to pass" with the Xaden workflow's check as a required one. Without these, one contributor can still
change `xaden/xaden.conf`, a baseline or the workflow alone. Xaden cannot set them for you; they need repository admin rights.

## On Forgejo

Xaden works the same way on a Forgejo instance, Codeberg or your own (REQ-186 to REQ-188). It takes the forge from the host of
`origin`: `github.com` is GitHub, any other host Forgejo, and a repository without a remote GitHub. When that guess is wrong, for
example on a GitHub Enterprise host, set `forge = github` or `forge = forgejo` in `xaden/xaden.conf`.

On Forgejo, adopt writes the workflows to `.forgejo/workflows/` and the CODEOWNERS candidate to `.forgejo/CODEOWNERS-dist`. Forgejo
reads `.github/workflows/` only when `.forgejo/workflows/` is missing, so a project that keeps its own workflows under `.github/`
moves them, or moves Xaden's two files there; `xaden project pin` updates them wherever `xaden.yml` is. The CODEOWNERS rules are
regular expressions (`^xaden/xaden\.conf$`), not the patterns GitHub uses.

Before the first pull request:

1. Turn on Actions in the repository settings and register a runner (Forgejo's runner guide). On a self-hosted instance the
   runner needs to reach github.com for the Xaden release, ShellCheck and gitleaks, PyPI for Semgrep, Bandit and pip-audit, and
   the action mirror: data.forgejo.org, or what the instance sets as `DEFAULT_ACTIONS_URL`. The pinned `actions/checkout`,
   `actions/setup-python` and `actions/setup-node` commits are on data.forgejo.org.
2. Set `runs-on` in `xaden.yml` and `xaden-settings.yml` to a label of your runner; adopt writes `ubuntu-latest`. `xaden project
   pin` keeps the label, so it never causes a `-dist` file. Tell actionlint about the label, or `xaden check` fails on it: a file
   `.github/actionlint.yaml` with `self-hosted-runner:`, `labels:` and your label as a list item. Forgejo reads only the workflows
   under `.forgejo/`, so this file does not start anything. Forgejo also warns that it does not support the `permissions:` field
   of both workflows and runs them anyway; the token's rights come from the instance.
3. Merge the adopt pull request, then protect the default branch. Not before: `xaden-settings.yml` runs from the default branch, so
   its check reports only once the file is there. In the branch protection turn on "Enable status check" and add the checks of both
   workflows to the "Status check patterns". Forgejo names a check `<workflow> / <job> (<event>)`, so `xaden / xaden (*)` and
   `xaden-settings / settings (*)` match them. Turn on the review rules and code owners as in [Make the owners bite](#make-the-owners-bite).
4. Install [tea](https://gitea.com/gitea/tea) and log in once with `tea login add`, using an access token with "Read and write" for
   repository and issue and "Read" for user. tea 0.16 needs git's English messages outside a repository; if it stops with a
   translated `git rev-parse` error there, prefix the command with `LC_ALL=C`. With it `xaden check` shows the result of a
   delegated CI job, and adopt offers to open the pull request. Without it both say what to do by hand; nothing fails.

Upgrading from 0.10.0 on a runner with jq 1.6 (Ubuntu 22.04 images): the job `settings` runs the Xaden of the default branch, and
in 0.10.0 the label does not count there. The pull request of `xaden project pin` therefore stays red after the label; a repository
admin merges that one pull request with the override of the branch protection. From 0.10.1 on the label works.

## Take it out again

```bash
xaden project remove
```

- `xaden project remove`: deletes `xaden/` and undoes exactly the paths listed in `xaden/footprint.txt`. Review the result with `git status`, then commit.

`xaden core ignore-list` prints `xaden/`, `AGENTS.md` and, when present, `CLAUDE.md`, one per line, for `.dockerignore`, `.npmignore` and archive
excludes.

## Working with assistants afterwards

Claude Code, GitHub Copilot and Mistral Vibe users get a slash command for each prompt (`/xaden-kickoff`, `/xaden-feature`, `/xaden-bugfix` and so on), and
Codex CLI users a skill they start with `$xaden-kickoff`, `$xaden-feature` and so on. Each one only tells the assistant to run `xaden prompt <name>`; a file of
the same name that exists already stays as it is. Other assistants run `xaden prompt kickoff`, `xaden prompt feature` and so on to print the
task prompt. A prompt of the same name in `xaden/prompts/` replaces the default for all of them. Copilot prompt files work in VS Code, and Vibe
reads project skills only from a folder you marked as trusted.

## Next

[Check modes and baselines](check-modes-and-baselines.md), then [Kick off with your assistant](kick-off-with-your-assistant.md).
