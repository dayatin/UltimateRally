---
description: Authoritative engineering rules and multi-agent operating contract for Ultimate Rally Infinite Horizons.
---

# AGENTS.md — Ultimate Rally: Infinite Horizons

This workspace follows a strict, phased multi-agent engineering system for **Ultimate Rally: Infinite Horizons** (cross-platform photorealistic endless 3D rally racing game for Android, iOS, Windows, Linux, and macOS).

## Mandatory Operating Rules

1. **Single Active Subphase:** Follow `PROJECT -> STAGE -> PHASE -> SUBPHASE -> TASK`. Only **one** subphase may be `IN_PROGRESS` at any time. Never begin a future subphase without explicit user approval.
2. **State Source of Truth:** Read `state/project-progress.json`, `state/active-subphase.json`, `state/known-issues.json`, and `docs/SUBPHASE_TRACKER.md` before starting or resuming any work. Maintain all 6 persistent state files (`project-progress.json`, `active-subphase.json`, `approval-history.json`, `budget-tracking.json`, `known-issues.json`, `validation-results.json`). Never infer completion from conversation summaries — verify actual repository files and test output.
3. **Stop & Confirm Gate:** After completing a subphase, update the persistent `state/*.json` tracking files and `docs/SUBPHASE_TRACKER.md`, output the mandatory **Subphase Completion Report**, and **STOP** to await explicit user confirmation.
4. **Correctness & Honesty:** Never fabricate test results, claim unverified platform builds, or substitute silent placeholders for required features. Clearly separate implemented vs. unimplemented work.
5. **Scope & Preservation:** Implement only requirements for the active subphase. Protect existing working code and user data. Prefer reversible changes.

## Rule Modules

- Global Engineering Contract: `.agents/rules/global-engineering-contract.md`
- Project Rally Rules: `.agents/rules/project-rally-rules.md`
- Multi-Agent Authority & Boundaries: `.agents/rules/agent-boundaries.md`
- Course Correction & Budgets: `.agents/rules/course-correction-and-budgets.md`
- Specialist Agent Roster (15 Agents): `.agents/agents/ROSTER.md`
- Reusable Skills (25 Skills): `.agents/skills/<skill-name>/SKILL.md`
- Development Workflows (17 Workflows): `.agents/workflows/<workflow-name>.md`
- Execution Templates & Quality Gates: `.agents/templates/`
