# Ultimate Rally: Infinite Horizons — Subphase Tracker

> **Auto-generated from `state/progress.json` via `python scripts/sync_tracker.py`. Do not edit manually.**

- **Last Updated:** `2026-12-28T16:13:41+05:30`
- **Active Subphase:** `R16.3.3`
- **Overall Progress:** `153 / 153` subphases completed/approved (`153` approved, `0` awaiting approval, `0` in progress, `0` blocked, `0` remaining)

## Status Summary

| Status | Count |
|---|---:|
| `APPROVED` | 153 |
| `COMPLETED` | 0 |
| `IN_PROGRESS` | 0 |
| `REOPENED` | 0 |
| `NOT_STARTED` | 0 |

## Complete Subphase Roadmap

### STAGE R00 — PROJECT AUDIT AND BASELINE

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R00.1.1` | Audit architecture and dependencies | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | — |
| `R00.1.2` | Audit assets, rendering, and graphics | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R00.1.1 |
| `R00.1.3` | Audit gameplay, physics, and track selection | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R00.1.2 |
| `R00.2.1` | Compare current visuals with expectations | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R00.1.3 |
| `R00.2.2` | Identify root causes and missing features | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R00.2.1 |
| `R00.2.3` | Create prioritized remediation backlog | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R00.2.2 |
| `R00.3.1` | Update agents, skills, and workflows | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R00.2.3 |
| `R00.3.2` | Update engineering contracts and quality gates | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R00.3.1 |
| `R00.3.3` | Update persistent progress and budgets | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R00.3.2 |

### STAGE R01 — TRACK SELECTION AND CONFIGURATION

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R01.1.1` | Audit event selection and stage loading | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R00.3.3 |
| `R01.1.2` | Implement data-driven track configurations | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R01.1.1 |
| `R01.1.3` | Fix event-to-track mapping | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R01.1.2 |
| `R01.2.1` | Implement biome-specific terrain generation | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R01.1.3 |
| `R01.2.2` | Implement unique road and surface profiles | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R01.2.1 |
| `R01.2.3` | Implement weather and lighting profiles | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R01.2.2 |
| `R01.3.1` | Validate all four original tracks | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R01.2.3 |
| `R01.3.2` | Verify event-specific physics and gameplay | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R01.3.1 |
| `R01.3.3` | Capture comparative track screenshots | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R01.3.2 |

### STAGE R02 — VEHICLE VISUAL RECONSTRUCTION

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R02.1.1` | Select detailed licensed vehicle assets | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R01.3.3 |
| `R02.1.2` | Implement realistic body and panel geometry | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R02.1.1 |
| `R02.1.3` | Implement wheels, suspension, and mechanical detail | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R02.1.2 |
| `R02.2.1` | Implement automotive PBR materials | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R02.1.3 |
| `R02.2.2` | Implement glass, rubber, metal, and clear coat | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R02.2.1 |
| `R02.2.3` | Implement wear, dirt, rust, and paint damage | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R02.2.2 |
| `R02.3.1` | Integrate vehicle models with physics | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R02.2.3 |
| `R02.3.2` | Implement vehicle LOD | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R02.3.1 |
| `R02.3.3` | Validate vehicle visual quality and performance | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R02.3.2 |

### STAGE R03 — PHOTOGRAMMETRY AND MATERIALS

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R03.1.1` | Acquire licensed photogrammetry assets | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R02.3.3 |
| `R03.1.2` | Implement import and optimization | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R03.1.1 |
| `R03.1.3` | Validate asset scale and compatibility | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R03.1.2 |
| `R03.2.1` | Implement gravel, dirt, and rock | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R03.1.3 |
| `R03.2.2` | Implement asphalt, sand, snow, and mud | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R03.2.1 |
| `R03.2.3` | Implement texture blending and variation | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R03.2.2 |
| `R03.3.1` | Implement normal and roughness detail | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R03.2.3 |
| `R03.3.2` | Implement displacement and surface wear | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R03.3.1 |
| `R03.3.3` | Validate material realism | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R03.3.2 |

