---
description: Audit 0-35 m roadside corridor density, regional authenticity, curb/ground seating, and perceptual metrics across urban and rural tracks.
---

# Workflow: `/audit-corridor-density`

1. Read skill `.agents/skills/audit-corridor-density/SKILL.md`.
2. Capture `0%/15%/35%/55%/75%/90%` checkpoints using `scripts/capture_full_lap_audit.gd` (OpenGL 3.3, `1280x720`).
3. Run `python scripts/audit_frame_metrics.py --manifest <out>/audit_manifest.json --report-only`.
4. Visually inspect key PNGs for `0–35 m` flanking density, zero rural/urban leakage, zero floating/curb-clipping props, and zero bare horizon gaps.
5. Report exact per-track `props150m`, `dc`, `wc`, `bc`, and `hud` surface findings.
