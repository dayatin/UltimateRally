---
name: graphics-optimization
description: >-
  Optimize draw calls, shaders, LOD distances, overdraw, and post-processing across desktop and mobile quality tiers.
---

# Skill: `graphics-optimization`

## Purpose
Ensure smooth target frame rates across Low/Medium/High/Ultra presets on Windows, Linux, macOS, Android, and iOS.

## Trigger Conditions
Implementing graphics settings, optimizing scene rendering, or fixing GPU frame-time regressions.

## Required Inputs
Quality tier specs, GPU profiler captures, scene draw-call and triangle counts.

## Execution Procedure
1. Audit draw calls, MultiMesh batching, shadow cascades, and transparent particle overdraw.
2. Configure HLOD/LOD hysteresis, occlusion culling, and distance-based shadow fade.
3. Tune quality presets (`Low`, `Medium`, `High`, `Ultra`) mapping renderer features to hardware tiers.
4. Measure before/after GPU frame time and VRAM usage.

## Expected Outputs
Optimized shaders/scenes, graphics preset manager, and before/after benchmark log.

## Validation Criteria
Frame time and VRAM stay within tier budgets without visual artifacts or pop-in regressions.

## Failure Handling
Revert any optimization that breaks visual fidelity or fails to yield measurable gain.

## Completion Criteria
Verified frame-time improvement documented and quality presets validated.
