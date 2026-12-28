# Project Rules — Ultimate Rally: Infinite Horizons

Rally-game-specific architecture, visual, physics, and product requirements.

## 1. Authoritative Product Scope (Non-Negotiable)
Do not reduce the project to a demo, prototype, or visual showcase. The full product encompasses:
1. Landscape-first, expansive gameplay across Android, iOS, Windows, Linux, and macOS.
2. Realistic rally vehicle physics (suspension, tyre slip/Pacejka dynamics, drivetrain, collisions, surface interactions).
3. Photogrammetry-based environments with license-verified PBR assets and LOD chains.
4. High-detail vehicles with steering, suspension, wheel, and damage animations.
5. HDRI lighting, physically based rendering (PBR), shadows, and tiered post-processing.
6. Volumetric smoke, dust, gravel, and surface-reactive particle effects.
7. Realistic tyre marks, drifting, and surface interactions (tarmac, gravel, mud, snow, wet).
8. Procedurally generated endless rally environments with deterministic seeds and terrain streaming.
9. Dynamic weather and day-night cycle affecting lighting, visibility, shaders, and tyre grip.
10. Advanced AI opponents (navigation, difficulty adaptation, overtaking, hazard avoidance).
11. Multiple racing modes (Endless, Time Trial, Stage Rally, Career/Championship) and progression.
12. Vehicle damage (visual & mechanical), customization, and mechanical tuning.
13. Realistic layered engine/surface/environment spatial audio and procedural co-driver pace notes.
14. Cinematic cameras (cockpit, hood, bumper, chase, replay/drone) and visual effects.
15. Cross-platform input abstraction (gamepad, keyboard, touch/tilt) and tiered graphics optimization.
16. Persistent, versioned, integrity-checked save and progression systems.
17. Multiplayer racing, leaderboards, and cross-platform online compatibility (`STAGE R12`).
18. Production-ready, tested, reproducible multi-platform application builds.

## 2. Visual Realism Adaptation
- Apply photorealistic rendering principles (physically based roughness/metalness, micro-surface normal detail, ACES tonemapping, HDRI IBL, grounded contact shadows, atmospheric depth) natively in the selected 3D engine (Godot 4.7.2 Forward+ / Mobile Vulkan).
- Do not force Three.js-specific implementations into native engines; adapt the visual techniques idiomatically.

## 3. Landscape-First & Cross-Platform Discipline
- Lock default orientation to landscape on mobile targets; support ultrawide and standard desktop aspect ratios cleanly.
- Maintain separate graphics quality tiers (`Low`, `Medium`, `High`, `Ultra`) with measurable FPS and memory targets per tier.
- Keep core physics fixed-timestep (`120 Hz` deterministic) and decoupled from variable render framerate.

## 4. Mandatory Quality Thresholds (Revised R00–R15)
- **Physics:** Zero falling through terrain, zero persistent ground penetration, reliable spawn and below-terrain recovery.
- **Graphics:** No primitive placeholder vehicles, no missing textures, realistic PBR material response and shadow fidelity.
- **Environment:** Continuous terrain, accurate road-to-terrain alignment, zero visible chunk gaps or floating props.
- **Camera:** Stable landscape chase framing, clear sightlines of upcoming corners, zero terrain clipping.
- **Performance:** Target 30 FPS on minimum mobile, 60 FPS on capable mobile, 60+ FPS on desktop, and zero sustained memory growth during endurance runs.

## 5. `AAA_OVERHAUL_R00_R16` Mandatory Quality Gates
- **Data-Driven Track Gate (`STAGE R01`):** Every championship event must carry a unique `event_id`, `track_id`, `seed`, `biome`, `weather`, `lighting`, `length_m`, `ai_skill`, `rewards`, `recommended_vehicle`, and `preview_path`. Launching any event must lock the stage to its configured biome and surface physics.
- **Comparative Visual Proof Gate (`R01.3.3`, `R10.3.3`):** Capture and inspect actual rendered screenshots of all 4 original tracks (then all 10 tracks); tracks must be immediately distinguishable in biome, surface, sky/lighting, vegetation, and weather.
- **Championship UI Gate (`R12.1`):** Event cards must use real captured track preview images (never generic placeholders) and eliminate excessive empty space across landscape aspect ratios.
- **10 Mandatory Realism Techniques Gate:** Photogrammetry, high-poly vehicles, ridged noise & geological erosion, HDRI lighting, cascaded shadow maps, edge wear/dirt/rust, volumetric smoke, skid decals, instanced particles, and speed-sensitive motion blur + filmic colour grading must each have verified code + visual evidence before `STAGE R16` sign-off.
