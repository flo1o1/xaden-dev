# Release a version

Cut a version when you decide to: checked, stamped in the changelog and tagged locally. Xaden never pushes.

## Before you start

- The work is committed and the working tree is clean.
- The project has a `VERSION` file and a `CHANGELOG.md` with an `Unreleased` section. New projects have both. An adopted repository that has neither cannot use `xaden project release`; release it with your own process.

## Release

```bash
xaden project release minor
```

- `xaden project release minor`: checks everything in strict mode, stamps `VERSION` and the changelog section, commits and tags locally. Use `major` for a breaking change, `minor` for a backwards-compatible feature and `patch` for a bug fix. `xaden project release minor --pre alpha` makes the pre-release `0.1.0-alpha`; `pre` makes the next (`alpha.2`), `pre --pre beta` changes the id, `final` drops the suffix. Each pre-release stamps its own changelog section. `xaden check --release` is the gate before a release: the full check plus unfilled TODO markers in `SECURITY.md` and the threat model.

If the project has a `changelog.d/` folder (see [Build features](build-features.md)), the release puts every fragment and the bullets already under `Unreleased` into the new version exactly once and deletes only the fragments it used; `changelog.d/README.md` stays. A malformed fragment stops the release before any file changes. Without the folder the release works as before.

It refuses to continue while a check fails, a required tool is missing, a requirement, `SECURITY.md` or `xaden/threat-model.md` still contains an unfilled `TODO` marker, or the security reviews folder holds no report of the version about to be released. The report's file name carries the version, for example `2026-12-03-pre-release-0.9.3.md` (`0.9.30` does not count). A pre-release needs its own report like any release. The check cannot be switched off; the report may be short. A failed step restores the files, so a failed release leaves nothing half-done.

Push when you want:

```bash
git push --follow-tags
```

- `git push --follow-tags`: sends the release commit and its tag. Pushing sends code out, so it is your decision.

In Claude Code, type `/xaden-release` for the checklist the assistant follows, including the security review before every release. Save its report in the security reviews folder before you run the release. In any
other assistant, tell it to run `xaden prompt release`.

## Next

[Join a project that uses Xaden](join-a-project.md).
