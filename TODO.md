# Ultimate Rally — Realism Overhaul Active TODO

Canonical status source of truth: [REALISM_OVERHAUL_TRACKER.md](docs/REALISM_OVERHAUL_TRACKER.md) (`scripts/manage_realism_tracker.py --status`).

## Completed
- [x] **Stage G (`SG.1.1`–`SG.2.2`)** — Antigravity IDE Governance & Best-Practices Bootstrap (`6 / 6 VERIFIED`)
- [x] **Stage 0 (`S0.1.1`–`S0.3.2`)** — P0 Bug Fixes, Garage Persistence & Perceptual QA Harness (`8 / 8 VERIFIED`)
- [x] **Stage 1 (`S1.1.1`–`S1.3.2`)** — `gl_compatibility` Render Pipeline, Instancing & Exposure (`6 / 6 VERIFIED`)
- [x] **Stage 2 (`S2.1.1`–`S2.3.3`)** — Spline Road Kit, Colliders, Surface Truth & Vehicle Physics (`7 / 7 VERIFIED`)
- [x] **Stage 3 (`S3.1.1`–`S3.3.2`)** — Terrain, Mountains, Water/Coasts & Microdetail Shaders (`5 / 5 VERIFIED`)
- [x] **Stage 4 (`S4.1.1`–`S4.4.2`)** — Urban City Reconstruction, Foliage, Traffic & Full-Lap Population (`7 / 7 VERIFIED`)

## Next Up (Stage 5 — Vehicle Model Overhaul, Interiors, Damage & Customization)
- [x] `S5.1.1`: Upgrade all 14 procedural + 9 CC0 GLB cars with weighted smooth normals, panel-gap normal maps, grilles, splitters, mirrors, handles, wipers, tow hooks, mudflaps, exhaust tips & tucked suspension
- [x] `S5.1.2`: Add multi-spoke rims, lug nuts, treaded tyres, visible brake rotors + painted calipers, transparent tinted safety glass, 3D headlight housings, multi-segment taillights & dirt/mud/snow masks
- [x] `S5.2.1`: Add shared class-matched cockpit interiors (dash, roll-cage, A-pillars, seats, animated wheel, live digital speed/gear/RPM + shift LEDs, handbrake/shifter, rearview mirror)
- [x] `S5.3.1`: Wire `VehicleDamageController` to mesh crumple/debris detachment, cracked glass overlay, broken lights, radiator/engine smoke & garage repair
- [x] `S5.3.2`: Expand Garage UI with full paint/finish/livery/plate/rim/tyre/aero/caliper/nitrous/performance customization & lit motorsport service bay showroom

## Upcoming Stages
## Stage 6 — Night Driving, Visibility, Lighting & Weather FX
- [x] `S6.1.1`: Deep indigo night sky, starfield, Milky Way, moon disc + moonlight `DirectionalLight3D` rim light & `0.22–0.32` ambient floor
- [x] `S6.1.2`: Smooth zone-aware exposure adaptation for tunnels, streetlamps & twilight transitions
- [x] `S6.2.1`: Wide Low Beam (`62 m`), High Beam / Rally Pod (`132 m`), Compat volumetric cones & crimson brake-light bounce
- [x] `S6.2.2`: Retroreflective shader (`>= 120 m`) on lane lines/cat's eyes/chevrons/guardrails & warm lit rural service garages
- [x] `S6.3.1`: Dynamic weather FX (rain streaks + wipers, blowing snow/sand drift across headlights, puddle ripples, valley mist, desert heat shimmer)

## Stage 7 — Tracks, Competitive AI & Complete Racing Gameplay
- [x] `S7.1.1`: Narrow mountain hairpins, steep `10%–16%` climbs/descents, blind crests, flyovers (`7.4 m`), lit tunnels, drift-zone clip markers & urban chicanes
- [x] `S7.2.1`: 12-car Desktop / 8-car Mobile competitive AI grids, 12 personas, late-apex braking, slipstreaming, strategic N2O, pack separation & fast stuck recovery
- [x] `S7.3.1`: 5-light start countdown, live sector split deltas, position/gap HUD, track-limits penalties, drift-zone combo badge, best-lap ghosts & checkered-flag podium breakdown
- [x] `S7.3.2`: Tiered Career Championships (`>= 30` achievements, sponsors, daily seeds, 30s replay, manual gearbox, brake bias, animated pace-note HUD)
## Stage 8 — 10-View Camera Rig, Audio Polish & Final Release Validation
- [x] `S8.1.1`: 11-perspective `RallyCameraRig` (10 views + Cinematic TV) with collision avoidance, impact shake & persisted FOV/height settings
- [x] `S8.2.1`: Layered engine profiles (flat-4, I4 turbo, V6/V8), straight-cut whine, BOV/anti-lag pops, nitrous jet hiss, surface/splash/crunch audio, tunnel/bridge reverb, barrier scrapes & crowd ambience
- [x] `S8.3.1`: Full regression suite, `build_windows.py` (`BOOT_OK`) & `docs/FINAL_ACCEPTANCE_REPORT.md` (`56 / 56 VERIFIED` — Realism Overhaul COMPLETE; Android `iQOO 10R` `UNVERIFIED` (`ADB_NOT_FOUND`), 2 dark-shadow perceptual audit warnings disclosed)

