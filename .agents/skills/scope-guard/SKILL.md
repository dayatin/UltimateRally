---
name: scope-guard
description: >-
  Enforce strict adherence to active subphase requirements and prevent scope creep or premature future-subphase work.
---

# Skill: `scope-guard`

## Purpose
Keep every change focused, minimal, and aligned with the approved subphase acceptance criteria.

## Trigger Conditions
Before editing files, during `/check-scope`, or when evaluating newly discovered ideas.

## Required Inputs
Active subphase definition, proposed changes or file list.

## Execution Procedure
1. Map every proposed file change directly to an active subphase acceptance criterion.
2. Flag any unrelated refactoring, speculative feature, or future-subphase work.
3. Defer out-of-scope improvements to the backlog/appropriate future subphase.

## Expected Outputs
Scope verdict (`IN_SCOPE` or `OUT_OF_SCOPE` with deferral note).

## Validation Criteria
100% of modified files directly serve the active subphase.

## Failure Handling
If out-of-scope edits were made, revert them or split them cleanly before continuing.

## Completion Criteria
Active work strictly matches approved subphase scope.
