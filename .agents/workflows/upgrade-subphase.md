---
description: Execute strictly one Upgrade Overhaul subphase (S0-S5) with tracker transitions, verification gates, changelog sync, and mandatory stop-gate reporting.
---

# Workflow: `/upgrade-subphase`

1. Read skill `.agents/skills/upgrade-subphase/SKILL.md`.
2. Run `python scripts/manage_upgrade_tracker.py --status` and confirm zero other subphase is `IN_PROGRESS`.
3. Run `python scripts/manage_upgrade_tracker.py --start <ID>`.
4. Complete ONLY the scoped changes for `<ID>` (respecting `gl_compatibility`, `untyped_declaration=2`, `asset-material-parity`, and `corridor-set-dressing`).
5. Run required tests, asset/GLB/security/framework checks, and OpenGL 3.3 visual/benchmark checks.
6. Update tracker (`--verify <ID> --evidence <path> --metrics "<summary>"`), append `CHANGELOG.md` and `TODO.md`.
7. Commit strictly `<ID>`, push, output the Subphase Completion Report, and **STOP** for confirmation.
