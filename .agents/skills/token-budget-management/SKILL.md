---
name: token-budget-management
description: >-
  Allocate, monitor, and optimize token and time budgets based on subphase complexity.
---

# Skill: `token-budget-management`

## Purpose
Deliver high-quality verified results with the smallest sufficient budget without cutting validation corners.

## Trigger Conditions
Starting a subphase, executing `/check-budget`, or approaching complexity budget limits.

## Required Inputs
Subphase complexity rating (`TRIVIAL`..`VERY HIGH`), remaining work checklist.

## Execution Procedure
1. Assign complexity tier and 70/20/10 split (implementation / validation / planning).
2. Batch parallel reads/edits and avoid repeated full-repo scans or redundant summaries.
3. If approaching budget, trim non-essential activities while preserving all mandatory tests and acceptance criteria.

## Expected Outputs
Budget allocation or re-scoped minimal safe completion path.

## Validation Criteria
Zero bypassed tests or acceptance criteria; honest reporting (`Not measurable` when exact token count is unavailable).

## Failure Handling
If genuine complexity exceeds budget, request explicit user budget extension rather than shipping incomplete work.

## Completion Criteria
Subphase completes within budget or with approved adjustment.
