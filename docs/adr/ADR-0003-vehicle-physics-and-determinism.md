# ADR-0003: Deterministic Rally Vehicle Physics Architecture

- **Status:** Accepted
- **Date:** 2026-12-27
- **Stage / Subphase:** `STAGE 00 / 00.2.1`
- **Owner:** `AGENT 02: ARCHITECT`, `AGENT 04: PHYSICS ENGINEER`
- **Reviewers:** `AGENT 11: QA ENGINEER`, `AGENT 15: INDEPENDENT REVIEWER`

## Context
Realistic rally driving demands controllable high-slip-angle drifting on loose surfaces (gravel, mud, snow), tarmac grip, weight transfer under trail-braking, long-travel rally suspension absorbing jumps/crests, AWD/RWD/FWD differentials, and deterministic repeatability for AI, ghosts, and automated tests. Godot's built-in `VehicleBody3D` is known for jittery high-speed suspension, opaque tyre curves, and poor loose-surface drift feel.

## Decision
1. **Custom Raycast-Suspension RigidBody3D Vehicle Model:**
   - Chassis is a `RigidBody3D` with realistic mass, center-of-mass offset, and inertia tensor.
   - Each of the 4 wheels runs a dedicated spring-damper suspension raycast/shapecast with anti-roll bar coupling, bump stops, and droop limits.
2. **Fixed Timestep & Determinism:**
   - Physics ticks at **`120 Hz`** (`physics/common/physics_ticks_per_second = 120`, max substeps capped) for crisp suspension damping and slip integration independent of render FPS.
   - All vehicle parameters live in typed `VehicleConfig` resources (`Resource` subclasses) so tuning garage changes directly drive simulation.
3. **Slip-Based Multi-Surface Tyre Model:**
   - Simplified Pacejka Magic Formula / brush-model lateral + longitudinal force curves with combined-slip friction circle clamping.
   - Surface physics table (`SurfaceProfile`: `TARMAC`, `GRAVEL`, `MUD`, `SNOW`, `ICE`, `WET_TARMAC`, `WET_GRAVEL`) modulates peak grip, slip-angle falloff, rolling resistance, and drag.
4. **Drivetrain & Assists:**
   - Engine torque curve (RPM lookup), clutch, sequential/manual/auto gearbox with gear ratios + final drive, and configurable front/center/rear differential lock bias (AWD, RWD, FWD).
   - Optional toggleable assists (ABS, TCS, countersteer stability) that never cheat physics limits.
5. **AI & Player Parity:** AI opponents drive the exact same vehicle physics controller via `InputState`.

## Alternatives Considered
1. **Godot Built-in `VehicleBody3D`:** Insufficient control over slip-angle curves, gravel/snow transitions, and differential lock behavior. Rejected.
2. **Pure Arcade Kinematic Car:** Violates authoritative product specification ("Realistic rally vehicle physics"). Rejected.

## Consequences
- **Positive:** Authentic rally handling, full tunability, clean telemetry for audio/VFX/animations, and deterministic headless unit testing.
- **Trade-offs / Risks:** Requires disciplined tuning and stability clamping (e.g., low-speed lateral damping to prevent micro-oscillation at rest).
- **Verification Criteria:** Headless deterministic tests (0–100 km/h, braking distance, steady-state skidpad, jump landing recovery, zero-NaN soak) pass in Stage 01.