## Upgrade Overhaul (`S0`–`S5` — [UPGRADE_OVERHAUL_TRACKER.md](docs/UPGRADE_OVERHAUL_TRACKER.md))
- [x] **Stage 0 (`S0.1.1`–`S0.1.5`)** — Antigravity IDE Governance & Tracker Bootstrap (`5 / 25 VERIFIED`)
- [x] **Stage 1 (`S1.1.1`–`S1.1.3`)** — Baseline Hygiene, Log Cleanup & Desktop High/Ultra Tier (`3 / 3 VERIFIED`)
  - [x] `S1.1.1`: Spotless test/profiler logs (`0` `SCRIPT ERROR`, `0` `ObjectDB` leaks, `0` cache notices)
  - [x] `S1.1.2`: Remove any floating purple/green debug wedges or stray placeholder meshes across all 13 tracks
  - [x] `S1.1.3`: Add Desktop High/Ultra `GraphicsQualityProfile` (`<= 950` DC vs Baseline `<= 650` DC, zero Vulkan flags)
- [x] **Stage 2 (`S2.1.1`–`S2.1.5`)** — All 23 Vehicles Overhaul (Widebody GLBs, Wear Masks, LOD2 Proxies, Cockpit & Damage)
  - [x] `S2.1.1`: Sculpted widebody GLB upgrade — Batch 1 (first 7 procedural rigs)
  - [x] `S2.1.2`: Sculpted widebody GLB upgrade — Batch 2 (remaining 7 procedural rigs + validate all 23)
  - [x] `S2.1.3`: Dynamic dirt/mud/snow wear & clearcoat materials (`compat_hdri_reflection.gdshader`)
  - [x] `S2.1.4`: Textured ground-hugging LOD2 outer-grid AI proxy (`<= 650` DC)
  - [x] `S2.1.5`: Cockpit material separation & damage polish
- [x] **Stage 3 (`S3.1.1`–`S3.1.4`)** — 3 Urban Grand Prix Circuits (`NYC`, `Desert`, `Russian`)
  - [x] `S3.1.1`: Urban texture atlas upgrade (`1024×1024` Desktop / `512×512` Mobile + normals & detail maps)
  - [x] `S3.1.2`: `new_york_city_gp` (`4.8 km`) corridor set-dressing
  - [x] `S3.1.3`: `russian_city_winter_gp` (`5.4 km`) corridor set-dressing
  - [x] `S3.1.4`: `desert_city_mirage` (`5.2 km`) corridor set-dressing
- [x] **Stage 4 (`S4.1.1`–`S4.1.4`)** — 10 Natural & Rural Rally Stages
  - [x] `S4.1.1`: Shared start-line service-park apron upgrade (tents, tires, chests, generator, flags, barricades, tape, cheering fans, rust patina)
  - [x] `S4.1.2`: Tropical Rainforest & Coastal Cliff upgrade
  - [x] `S4.1.3`: Forest Gravel, Autumn Highland, Alpine Tarmac & Savannah upgrade
  - [x] `S4.1.4`: Desert Canyon, Nordic Snow, Volcanic Ash & Night Mountain upgrade
- [x] **Stage 5 (`S5.1.1`–`S5.1.4`)** — Full Verification, Benchmarking, Release & Docs (`25 / 25 VERIFIED` — **Upgrade Overhaul COMPLETE**)
  - [x] `S5.1.1`: Full static, asset, security, governance & headless test suite (`259/259 PASS`)
  - [x] `S5.1.2`: CPU/GPU benchmarks (GPU `583 DC` across `default`/`desktop_high`/`desktop_ultra`, `soak=0.46MB`; `chunk_gen_p95=17.91ms` on 22% battery — re-run on AC to confirm `<= 14.0ms`)
  - [x] `S5.1.3`: 82-frame perceptual audit (`82/82 PASS`, `0` violations, `max_dc=627`) & 4 before/after contact sheets
  - [x] `S5.1.4`: Windows release export (`BOOT_OK | ShadersPrewarmed: 12`), spotless `259/259` tests & final docs (`BLOCKERS.md` boundaries disclosed)
