# Workflow: `/audit-project`

- **Logical Identifier:** `/audit-project`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/audit-project.md`) invoked by agent/user via `/audit-project` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Run `repository-audit` skill and verify repository/toolchain/platform state.

## Inputs
Workspace path

## Outputs
Audit report in `docs/audit/` + updated `state/progress.json`

## Execution Boundaries
Read-only inspection plus minimal baseline init if greenfield.

## Failure Behavior
Log missing toolchains/SDKs honestly; never fabricate readiness.
