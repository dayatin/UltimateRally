# Workflow: `/implement-subphase`

- **Logical Identifier:** `/implement-subphase`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/implement-subphase.md`) invoked by agent/user via `/implement-subphase` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Execute the active subphase tasks using assigned specialist agents and relevant skills.

## Inputs
Active `IN_PROGRESS` subphase

## Outputs
Implemented source/assets/config within subphase scope

## Execution Boundaries
Strict adherence to `scope-guard` and active subphase boundaries.

## Failure Behavior
Invoke `/course-correct` on >2 repeated failures or scope drift.
