---
name: perceptual-visual-audit
description: Run multi-checkpoint full-lap visual captures and automated perceptual frame-metric audits across all 13 tracks, garage, and night scenes. Do NOT use for code-only unit tests or Blender modeling.
---

# Skill: `perceptual-visual-audit`

## Procedure
1. Check CLI options with `python scripts/audit_frame_metrics.py --help` (once implemented in `S0.3.2`).
2. Capture `0%`, `15%`, `35%`, `55%`, `75%`, and `90%` spline checkpoints plus garage, night headlights, and vehicle close-ups via `scripts/capture_full_lap_audit.gd`.
3. Run `python scripts/audit_frame_metrics.py` and verify thresholds:
   - White-clip `<= 5%` (`< 3%` Russian City snow)
   - Black-crush `<= 8%` daytime (`<= 35%` night)
   - Urban prop count `>= 28` within `150 m` across full lap
   - Accurate HUD surface labels, unique plates, and draw-call ceilings
4. Visually inspect captured PNGs and record findings in `docs/VISUAL_VALIDATION.md`.

## Progressive Disclosure
- Metric thresholds & failure triage: [references/perceptual-thresholds.md](references/perceptual-thresholds.md)
