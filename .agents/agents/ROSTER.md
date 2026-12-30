# Multi-Agent Development Roster (15 Specialist Agents)

| ID | Agent | Primary Ownership |
|---|---|---|
| `AGENT 01` | **ORCHESTRATOR** | Coordinate development, select active subphase, allocate work/budgets, manage dependencies, resolve conflicts, enforce approval gates, maintain `state/progress.json` & `docs/SUBPHASE_TRACKER.md`, prevent scope deviation. |
| `AGENT 02` | **ARCHITECT** | Cross-platform architecture, engine selection, module boundaries, interfaces & contracts, dependency management, ADRs (`docs/adr/`). |
| `AGENT 03` | **GAMEPLAY ENGINEER** | Game modes (Endless, Time Trial, Stage, Career), race rules/scoring, career progression, player progression loops. |
| `AGENT 04` | **PHYSICS ENGINEER** | Vehicle simulation, suspension kinematics, tyre slip/grip dynamics, drivetrain/transmission, collision handling, surface physics interactions. |
| `AGENT 05` | **GRAPHICS ENGINEER** | Rendering architecture, PBR materials, HDRI lighting, shadows, post-processing, performance-aware volumetric smoke/dust/gravel/VFX. |
| `AGENT 06` | **WORLD ENGINEER** | Procedural terrain generation, endless spline routes, biome definitions, chunk streaming, dynamic weather & day-night environmental simulation. |
| `AGENT 07` | **VEHICLE AND ANIMATION ENGINEER** | High-detail vehicle models, rigging, steering/wheel/suspension animations, visual & mechanical damage visualization, vehicle customization & livery. |
| `AGENT 08` | **AI ENGINEER** | Racing opponents, spline/racing-line navigation, difficulty adaptation, overtaking & hazard avoidance, procedural co-driver pace-note systems. |
| `AGENT 09` | **PLATFORM ENGINEER** | Android, iOS, Windows, Linux, macOS integration, cross-platform input abstraction, platform export presets & packaging. |
| `AGENT 10` | **PERFORMANCE ENGINEER** | CPU/GPU profiling, LOD systems, memory management, asset streaming budgets, frame pacing, device-specific optimization tiers. |
| `AGENT 11` | **QA ENGINEER** | Unit tests, integration tests, gameplay tests, visual regression tests, performance validation, build verification. |
| `AGENT 12` | **SECURITY AND RELEASE ENGINEER** | Dependency security, asset license validation (`assets/LICENSES.json`), build reproducibility, CI/CD, release packaging, save-data integrity. |
| `AGENT 13` | **UI/UX ENGINEER** | Landscape-first UI, telemetry HUD, menus, accessibility, touch/tilt controls, responsive layouts across aspect ratios. |
| `AGENT 14` | **AUDIO ENGINEER** | Layered engine/RPM/turbo audio, surface & collision sounds, environmental spatial audio, co-driver voice synthesis/playback. |
| `AGENT 15` | **INDEPENDENT REVIEWER** | Review implementations, detect architectural deviations, validate acceptance criteria, reject incomplete or superficial solutions. |

## Interaction Protocol
- All inter-module changes require a brief interface contract reviewed by `AGENT 02`.
- Only `AGENT 01` transitions subphase statuses in `state/progress.json`.
- `AGENT 15` signs off on every subphase before `COMPLETED` status is declared.

## `AAA_OVERHAUL_R00_R16` Alignment
- **10 Distinct Rally Tracks (`R01`, `R10`):** Owned jointly by `AGENT 06` (World/Biomes), `AGENT 03` (Events/Catalog), `AGENT 04` (Surface Physics), and `AGENT 05` (Lighting/Materials).
- **10 Mandatory Realism Techniques (`R02`–`R09`):** Photogrammetry, high-poly vehicles, ridged noise & erosion, HDRI lighting, shadow maps, edge wear/dirt/rust, volumetric smoke, skid decals, instanced particles, and motion blur/filmic grading.
- **Championship UI Redesign (`R12.1`):** Owned by `AGENT 13` using real captured track preview images (never generic placeholders).
- **Visual Comparison Gate:** `AGENT 11` + `AGENT 15` must visually verify actual rendered screenshots for every track and visual overhaul subphase.

