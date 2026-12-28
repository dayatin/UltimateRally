# R13.4.2 — Recommended Hardware Target Validation

- **Date:** 2026-12-28
- **Host / Backend:** Windows x86_64, Godot `4.7.2-stable`, OpenGL3 Compatibility (`1280×720`), Intel Arc 130T GPU (8 GB)
- **Command:** `godot --path game --rendering-driver opengl3 --resolution 1280x720 --script ../scripts/profile_gpu.gd -- --preset=<preset>`

## Complete Preset Matrix (`R13.4.1` + `R13.4.2`)

| Preset | Resolution Scale | VRAM (`vram_mb`) | VRAM Budget | VRAM Status | Texture Mem | Buffer Mem | Static RAM | Draw Calls | Draw Call Budget |
|---|---:|---:|---:|---|---:|---:|---:|---:|---:|
| `mobile_battery` | `0.65×` | `382.73 MB` | `400 MB` | **PASS** | `362.65 MB` | `20.09 MB` | `61.78 MB` | `2,413` | `250` (deviation) |
| `low` | `0.75×` | `384.38 MB` | `600 MB` | **PASS** | `364.30 MB` | `20.09 MB` | `61.78 MB` | `2,413` | `350` (deviation) |
| `mobile_balanced` | `0.78×` | `384.91 MB` | `750 MB` | **PASS** | `364.82 MB` | `20.09 MB` | `61.78 MB` | `2,413` | `420` (deviation) |
| `medium` | `0.85×` | `396.42 MB` | `1,200 MB` | **PASS** | `376.33 MB` | `20.09 MB` | `61.78 MB` | `2,413` | `650` (deviation) |
| `high` | `1.00×` | `411.70 MB` | `2,500 MB` | **PASS** | `383.48 MB` | `28.21 MB` | `61.72 MB` | `2,413` | `1,100` (deviation) |
| `ultra` | `1.00×` | `417.63 MB` | `4,000 MB` | **PASS** | `397.55 MB` | `20.09 MB` | `61.78 MB` | `2,413` | `1,600` (deviation) |

*Note: All presets rendered `2,640` objects and `2,774,304` primitives in frame (`-136,512` primitives vs. `R13.1.2` baseline `2,910,816`).*

## Findings

1. **Monotonic VRAM scaling confirmed:** VRAM increases cleanly from `382.73 MB` (`mobile_battery`) → `384.38 MB` (`low`) → `384.91 MB` (`mobile_balanced`) → `396.42 MB` (`medium`) → `411.70 MB` (`high`) → `417.63 MB` (`ultra`), all well inside their preset VRAM budgets.
2. **Static RAM stays tightly bounded:** `61.72–61.78 MB` across all 6 presets.
3. **OpenGL3 Compatibility limitations (honestly documented):** `volumetric_fog`, `screen_space_aa`, and `TAA` emit renderer fallback warnings under OpenGL3 Compatibility (they require `Forward+`/`Mobile`). `draw_calls = 2,413` remains above ADR preset budgets across all tiers on OpenGL3 Compatibility and should be re-measured on `Vulkan Forward+` / `Vulkan Mobile` / `Metal` hardware during `STAGE R14` (`ISS-007`).
