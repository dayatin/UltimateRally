# Workflow: `/check-scope`

- **Logical Identifier:** `/check-scope`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/check-scope.md`) invoked by agent/user via `/check-scope` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Run `scope-guard` skill against current `git diff` / planned edits.

## Inputs
Active subphase criteria + `git diff`

## Outputs
Scope compliance report

## Execution Boundaries
Read-only audit.

## Failure Behavior
Flag and revert/defer any out-of-scope changes.
