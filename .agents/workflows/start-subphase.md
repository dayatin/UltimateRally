# Workflow: `/start-subphase`

- **Logical Identifier:** `/start-subphase`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/start-subphase.md`) invoked by agent/user via `/start-subphase` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Initialize the single next approved subphase: verify dependencies, criteria, agents, and budget.

## Inputs
User approval of previous subphase + `state/progress.json`

## Outputs
Active subphase marked `IN_PROGRESS` with explicit acceptance criteria and budget

## Execution Boundaries
Must confirm no other subphase is `IN_PROGRESS`.

## Failure Behavior
Abort and report if dependencies are unmet or prior subphase is not `APPROVED`.
