# Workflow: `/verify-platforms`

- **Logical Identifier:** `/verify-platforms`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/verify-platforms.md`) invoked by agent/user via `/verify-platforms` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Run `cross-platform-build` skill to export and verify all supported target platforms.

## Inputs
Godot project + export presets

## Outputs
Updated platform verification report + artifacts in `builds/`

## Execution Boundaries
Honest reporting of locally verified vs. CI/blocked platforms.

## Failure Behavior
Mark missing SDK/host platforms `BLOCKED`; never claim unverified compatibility.
