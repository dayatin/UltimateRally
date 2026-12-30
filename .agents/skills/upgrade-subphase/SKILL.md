---
name: upgrade-subphase
description: Execute strictly one All-Track & All-Vehicle Upgrade Overhaul subphase (S0-S5) using scripts/manage_upgrade_tracker.py, verification gates, changelog sync, and mandatory stop-gate reporting.
---

# Skill: Upgrade Subphase Executor

## When to Use
- Executing any single subphase from `S0.1.1` through `S5.1.4` in `docs/UPGRADE_OVERHAUL_TRACKER.json`.

## Exclusions
- Do NOT batch multiple subphases into one turn or commit.
- Do NOT edit game source files before Stage 0 governance (`S0.1.1`–`S0.1.5`) is `VERIFIED`.

## Procedure
1. Check active state: `python scripts/manage_upgrade_tracker.py --status`.
2. Transition target ID to active: `python scripts/manage_upgrade_tracker.py --start <ID>`.
3. Implement strictly the scope for `<ID>`, preserving `gl_compatibility`, `untyped_declaration=2`, `WorldOrigin`, and `247+` tests.
4. Run required verification commands (tests, GLB/asset/security/framework validators, OpenGL 3.3 perceptual audit, or benchmarks).
5. Record verification: `python scripts/manage_upgrade_tracker.py --verify <ID> --evidence <path> --metrics "<summary>"` (or `--block <ID> --reason "<reason>"`).
6. Append to `CHANGELOG.md` and `TODO.md`, commit strictly that single subphase, push, and **STOP** with the Subphase Completion Report.
