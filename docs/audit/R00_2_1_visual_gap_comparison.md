# R00.2.1 — Visual Gap Comparison: Current vs. AAA Target

- **Date:** 2026-12-28
- **Evidence Inspected:** User-uploaded live screenshots (`media_1798435604697_14b9d08c.jpg`, `media_1798436184457_3480138a.jpg`) and `docs/visual_baselines/*.png`.

## Side-by-Side Comparison Matrix

| Area | Current State (Observed in Live Screenshots) | AAA Target Expectation | Priority | Target Stage |
|---|---|---|---|---|
| Track Variety (`Career`) | All 4 events launch identical `FOREST_GRAVEL` terrain | 4 immediately distinct original tracks + 6 new biomes (10 total) | **`P0`** | `R01`, `R10` |
| Championship Cards | ~75% blank dark space, 3 short labels + button | Real track preview thumbnail, biome, surface, weather, difficulty, best time, recommended car | **`P1`** | `R12` |
| Hero Vehicle Model | Recognizable red rally car; procedural rear fascia, wing & paint read basic | High-poly beveled panels, real tyre tread/sidewall lettering, rotors/calipers, interior, panel gaps | **`P1`** | `R02` |
| Vehicle Materials & Wear | Uniform glossy red clearcoat; minimal grime/edge wear | Clearcoat + dust/mud lower panels, brake dust, edge wear/chipped paint, dynamic dirt | **`P1`** | `R02` |
| Road Texture | Visible repeating gravel pattern; uniform guardrail segmentation | Stochastic anti-tiling, close-up detail normals, loose stones, ruts, puddles, varied barriers | **`P1`** | `R03`, `R04` |
| Terrain & Distant Mountains | Rolling green hills + smooth flat-grey distant peaks | Ridged noise, erosion gullies, exposed geological rock strata, cliff faces | **`P1`** | `R04` |
| Vegetation | Uniform sparse pine trees & green mound bushes | Multi-species biome-specific trees/shrubs/dead wood with natural clustering & height variation | **`P1`** | `R05` |
| Particles & Smoke | Small boxy gravel chips & flat dark dust smudge behind rear wheels | Dense instanced stones/gravel, sunlit 3D volumetric dust/smoke plumes with wind drift | **`P1`** | `R08` |
| Skid Decals | Faint dark streaks under car | Crisp tyre-patch-aligned trails widening on slip, surface-matched, no floating | **`P2`** | `R08` |
| Lighting & Grading | Clean bright sky & readable HUD, slightly flat midtones | Richer HDRI contrast, warm-vs-cool depth, tighter contact grounding, atmospheric perspective | **`P2`** | `R06`, `R09` |
