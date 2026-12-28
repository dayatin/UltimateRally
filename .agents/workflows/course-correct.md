# Workflow: `/course-correct`

- **Logical Identifier:** `/course-correct`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/course-correct.md`) invoked by agent/user via `/course-correct` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Run `ai-course-correction` skill to halt drift, diagnose root cause, and restore approved path.

## Inputs
Observed deviation or repeated failure

## Outputs
Structured deviation report + corrective plan

## Execution Boundaries
Halts deviating edits immediately.

## Failure Behavior
Mark subphase `BLOCKED` and escalate if external blocker cannot be resolved.
