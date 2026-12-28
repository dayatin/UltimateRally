---
name: architecture-review
description: >-
  Design and review cross-platform architecture, module boundaries, interfaces, and ADRs for Ultimate Rally.
---

# Skill: `architecture-review`

## Purpose
Ensure clean modular boundaries, platform-independent core logic, and documented architectural decisions.

## Trigger Conditions
Before introducing major subsystems, changing engine/rendering/physics architecture, or executing `/plan-stage`.

## Required Inputs
Active stage requirements, existing `docs/adr/` records, current module structure.

## Execution Procedure
1. Identify architectural boundaries and data-flow contracts between modules.
2. Verify absence of circular dependencies and platform-specific leaks into core gameplay/physics.
3. Evaluate trade-offs (performance, determinism, mobile/desktop parity, maintainability).
4. Author or update an ADR in `docs/adr/` using `.agents/templates/adr-template.md`.

## Expected Outputs
Approved ADR(s) and explicit interface specifications.

## Validation Criteria
Interfaces are strictly typed, decoupled, and compatible with all 5 target platforms.

## Failure Handling
If architectural drift or coupling is detected, halt implementation and invoke `ai-course-correction`.

## Completion Criteria
ADR committed to `docs/adr/` and reviewed by `AGENT 15: INDEPENDENT REVIEWER`.