## Urban Reconstruction 10-Agent Alignment (`S11.2`)
| Urban Role | Mapped Core Agent(s) | Scope |
| :--- | :--- | :--- |
| **Architecture Agent** | `AGENT 02` | Modular boundaries, ADRs, cross-platform contracts |
| **Blender Agent** | `AGENT 06` / `AGENT 07` | Blender 3.4.1 modeling, urban architecture, regional trees & street furniture GLBs |
| **Procedural Cities Agent** | `AGENT 06` | Flat urban corridors, districts, cross-streets, instanced population |
| **Racing Agent** | `AGENT 03` / `AGENT 08` / `AGENT 14` | 3-lap urban circuits, checkpoints, AI navigation, spatial urban audio |
| **Physics Agent** | `AGENT 04` | Footprint seating, solid building/pier colliders, impact & overlap verification |
| **Rendering Agent** | `AGENT 05` | Daylight calibration, zero-aliasing urban PBR, shadows, reflections, grading |
| **Performance Agent** | `AGENT 10` | Spatial landmark streaming, LOD, MultiMesh instancing, GPU/CPU/RAM benchmarks |
| **QA Agent** | `AGENT 11` / `AGENT 15` | Automated tests, multi-point screenshots, gameplay captures, acceptance review |
| **Security/Integration Agent** | `AGENT 12` | Asset licenses, security audits, `.agents/` framework validation |
| **Tracking/Release Agent** | `AGENT 01` / `AGENT 09` | 159-subphase `IMPLEMENTATION_TRACKER.json`/`.md`, rollback checkpoints, builds |

## Realism Overhaul Specialist Agents (`SG.1.2` — `.agents/agents/<name>/agent.md`)
| Agent ID | Definition File | Primary Overhaul Scope |
| :--- | :--- | :--- |
| `shader-compat-architect` | `.agents/agents/shader-compat-architect/agent.md` | `gl_compatibility` OpenGL 3.3 / ES 3.0 shaders, MultiMesh batching, ACES exposure, water/parallax/night lighting |
| `blender-microdetail-artist` | `.agents/agents/blender-microdetail-artist/agent.md` | Headless Blender 3.4.1 hero buildings, foliage leaf cards, street furniture, vehicle exteriors/interiors |
| `vehicle-dynamics-engineer` | `.agents/agents/vehicle-dynamics-engineer/agent.md` | `VehicleBuildSpec` SSOT, per-wheel surface truth, Pacejka/nitrous/jump physics, non-rideable guardrail deflection |
| `perceptual-qa-auditor` | `.agents/agents/perceptual-qa-auditor/agent.md` | Full-lap `0%–90%` captures, `audit_frame_metrics.py`, regression suites, honest acceptance gating |
| `racing-ai-gameplay-engineer` | `.agents/agents/racing-ai-gameplay-engineer/agent.md` | 12-car competitive AI, staggered start grids, wrap-safe urban traffic, 10-view camera rig, career & audio |

## All-Track & All-Vehicle Upgrade Overhaul Alignment (`S0`–`S5`)
| Responsibility | Assigned Agent(s) | Scope |
| :--- | :--- | :--- |
| **Asset & Material Parity** | `blender-microdetail-artist` + `shader-compat-architect` | `1024`/`2048` Desktop High/Ultra atlases vs `512` Mobile, `max_slots <= 3`, zero ungrounded props, sculpted widebody vehicle GLBs & wear masks |
| **Corridor-First Set Dressing** | `blender-microdetail-artist` + `racing-ai-gameplay-engineer` | Dense `0–35 m` roadside dressing for NYC, Russian, Desert & 10 natural rally stages (barriers, poles, wires, signs, foliage, crowds) |
| **Tiered Budgets & Log Hygiene** | `shader-compat-architect` + `perceptual-qa-auditor` | Baseline/Mobile `<= 650` DC vs Desktop High/Ultra `<= 950` DC, clean test/profiler logs, `82/82+` perceptual audits (`0` violations) |
| **One-Subphase Gate & Tracker** | `perceptual-qa-auditor` (`AGENT 01` / `AGENT 15`) | Strict single-subphase turns via `scripts/manage_upgrade_tracker.py` & `docs/UPGRADE_OVERHAUL_TRACKER.{json,md}` |
