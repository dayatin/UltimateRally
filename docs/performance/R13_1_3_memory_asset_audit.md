# R13.1.3 — Memory & Asset Loading Audit

**Date:** 2026-12-28  
**Host:** Windows x86_64, Godot `4.7.2-stable`

## Asset Footprint Summary

- **Total files in `game/assets/`:** `85` files (`64.79 MB` on disk including `.import` metadata).
- **Measured `rally_stage.tscn` static RAM (headless):** `144.58 MB`
- **Measured `rally_stage.tscn` GPU texture VRAM (OpenGL3 `HIGH`):** `465.54 MB` (total VRAM `494.85 MB`)

## Top Disk Assets (`game/assets/`)

| File | On-Disk Size | Category |
| :--- | :---: | :--- |
| `dusk_mountain.hdr` | `6.63 MB` | 2K HDRI Sky |
| `day_clear.hdr` | `5.20 MB` | 2K HDRI Sky |
| `overcast_rain.hdr` | `4.36 MB` | 2K HDRI Sky |
| `grass_normal.png` | `2.57 MB` | Surface PBR Normal |
| `mud_normal.png` | `2.57 MB` | Surface PBR Normal |
| `gravel_normal.png` | `2.44 MB` | Surface PBR Normal |
| `tarmac_albedo.png` | `2.37 MB` | Surface PBR Albedo |
| `grass_albedo.png` | `2.23 MB` | Surface PBR Albedo |
| `mud_albedo.png` | `2.22 MB` | Surface PBR Albedo |
| `tarmac_normal.png` | `2.22 MB` | Surface PBR Normal |
| `rock_normal.png` | `2.19 MB` | Surface PBR Normal |
| `bark_normal.png` | `2.15 MB` | Bark PBR Normal |

## Root Cause of `465.54 MB` Texture VRAM

1. `PbrMaterialFactory.prewarm_all_biomes()` eagerly loads all 4 biome materials (all 8 surface PBR texture sets) on stage initialization before the player reaches later biomes.
2. All 1K PNG textures and 2K HDRIs expand to uncompressed RGBA8/RGBA16F + mipmaps in OpenGL3 Compatibility without VRAM block compression (`S3TC`/`BPTC`/`ETC2`).
3. **Actionable optimization in `R13.2.2` / `R13.2.3`:** Load only the active biome's material eagerly on start and warm upcoming biomes lazily when approaching biome transitions (`> 100 m` ahead).
