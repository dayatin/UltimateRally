---
name: context-recovery
description: >-
  Rebuild accurate working context cleanly after session restarts or context compaction without wasting tokens.
---

# Skill: `context-recovery`

## Purpose
Resume work accurately from persisted repository state rather than relying on stale conversation memory.

## Trigger Conditions
Starting a new session, resuming after interruption, or executing `/resume-project`.

## Required Inputs
`state/progress.json`, `docs/SUBPHASE_TRACKER.md`, `git status`, active subphase files.

## Execution Procedure
1. Read `state/progress.json` to find the single active subphase and last approved subphase.
2. Run `git status -s` and verify actual files referenced in completion evidence exist.
3. Load only the rules/skills/files directly required by the active subphase.

## Expected Outputs
Verified concise state summary and next permitted action.

## Validation Criteria
Context matches real disk/git state; zero reliance on unverified memory.

## Failure Handling
If `state/progress.json` disagrees with repository files, audit the discrepancy and reconcile before coding.

## Completion Criteria
Agent is accurately aligned on the active subphase with minimal token usage.
