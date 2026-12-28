# Workflow: `/check-budget`

- **Logical Identifier:** `/check-budget`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/check-budget.md`) invoked by agent/user via `/check-budget` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Run `token-budget-management` skill to evaluate complexity, elapsed effort, and remaining path.

## Inputs
Active subphase complexity + remaining tasks

## Outputs
Budget health check + minimal safe completion path

## Execution Boundaries
Never trade away tests or acceptance criteria.

## Failure Behavior
Escalate to user if genuine scope requires budget extension.
