---
id: REQ-179
type: quality
epic: assistant-guidance
priority: should
status: approved
updated: 2026-12-03
paths: template/AGENTS.md, template/docs/rules/requirements.md, template/prompts/feature.md, template/prompts/bugfix.md
---

# Tests are deterministic first, probabilistic checks only with a stated reason

## Quality goal

A test or check gives the same result on the same input and fails with an exit code. A model that reads logs, states or output and judges them can misjudge them (a CI watcher took an empty check list for "finished" while no workflow had started), so such a judgement is used only as an exception, with its reason written next to the check.

## Acceptance criteria

- Given the rules (`AGENTS.md` §4 and the `xaden/RULES.md` an adopted project renders), then they say that tests and checks are deterministic scripts with an exit code first, and that a model's judgement is an exception whose reason is written next to the check.
- Given `docs/rules/requirements.md` §4, then it says the same with the example and where the reason goes.
- Given the prompts `feature` and `bugfix`, then their test step names the rule.
- Given the size budget (REQ-126), then `template/AGENTS.md` and the rendered `xaden/RULES.md` stay within it.

Not in scope: a check that fails when an acceptance criterion has no test script. It could only guess which script covers which criterion, which is the kind of judgement this rule keeps out of checks.

Refs: issue 143 (flo1o1/xaden-dev).
