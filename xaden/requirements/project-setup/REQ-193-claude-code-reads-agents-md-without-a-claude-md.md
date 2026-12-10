---
id: REQ-193
type: job
epic: project-setup
priority: should
status: approved
updated: 2026-12-10
---

# Claude Code reads AGENTS.md; Xaden keeps no CLAUDE.md

## Job

When my team uses Claude Code, I want to keep one rule file, `AGENTS.md`, for every assistant, so I can stop Claude from writing rules into a second file that the other assistants do not read.

Claude Code 2.1.277 and later reads `AGENTS.md` when the project has no `CLAUDE.md`, in the project folder and in every folder above it. A `CLAUDE.md` in any of those folders makes it skip every `AGENTS.md`, so a `CLAUDE.md` holding only `@AGENTS.md` is no longer needed and a leftover one hides the rules of the folders below. Imports (`@file`) work in `AGENTS.md` too.

## Acceptance criteria

- Given `xaden project create` or `xaden project adopt` for Claude Code users, then Xaden adds the slash commands and no `CLAUDE.md`; the question no longer names `CLAUDE.md`.
- Given `xaden project adopt` on a repository with a `CLAUDE.md` at its root, whichever assistants are picked, then the plan moves its text without the `@AGENTS.md` lines to the end of `AGENTS.md`, outside the Xaden markers, under the heading `## Moved from CLAUDE.md`, and deletes `CLAUDE.md`; a `CLAUDE.md` that held only `@AGENTS.md` is deleted and nothing moves. `--plan` shows both.
- Given a root `CLAUDE.md` that is a symbolic link, then Xaden deletes the link when it points to `AGENTS.md` and otherwise leaves it and warns that Claude Code skips `AGENTS.md` while it exists.
- Given `xaden project pin` in a project that an older Xaden adopted, then the upgrade branch moves or deletes the root `CLAUDE.md` the same way and drops its `line CLAUDE.md` and `created-line CLAUDE.md` entries from `xaden/footprint.txt`.
- Given `xaden project remove`, then text moved from `CLAUDE.md` stays in `AGENTS.md` and no `CLAUDE.md` comes back.
- Given the guides and the template, then they say Claude Code reads `AGENTS.md` itself from version 2.1.277, only in a folder it trusts and only while no `CLAUDE.md` exists in the project or a folder above it, and they no longer tell anyone to create a `CLAUDE.md`.
- Given the Xaden repository, then it has no `CLAUDE.md`; its `AGENTS.md` imports `template/AGENTS.md`.

Changes REQ-066, REQ-073 and REQ-075: their `CLAUDE.md` criteria no longer apply to new adoptions; `xaden core ignore-list` still prints `CLAUDE.md` while one exists.

Refs: REQ-066, REQ-067, REQ-073, REQ-080.
