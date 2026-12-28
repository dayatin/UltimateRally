# Workflow: `/complete-subphase`

- **Logical Identifier:** `/complete-subphase`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/complete-subphase.md`) invoked by agent/user via `/complete-subphase` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Finalize active subphase: update `state/progress.json`, sync `docs/SUBPHASE_TRACKER.md`, emit completion report.

## Inputs
Passing validation + `AGENT 15` review sign-off

## Outputs
Subphase marked `COMPLETED` (`PENDING_USER_APPROVAL`) + Completion Report

## Execution Boundaries
Must STOP immediately after report; never auto-advance.

## Failure Behavior
Refuse to mark `COMPLETED` if any mandatory acceptance criterion fails.
