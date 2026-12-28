# Workflow: `/request-approval`

- **Logical Identifier:** `/request-approval`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/request-approval.md`) invoked by agent/user via `/request-approval` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Present completion evidence and explicitly pause for user confirmation to approve and continue.

## Inputs
Completed subphase report

## Outputs
Explicit user confirmation prompt

## Execution Boundaries
No further implementation actions until user replies.

## Failure Behavior
If user requests revisions, reopen subphase to `IN_PROGRESS`.
