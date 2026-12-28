---
name: ai-course-correction
description: >-
  Detect and recover from architectural drift, repeated failed attempts, overengineering, or unverified claims.
---

# Skill: `ai-course-correction`

## Purpose
Restore disciplined execution immediately whenever a workflow or agent deviates from engineering standards.

## Trigger Conditions
Executing `/course-correct`, hitting >2 failed attempts on one issue, or detecting rule violations.

## Required Inputs
Current objective, observed deviation, recent command/test outputs.

## Execution Procedure
1. STOP the affected work immediately.
2. Document Intended Objective, Actual Deviation, Root Cause, Impact, and Corrective Action.
3. Simplify or revert deviating changes and return to verified baseline.

## Expected Outputs
Course-correction record and revised execution plan within approved scope.

## Validation Criteria
Root cause addressed without introducing unapproved architectural changes.

## Failure Handling
If blocked by an external constraint or missing requirement, mark subphase `BLOCKED` and escalate to the user.

## Completion Criteria
Execution back on track with verified root-cause resolution.
