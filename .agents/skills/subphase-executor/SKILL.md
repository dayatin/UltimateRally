---
name: subphase-executor
description: Execute strictly one Realism Overhaul subphase at a time with tracker updates, verification gates, changelog sync, and mandatory stop-gate reporting. Do NOT use for multi-subphase batching or ad-hoc exploration.
---

# Skill: `subphase-executor`

## Procedure
1. Inspect active status via `python scripts/manage_realism_tracker.py --help` and `--status`.
2. Mark the single target subphase `IN_PROGRESS` (`--start <ID>`) before editing any files.
3. Implement strictly the scoped files for that subphase, preserving `untyped_declaration=2` and `gl_compatibility`.
4. Run relevant verification commands (`run_tests.py`, `validate_glb.py`, `validate_assets.py`, `security_audit.py`, `validate_antigravity_framework.py`, `audit_frame_metrics.py`).
5. Mark `VERIFIED` (`--verify <ID> --evidence "..."`) only on 0 failures and 0 `SCRIPT ERROR` lines, append to `CHANGELOG.md`, sync `TODO.md`, and STOP with the Subphase Completion Report.

## Progressive Disclosure
- Checklist & report format: [references/subphase-gate-checklist.md](references/subphase-gate-checklist.md)
