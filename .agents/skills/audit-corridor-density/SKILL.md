---
name: audit-corridor-density
description: Audit 0-35 m roadside corridor prop density, regional authenticity, ground/curb clearance, and horizon continuity across NYC, Desert, Russian, and 10 natural rally stages.
---

# Skill: Corridor Density & Set-Dressing Audit

## When to Use
- After editing `TrackLandmarkLibrary`, `PropScatterGenerator`, `TerrainChunkBuilder`, `UrbanTrafficController`, or regional Blender architecture/props.

## Exclusions
- Do NOT use for vehicle dynamics tuning or headless unit-only refactors.

## Procedure
1. Capture target tracks across `0%`, `15%`, `35%`, `55%`, `75%`, `90%` spline checkpoints via `scripts/capture_full_lap_audit.gd`.
2. Inspect rendered PNGs at `medium`/`high` resolution for:
   - Rich `0–35 m` flanking prop density (garages, tents, barriers, poles, sagging cables, street signs, hydrants, mailboxes, shelters, parked vehicles, foliage cards, barricaded crowds).
   - Zero bare concrete/horizon gaps, zero rural scatter leaking into urban cities, zero curb clipping outside `4.86 m` raised sidewalks, zero floating bases.
3. Run `python scripts/audit_frame_metrics.py --manifest <path> --report-only` and confirm `props150m >= 28`, `hud=TARMAC` on all 18 urban checkpoints, `wc <= 5.0%` (`< 3.0%` Russian snow), and `bc <= 8.0%` day (`<= 35.0%` night).
