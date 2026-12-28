---
name: progress-tracking
description: >-
  Maintain synchronized machine-readable (`state/progress.json`) and human-readable (`docs/SUBPHASE_TRACKER.md`) project progress.
---

# Skill: `progress-tracking`

## Purpose
Ensure single-source-of-truth tracking of every stage, phase, subphase, status, budget, and approval gate.

## Trigger Conditions
Starting, updating, blocking, completing, or approving any subphase, or executing `/check-progress`.

## Required Inputs
`state/project-progress.json`, `state/active-subphase.json`, `state/approval-history.json`, `state/budget-tracking.json`, `state/known-issues.json`, `state/validation-results.json`, `scripts/update_state.py`, `scripts/sync_tracker.py`.

## Execution Procedure
1. Update the active subphase across all 6 `state/*.json` files via `python scripts/update_state.py` with factual evidence (files changed, tests, criteria, status).
2. Enforce allowed status enum (`NOT_STARTED`, `READY`, `IN_PROGRESS`, `BLOCKED`, `VALIDATING`, `REVIEW_REQUIRED`, `COMPLETED`, `APPROVED`, `DEFERRED`, `REOPENED`).
3. Run `python scripts/sync_tracker.py` to validate all 6 JSON files and regenerate `docs/SUBPHASE_TRACKER.md`.

## Expected Outputs
Updated `state/progress.json` and synchronized `docs/SUBPHASE_TRACKER.md`.

## Validation Criteria
JSON validates cleanly, at most one subphase is `IN_PROGRESS`, and markdown tracker matches JSON.

## Failure Handling
If schema validation fails, fix invalid fields before reporting completion.

## Completion Criteria
Both trackers are valid, synchronized, and accurately reflect repository state.
