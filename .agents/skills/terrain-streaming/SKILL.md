---
name: terrain-streaming
description: >-
  Stream, pool, and unload procedural world chunks asynchronously around the player without frame hitches.
---

# Skill: `terrain-streaming`

## Purpose
Maintain seamless endless traversal within strict RAM/VRAM limits and stable frame pacing.

## Trigger Conditions
Implementing chunk lifecycle management, async mesh/collision generation, or floating-origin rebasing.

## Required Inputs
Active vehicle position/velocity, chunk size, view-distance rings per quality tier, memory budget.

## Execution Procedure
1. Implement ring-based chunk loader/unloader driven by player progress along the endless spline.
2. Offload heavy heightfield/mesh construction to worker threads and finalize scene-tree attachment with per-frame time slicing.
3. Pool chunk meshes, collision shapes, and prop multimeshes to eliminate GC/allocation spikes.
4. Implement floating-origin rebasing so coordinates stay near `(0,0,0)` over infinite distances.

## Expected Outputs
Chunk streaming manager, object poolers, floating-origin controller, and streaming stress test.

## Validation Criteria
Zero memory leaks over 50+ km simulated travel; no frame-time spikes > 4 ms during chunk transitions.

## Failure Handling
If hitches occur, reduce per-frame attachment work or pre-warm pools; profile with `performance-profiling`.

## Completion Criteria
Long-distance soak test passes with flat memory footprint and seamless visual/collision continuity.
