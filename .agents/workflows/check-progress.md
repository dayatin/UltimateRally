# Workflow: `/check-progress`

- **Logical Identifier:** `/check-progress`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/check-progress.md`) invoked by agent/user via `/check-progress` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Inspect `state/progress.json` and `docs/SUBPHASE_TRACKER.md` and report stage/subphase completion metrics.

## Inputs
`state/progress.json`

## Outputs
Progress summary across stages and active subphase status

## Execution Boundaries
Read-only (plus `sync_tracker.py` check).

## Failure Behavior
Flag out-of-sync tracker or multiple `IN_PROGRESS` entries immediately.
