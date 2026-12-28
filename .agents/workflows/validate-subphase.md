# Workflow: `/validate-subphase`

- **Logical Identifier:** `/validate-subphase`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/validate-subphase.md`) invoked by agent/user via `/validate-subphase` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Run automated tests, static checks, and relevant platform/smoke builds for the active subphase.

## Inputs
Implemented subphase artifacts

## Outputs
Factual test/build logs and pass/fail evidence

## Execution Boundaries
Transitions subphase to `VALIDATING`.

## Failure Behavior
On any failure, remain in active subphase, fix root cause, and re-run; never fabricate passes.
