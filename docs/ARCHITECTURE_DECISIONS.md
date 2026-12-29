# Architecture Decisions (ADR) — Urban Cities Reconstruction

## ADR-001: Flat Urban Foundation Corridors in `TerrainChunkBuilder`
- **Decision:** For `NEW_YORK_CITY`, `DESERT_CITY`, and `RUSSIAN_CITY`, flatten terrain elevation relief inside `|lat| <= 96 m` to a clean engineered urban grade (`y = -0.18 m` roadbed, raised sidewalk apron at `|lat| >= half_w + 0.6 m`), preventing rural gullies, hillsides, and ridges from cutting through buildings. Outside `|lat| > 96 m`, Desert City gently transitions to sweeping desert dunes while NYC/Russian City stay low urban ground planes.
- **Rationale:** Directly eliminates the root cause of `CITY-001` (floating buildings) and ensures realistic city blocks extending beyond the track.

## ADR-002: 5-Point Footprint Seating + Foundation Plinths + Solid Colliders
- **Decision:** In `TrackLandmarkLibrary.spawn_landmarks_for_stage()`, sample terrain height across the building footprint (center + 4 corners), seat at `min_y - 0.35 m`, add a dark concrete subterranean foundation plinth extending `-6.0 m` below origin on urban buildings, and attach an AABB-fitted `StaticBody3D` + `BoxShape3D` collision body so cars cannot pass through solid structures.
- **Rationale:** Guarantees zero floating geometry even on curved/sloped road transitions and solid physical blocking at any speed or angle (`CITY-001`, `CITY-006`).

## ADR-003: Strict `is_city` Exclusion Gate in `PropScatterGenerator`
- **Decision:** When `biome_id` is `NEW_YORK_CITY`, `DESERT_CITY`, or `RUSSIAN_CITY`, suppress all rural scatter (`trees`, `rocks`, `cliffs`, `shrubs`, `pebbles`, `debris`, `ferns`, `bollards`, stone arches). Keep outer-corner safety barriers (`guardrail_transforms`) and chevrons only.
- **Rationale:** Immediately eliminates pine trees, driftwood logs, dark boulders, and white rally bollards inside all 3 cities (`CITY-002`).

## ADR-004: Zero-Aliasing Procedural Urban PBR & Curtain-Wall Glass Materials
- **Decision:** In `PbrMaterialFactory`, skip raw rocky `gravel` normal/ORM maps on urban building walls/glass/windows. Generate crisp, mipmapped, anisotropic procedural `ImageTexture` maps for Manhattan curtain-wall glass grids, warm brownstone/brick, Desert City sandstone/solar glass, and Russian City neoclassical stucco/crimson brick/gilded domes.
- **Rationale:** Completely eliminates the speckled stipple/Moiré aliasing observed on Russian Sister Towers and NYC skyscrapers (`CITY-004`).

## ADR-005: Multi-Row Expansive Urban Districts & Regional Urban Trees
- **Decision:** Populate all 3 cities in 3 deterministic depth tiers beyond the road:
  1. Avenue Frontage (`|lat| = 24–30 m`): architectural facades, storefronts, raised curbs, sidewalks, streetlamps, bollards, benches, crosswalks.
  2. Mid-District (`|lat| = 48–62 m`): secondary towers, blocks, and urban plazas.
  3. Skyline Backdrop (`|lat| = 80–102 m`): tall iconic landmark silhouettes for deep city vistas extending far past the track.
  Replace conifer pines with city-authentic procedural/instanced foliage (plane/maple street trees in NYC, date palms in Desert City, snowy birch/spruce avenue trees in Russian City).

## ADR-006: Multi-Lap Urban Racing Circuits (`default_laps = 3`)
- **Decision:** Add `@export var default_laps: int = 1` on `TrackConfig`, set `default_laps = 3` on `new_york_city_gp`, `desert_city_mirage`, and `russian_city_winter_gp`, and wire `StageLaunchConfig.target_laps` into `rally_stage.gd` so urban races run true 3-lap closed-loop circuits with checkpoint & lap validation.
