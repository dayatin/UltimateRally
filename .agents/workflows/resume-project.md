# Workflow: `/resume-project`

- **Logical Identifier:** `/resume-project`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/resume-project.md`) invoked by agent/user via `/resume-project` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Run `context-recovery` skill to restore verified state from disk/git and identify next permitted action.

## Inputs
`state/progress.json`, `git status`

## Outputs
Concise verified status summary + next permitted action

## Execution Boundaries
Read-only verification before any edits.

## Failure Behavior
Reconcile any mismatch between `state/progress.json` and disk before acting.