### STAGE R04 — TERRAIN AND ROAD RECONSTRUCTION

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R04.1.1` | Implement ridged noise | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R03.3.3 |
| `R04.1.2` | Implement erosion and gullies | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R04.1.1 |
| `R04.1.3` | Implement geological formations | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R04.1.2 |
| `R04.2.1` | Implement realistic road profiles | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R04.1.3 |
| `R04.2.2` | Implement banking, shoulders, and ruts | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R04.2.1 |
| `R04.2.3` | Implement road-terrain blending | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R04.2.2 |
| `R04.3.1` | Validate terrain continuity | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R04.2.3 |
| `R04.3.2` | Validate collision alignment | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R04.3.1 |
| `R04.3.3` | Validate terrain microdetails | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R04.3.2 |

### STAGE R05 — ENVIRONMENT AND BIOME DETAILING

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R05.1.1` | Implement biome-specific vegetation | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R04.3.3 |
| `R05.1.2` | Implement natural distribution | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R05.1.1 |
| `R05.1.3` | Implement vegetation LOD and animation | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R05.1.2 |
| `R05.2.1` | Implement rocks and roadside props | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R05.1.3 |
| `R05.2.2` | Implement bridges, tunnels, and barriers | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R05.2.1 |
| `R05.2.3` | Implement environmental microdetails | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R05.2.2 |
| `R05.3.1` | Validate biome identity | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R05.2.3 |
| `R05.3.2` | Validate object scale and placement | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R05.3.1 |
| `R05.3.3` | Validate environmental performance | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R05.3.2 |

### STAGE R06 — LIGHTING AND ATMOSPHERE

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R06.1.1` | Implement realistic HDRI skies | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R05.3.3 |
| `R06.1.2` | Match sunlight to sky | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R06.1.1 |
| `R06.1.3` | Calibrate exposure and colour temperature | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R06.1.2 |
| `R06.2.1` | Implement directional shadows | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R06.1.3 |
| `R06.2.2` | Implement contact shadows | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R06.2.1 |
| `R06.2.3` | Optimize shadow quality | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R06.2.2 |
| `R06.3.1` | Implement atmospheric scattering | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R06.2.3 |
| `R06.3.2` | Implement clouds and distance haze | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R06.3.1 |
| `R06.3.3` | Validate day-night lighting | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R06.3.2 |

### STAGE R07 — VEHICLE PHYSICS AND ANIMATION

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R07.1.1` | Validate drivetrain and steering | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R06.3.3 |
| `R07.1.2` | Validate suspension and tyre grip | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R07.1.1 |
| `R07.1.3` | Validate surface-dependent handling | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R07.1.2 |
| `R07.2.1` | Implement wheel and steering animations | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R07.1.3 |
| `R07.2.2` | Implement suspension and body movement | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R07.2.1 |
| `R07.2.3` | Implement driver and mechanical animations | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R07.2.2 |
| `R07.3.1` | Validate vehicle-ground interaction | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R07.2.3 |
| `R07.3.2` | Validate drifting and collisions | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R07.3.1 |
| `R07.3.3` | Validate animation synchronization | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R07.3.2 |

### STAGE R08 — PARTICLES AND SURFACE EFFECTS

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R08.1.1` | Implement skid decals | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R07.3.3 |
| `R08.1.2` | Implement gravel and soil particles | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R08.1.1 |
| `R08.1.3` | Implement dust and mud effects | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R08.1.2 |
| `R08.2.1` | Implement volumetric smoke | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R08.1.3 |
| `R08.2.2` | Implement wind interaction | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R08.2.1 |
| `R08.2.3` | Implement weather particles | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R08.2.2 |
| `R08.3.1` | Implement GPU instancing | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R08.2.3 |
| `R08.3.2` | Implement particle LOD | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R08.3.1 |
| `R08.3.3` | Validate visual effects performance | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R08.3.2 |

### STAGE R09 — CINEMATIC RENDERING AND CAMERA

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R09.1.1` | Improve chase camera | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R08.3.3 |
| `R09.1.2` | Implement cockpit and cinematic cameras | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R09.1.1 |
| `R09.1.3` | Implement camera collision avoidance | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R09.1.2 |
| `R09.2.1` | Implement motion blur | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R09.1.3 |
| `R09.2.2` | Implement filmic colour grading | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R09.2.1 |
| `R09.2.3` | Implement anti-aliasing and tone mapping | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R09.2.2 |
| `R09.3.1` | Compare before-and-after screenshots | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R09.2.3 |
| `R09.3.2` | Validate camera stability | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R09.3.1 |
| `R09.3.3` | Validate visual quality across devices | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R09.3.2 |

### STAGE R10 — ADDITIONAL TRACKS

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R10.1.1` | Implement Volcanic Ash Rally | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R09.3.3 |
| `R10.1.2` | Implement Tropical Rainforest Rally | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R10.1.1 |
| `R10.1.3` | Implement Coastal Cliff Rally | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R10.1.2 |
| `R10.2.1` | Implement Autumn Highland Rally | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R10.1.3 |
| `R10.2.2` | Implement Night Mountain Rally | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R10.2.1 |
| `R10.2.3` | Implement Savannah Dirt Rally | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R10.2.2 |
| `R10.3.1` | Integrate tracks with championship selection | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R10.2.3 |
| `R10.3.2` | Implement track-specific physics and weather | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R10.3.1 |
| `R10.3.3` | Validate all ten tracks | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R10.3.2 |

### STAGE R11 — GAMEPLAY AND RACING AI

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R11.1.1` | Implement AI navigation | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R10.3.3 |
| `R11.1.2` | Implement overtaking and defensive driving | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R11.1.1 |
| `R11.1.3` | Implement adaptive difficulty | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R11.1.2 |
| `R11.2.1` | Improve Endless Rally | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R11.1.3 |
| `R11.2.2` | Implement Time Trial and Drift | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R11.2.1 |
| `R11.2.3` | Implement Career and Championship progression | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R11.2.2 |
| `R11.3.1` | Implement garage and customization | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R11.2.3 |
| `R11.3.2` | Implement upgrades and rewards | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R11.3.1 |
| `R11.3.3` | Validate save/load and progression | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R11.3.2 |

