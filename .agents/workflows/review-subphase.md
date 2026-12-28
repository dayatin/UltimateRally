# Workflow: `/review-subphase`

- **Logical Identifier:** `/review-subphase`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/review-subphase.md`) invoked by agent/user via `/review-subphase` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Execute `AGENT 15: INDEPENDENT REVIEWER` audit of architecture, code quality, and acceptance criteria.

## Inputs
Validated subphase + test evidence

## Outputs
Review verdict (`PASS` or list of required defect fixes)

## Execution Boundaries
Transitions subphase to `REVIEW_REQUIRED`.

## Failure Behavior
Reject superficial/placeholder implementations; return to implementation until defects resolved.
