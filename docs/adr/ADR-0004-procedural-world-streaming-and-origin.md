# ADR-0004: Procedural Endless World, Chunk Streaming & Floating-Origin Rebasing

- **Status:** Accepted
- **Date:** 2026-12-27
- **Stage / Subphase:** `STAGE 00 / 00.2.1`
- **Owner:** `AGENT 02: ARCHITECT`, `AGENT 06: WORLD ENGINEER`
- **Reviewers:** `AGENT 10: PERFORMANCE ENGINEER`, `AGENT 15: INDEPENDENT REVIEWER`

## Context
The game must generate endless, photorealistic rally routes across multiple biomes with realistic elevation, camber, surface transitions, and roadside scenery, without running out of memory, stalling the main thread, or suffering 32-bit floating-point precision jitter after driving tens of kilometers.

## Decision
1. **Deterministic Seeded Spline Backbone:**
   - Routes are generated from a 64-bit world seed (`uint64`) in sequential `250 m` road segments using C2-continuous Hermite/Catmull-Rom splines.
   - Each spline sample stores position, tangent, right/up vectors, banking/camber angle, road width, curvature radius (used directly by AI and co-driver pace notes), biome ID, and surface ID.
2. **Chunked Terrain & Roadbed Carving:**
   - World is partitioned into `128 m x 128 m` (or spline-aligned `250 m` corridor) terrain chunks with seamless skirt/vertex edge matching.
   - Procedural FBM/ridged terrain heightfields are blended smoothly into the spline roadbed corridor with verge/ditch/embankment profiles and matching `HeightMapShape3D`/`ConcavePolygonShape3D` collision.
3. **Asynchronous Generation & Object Pooling:**
   - Heightfield, mesh arrays, and MultiMesh prop transforms are computed on `WorkerThreadPool` background threads.
   - Main-thread scene-tree insertion is time-sliced (`<= 2.0 ms/frame` budget).
   - Unloaded chunks behind the player (outside rear retention distance) are returned to an object pool rather than freed/reallocated every chunk.
4. **Floating-Origin Rebasing:**
   - Whenever the player's distance from world origin exceeds **`500 m`**, `WorldOriginController` shifts all active world chunks, vehicles, particles, and decals by `-player_offset` atomically during a physics step, keeping 32-bit float precision sub-millimeter over infinite distances.

## Alternatives Considered
1. **Double-Precision Godot Build (`REAL_T_IS_DOUBLE`):** Requires custom-compiling Godot engine and all 5 platform export templates from source. Rejected in favor of standard Godot 4.7.2 templates + floating-origin rebasing.
2. **Pre-Baked Static Tracks Only:** Violates endless procedural rally requirement. Rejected.

## Consequences
- **Positive:** Infinite travel without jitter or memory growth; deterministic seeds enable shareable daily challenges and reproducible tests.
- **Trade-offs / Risks:** Every world-space system (tyre decals, particles, AI waypoints, replay buffers) must register with `WorldOriginController` to receive origin-shift offsets cleanly.
- **Verification Criteria:** 50 km simulated endless soak test passes with flat RAM usage, zero seam cracks, and deterministic seed parity in Stage 02.
