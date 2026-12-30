---
trigger: model_decision
description: Enforce strict one-subphase-at-a-time execution, tracker updates, zero placeholders, and mandatory Subphase Completion Report stop gates during the Realism Overhaul.
---

# Rule: One-Subphase-At-A-Time Execution Gate

1. **Single Active Subphase:** Execute strictly **one** subphase per cycle/commit. Never batch multiple subphases, never skip ahead, and never edit game code/assets before Stage 0 governance (`S0.1.1`–`S0.1.5`) is `VERIFIED`.
2. **Tracker Discipline:** Mark the active subphase `IN_PROGRESS` before editing files and mark it `VERIFIED` only after all acceptance criteria, automated tests, and visual/performance checks pass with zero `SCRIPT ERROR`s. Sync the active program tracker (`docs/UPGRADE_OVERHAUL_TRACKER.{json,md}` via `scripts/manage_upgrade_tracker.py`; preserve completed `docs/REALISM_OVERHAUL_TRACKER.{json,md}`), `CHANGELOG.md`, and `TODO.md`.
3. **Zero Placeholders & Radical Honesty:** Never ship icosphere trees, solid-black opaque windows, floating debug wedges, stubbed gameplay, or fabricated metrics. Keep unattached hardware (e.g., Android `iQOO 10R` when `ADB_NOT_FOUND`) explicitly marked `UNVERIFIED`.
4. **Mandatory Stop Gate:** Emit the Subphase Completion Report (ID/status, files modified, exact commands + observed results, updated progress, next queued subphase) and STOP for explicit user confirmation before editing the next subphase.
