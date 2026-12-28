# Workflow: `/plan-stage`

- **Logical Identifier:** `/plan-stage`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/plan-stage.md`) invoked by agent/user via `/plan-stage` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Break down the next stage into concrete phases, subphases, ADRs, interfaces, and budgets.

## Inputs
Approved prior stage + product spec

## Outputs
ADRs in `docs/adr/` + updated subphase definitions in `state/progress.json`

## Execution Boundaries
Planning and architecture only; no feature implementation.

## Failure Behavior
If requirements conflict, clarify with user before locking ADRs.
