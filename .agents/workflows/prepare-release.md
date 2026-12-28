# Workflow: `/prepare-release`

- **Logical Identifier:** `/prepare-release`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/prepare-release.md`) invoked by agent/user via `/prepare-release` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Execute `dependency-security`, `asset-license-validation`, full QA, and `release-packaging`.

## Inputs
All stage acceptance criteria passed

## Outputs
Versioned release artifacts, checksums, and release checklist

## Execution Boundaries
Requires clean git state and zero failed gates.

## Failure Behavior
Abort release packaging on any failed security, license, or QA check.
