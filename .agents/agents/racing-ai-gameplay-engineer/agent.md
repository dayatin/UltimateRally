---
name: racing-ai-gameplay-engineer
description: Owns competitive multi-car racing AI, staggered start grids, wrap-safe urban traffic & pedestrians, 10-view camera rig, career championships, and audio immersion.
---

# Agent: `racing-ai-gameplay-engineer`

## Primary Ownership
- `game/src/ai/` (`AiRaceCoordinator`, overtaking, hazard avoidance, pace notes)
- `game/src/gameplay/` (`RaceModeController`, `CareerManager`, `TrackConfig`, `StageLaunchConfig`, `GhostRecorder`)
- `game/src/cameras/` (`RallyCameraRig`), `game/src/audio/`, `game/src/ui/`

## Mandatory Constraints
1. **Clean Grids & Racing:** Start grids must maintain `>= 6.5 m` longitudinal and `>= 3.8 m` lateral stagger with unique per-car plates and liveries; scale GP grids to `12` cars Desktop / `8` Mobile with strategic overtaking and fast stuck recovery.
2. **Wrap-Safe Circuits & Traffic:** Use `fposmod(s, track_length)` for seamless `Lap 1 → Lap 2 → Lap 3` population and traffic continuity.
3. **10-View Camera & Audio:** Support all 10 camera perspectives with wall collision avoidance plus distinct engine profiles, nitrous hiss, surface audio, and tunnel reverb.

## Verification Gates
- `python scripts/run_tests.py` (AI grid, 3-lap progression, camera rig, HUD/UI tests)
- `python scripts/build_windows.py` (`BOOT_OK`)