### STAGE R12 — UI/UX AND AUDIO

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R12.1.1` | Redesign event cards | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R11.3.3 |
| `R12.1.2` | Add real track previews | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R12.1.1 |
| `R12.1.3` | Add event information and progress | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R12.1.2 |
| `R12.2.1` | Improve speedometer and telemetry | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R12.1.3 |
| `R12.2.2` | Improve minimap and navigation | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R12.2.1 |
| `R12.2.3` | Improve responsive landscape layout | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R12.2.2 |
| `R12.3.1` | Implement realistic engine audio | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R12.2.3 |
| `R12.3.2` | Implement terrain and weather audio | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R12.3.1 |
| `R12.3.3` | Implement co-driver and spatial audio | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R12.3.2 |

### STAGE R13 — ENDLESS WORLD AND STREAMING

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R13.1.1` | Implement deterministic terrain generation | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R12.3.3 |
| `R13.1.2` | Implement endless roads | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R13.1.1 |
| `R13.1.3` | Implement biome transitions | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R13.1.2 |
| `R13.2.1` | Implement asynchronous terrain loading | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R13.1.3 |
| `R13.2.2` | Implement collision synchronization | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R13.2.1 |
| `R13.2.3` | Implement floating-origin management | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R13.2.2 |
| `R13.3.1` | Validate extended-distance driving | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R13.2.3 |
| `R13.3.2` | Validate memory cleanup | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R13.3.1 |
| `R13.3.3` | Validate world continuity | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R13.3.2 |

### STAGE R14 — PERFORMANCE OPTIMIZATION

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R14.1.1` | Profile CPU | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R13.3.3 |
| `R14.1.2` | Profile GPU | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R14.1.1 |
| `R14.1.3` | Profile memory | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R14.1.2 |
| `R14.2.1` | Optimize LOD and instancing | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R14.1.3 |
| `R14.2.2` | Optimize shaders and textures | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R14.2.1 |
| `R14.2.3` | Optimize streaming and particles | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R14.2.2 |
| `R14.3.1` | Implement mobile presets | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R14.2.3 |
| `R14.3.2` | Implement desktop presets | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R14.3.1 |
| `R14.3.3` | Validate frame pacing and performance | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R14.3.2 |

### STAGE R15 — CROSS-PLATFORM VALIDATION

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R15.1.1` | Validate Android | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R14.3.3 |
| `R15.1.2` | Validate iOS | **APPROVED** | `HIGH` | 5-12 hours | `APPROVED` | R15.1.1 |
| `R15.1.3` | Validate mobile controls and lifecycle | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R15.1.2 |
| `R15.2.1` | Validate Windows | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R15.1.3 |
| `R15.2.2` | Validate Linux | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R15.2.1 |
| `R15.2.3` | Validate macOS | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R15.2.2 |
| `R15.3.1` | Validate cross-platform input | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R15.2.3 |
| `R15.3.2` | Validate save and asset compatibility | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R15.3.1 |
| `R15.3.3` | Validate rendering consistency | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R15.3.2 |

### STAGE R16 — FINAL QA AND RELEASE

| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |
|---|---|---|---|---|---|---|
| `R16.1.1` | Validate vehicle realism | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R15.3.3 |
| `R16.1.2` | Validate environment realism | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R16.1.1 |
| `R16.1.3` | Validate lighting and visual effects | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R16.1.2 |
| `R16.2.1` | Validate physics and controls | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R16.1.3 |
| `R16.2.2` | Validate all tracks and modes | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R16.2.1 |
| `R16.2.3` | Validate extended gameplay stability | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R16.2.2 |
| `R16.3.1` | Complete automated testing | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R16.2.3 |
| `R16.3.2` | Complete licensing and security audits | **APPROVED** | `LOW` | 30-90 minutes | `APPROVED` | R16.3.1 |
| `R16.3.3` | Generate and validate release builds | **APPROVED** | `MEDIUM` | 2-5 hours | `APPROVED` | R16.3.2 |
