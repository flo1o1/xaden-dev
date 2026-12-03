---
id: REQ-181
type: job
epic: project-setup
priority: should
status: approved
updated: 2026-12-03
paths: scripts/adopt-lib.sh, scripts/xaden.sh
---

# add-preset keeps a tool's existing configuration and can take part of a preset

## Job

When I add Xaden's preset to a project that already configures a tool somewhere else (`[tool.ruff]` in `pyproject.toml`, `[mypy]` in `setup.cfg`, `eslintConfig` in `package.json`), or that cannot use every tool of the preset (a type check whose imports only resolve in a container), I want `xaden project add-preset` to leave that configuration in charge and let me pick the tools, so I can get the preset's checks without a file that silently replaces my settings.

## Acceptance criteria

- Given a tool of the preset is configured already in any place it reads (ruff: `ruff.toml`, `.ruff.toml`, `[tool.ruff]` in `pyproject.toml`; mypy: `mypy.ini`, `.mypy.ini`, `[mypy]` in `setup.cfg`, `[tool.mypy]` in `pyproject.toml`; ESLint: `eslint.config.*`, `.eslintrc*`, `eslintConfig` in `package.json`), when the preset is applied, then the preset's file for that tool is not written, the output names the existing place, and the preset's version can be saved as `<file>.xaden-new` on request, as for a file of the same name (REQ-069).
- Given `xaden project add-preset python --only ruff,pytest`, then only those tools' files are written and only their kinds are mapped to `check.*`; `mypy.ini` is not written and `check.typecheck` is not mapped. An unknown tool name stops with the list of valid ones.
- Given the preset is applied by `add-preset` or `adopt`, then it ends with a list: files written, files skipped with the reason, and the `check.*` kinds mapped.
- Given a tool configured elsewhere, then its `check.*` kind is still mapped, because the tool runs with the project's own configuration.

Ruff uses the closest configuration file and ignores a `pyproject.toml` without `[tool.ruff]` (Ruff docs, "Config file discovery", checked 2026-12-03); a `ruff.toml` written next to `[tool.ruff]` would therefore decide for that directory, which is why none is written.

Refs: issue 150 (flo1o1/xaden-dev).
