# Core Module Architecture & Interface Contracts

Authoritative directory layout and strictly typed inter-module contracts for **Ultimate Rally: Infinite Horizons**.

## 1. Repository & Godot Project Layout

```text
H:\rally\
├── .agents/                    # Antigravity rules, 15 agents, 25 skills, 17 workflows, templates
├── containers/                 # Podman Containerfiles (android-builder, linux-runner, asset-tools)
├── docs/
│   ├── adr/                    # Architecture Decision Records (ADR-0001+)
│   ├── architecture/           # Module contracts & system diagrams
│   ├── audit/                  # Verified baseline audits
│   ├── benchmarks/             # Performance profiling reports
│   └── SUBPHASE_TRACKER.md     # Auto-generated from state/progress.json
├── game/                       # Godot 4.7.2 project root (project.godot)
│   ├── assets/                 # 3D models, PBR textures, HDRIs, audio, fonts + LICENSES.json
│   ├── scenes/                 # Reusable .tscn scenes (vehicles, tracks, UI, VFX)
│   ├── src/
│   │   ├── core/               # Shared contracts, event bus, config resources, floating origin
│   │   ├── input/              # Unified cross-platform InputState & remapping
│   │   ├── physics/            # Custom 120Hz rally vehicle physics, suspension, tyres, surfaces
│   │   ├── world/              # Procedural spline, terrain carving, biomes, chunk streaming
│   │   ├── rendering/          # HDRI, weather, day-night, quality tiers, VFX/skid decals
│   │   ├── vehicles/           # Rig animation, damage model, customization & tuning
│   │   ├── ai/                 # Racing AI opponents & co-driver pace-note generator
│   │   ├── audio/              # Spatial audio, layered engine/surface SFX, co-driver speech
│   │   ├── cameras/            # Chase, hood, bumper, cockpit, replay/drone cameras
│   │   ├── gameplay/           # Race state machine, modes, career, save/load manager
│   │   └── ui/                 # Landscape-first HUD, menus, accessibility, touch controls
│   └── tests/                  # Automated headless unit, integration, and soak test suites
├── scripts/                    # Host/Podman CLI helpers (sync_tracker.py, run_tests.py, export.py)
└── state/
    └── progress.json           # Machine-readable single source of truth
```

## 2. Dependency Direction Rules (Zero Circular Dependencies)

```text
core (contracts, enums, data resources — zero upward dependencies)
 ├── input        -> depends on: core
 ├── physics      -> depends on: core
 ├── world        -> depends on: core
 ├── rendering    -> depends on: core, world
 ├── vehicles     -> depends on: core, physics
 ├── ai           -> depends on: core, world, physics (read-only telemetry)
 ├── audio        -> depends on: core (subscribes to telemetry & pace-note events)
 ├── cameras      -> depends on: core (reads vehicle telemetry & input)
 ├── gameplay     -> depends on: core, world, physics, ai, vehicles
 └── ui           -> depends on: core, input, gameplay (read-only state/signals)
```

## 3. Core Typed Data Contracts (`game/src/core/contracts/`)

All cross-module communication uses typed `Resource` or `RefCounted` value objects (no untyped `Dictionary` blobs across module boundaries):

1. **`InputState`** (`input` -> `physics`, `cameras`, `ui`):
   - `steer: float` (`-1.0 .. 1.0`), `throttle: float` (`0.0 .. 1.0`), `brake: float` (`0.0 .. 1.0`), `handbrake: float` (`0.0 .. 1.0`), `clutch: float` (`0.0 .. 1.0`), `shift_up: bool`, `shift_down: bool`, `camera_cycle: bool`, `reset_vehicle: bool`, `pause: bool`.
2. **`SurfaceSample`** (`world` -> `physics`, `rendering`, `audio`):
   - `surface_type: SurfaceType` (`TARMAC`, `GRAVEL`, `MUD`, `SNOW`, `ICE`, `GRASS`), `wetness: float` (`0.0 .. 1.0`), `roughness_bump: float`, `grip_multiplier: float`, `rolling_resistance: float`.
3. **`VehicleTelemetry`** (`physics` -> `vehicles`, `audio`, `rendering`, `cameras`, `ui`, `ai`):
   - `speed_mps: float`, `rpm: float`, `gear: int`, `boost_bar: float`, `throttle_load: float`, `slip_angle_rad: float`, `wheel_states: Array[WheelTelemetry]` (compression, slip_ratio, slip_angle, grounded, contact_point, surface_type, angular_vel), `is_airborne: bool`, `impact_impulse: float`.
4. **`SplineSample`** (`world` -> `ai`, `gameplay`, `rendering`):
   - `distance_m: float`, `position: Vector3`, `forward: Vector3`, `right: Vector3`, `up: Vector3`, `curvature: float`, `grade_rad: float`, `camber_rad: float`, `road_half_width: float`, `biome_id: int`, `surface_type: SurfaceType`.
5. **`PaceNoteEvent`** (`ai` -> `audio`, `ui`):
   - `distance_ahead_m: float`, `direction: int` (`-1` Left, `0` Straight/Crest, `+1` Right), `severity: int` (`1..6` + Hairpin/Square), `modifier: StringName` (`crest`, `jump`, `tightens`, `opens`, `caution`, `surface_change`), `priority: int`.
6. **`DamageState`** (`vehicles`/`physics` -> `ui`, `gameplay`, `audio`):
   - Per-zone health floats (`0.0 .. 1.0`): `engine`, `transmission`, `suspension_fl/fr/rl/rr`, `tyre_fl/fr/rl/rr`, `body_front/rear/left/right`, `headlights`.
7. **`OriginShiftEvent`** (`core/WorldOriginController` -> `world`, `physics`, `rendering`, `ai`, `cameras`):
   - Signal `origin_shifted(offset: Vector3)` fired atomically during `_physics_process` when player exceeds `500 m` from origin.
