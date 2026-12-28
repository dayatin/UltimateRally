# R13.4.1 — Minimum Hardware Target Validation

- **Date:** 2026-12-28
- **Host / Backend:** Windows x86_64, Godot `4.7.2-stable`, OpenGL3 Compatibility (`1280×720`), Intel Arc 130T GPU (8 GB)
- **Command:**
  `godot --path game --rendering-driver opengl3 --resolution 1280x720 --script ../scripts/profile_gpu.gd -- --preset=mobile_battery`
  `godot --path game --rendering-driver opengl3 --resolution 1280x720 --script ../scripts/profile_gpu.gd -- --preset=low`

## Measured Results vs. Preset Budgets

| Metric | `R13.1.2` Baseline (`HIGH`) | `mobile_battery` (`0.65×`) | `low` (`0.75×`) | Target Budget (`mobile_battery` / `low`) | Status |
|---|---:|---:|---:|---:|---|
| Resolution Scale | `1.00×` | `0.65×` | `0.75×` | `0.65×` / `0.75×` | PASS |
| Video Memory (`vram_mb`) | `494.85 MB` | **`382.73 MB`** | **`384.38 MB`** | `<= 400 MB` / `<= 600 MB` | **PASS** |
| Texture Memory (`texture_mem_mb`) | `465.54 MB` | `362.65 MB` | `364.30 MB` | — | Improved (`-22.1%`) |
| Buffer Memory (`buffer_mem_mb`) | `29.31 MB` | `20.09 MB` | `20.09 MB` | — | Improved (`-31.5%`) |
| Static RAM (`static_mem_mb`) | `144.58 MB` | **`61.78 MB`** | **`61.78 MB`** | `< 512 MB` | **PASS** |
| Draw Calls (`draw_calls`) | `2,432` | `2,413` | `2,413` | `250` / `350` | **DEVIATION (logged)** |
| Objects in Frame | `2,658` | `2,640` | `2,640` | — | Improved (`-18`) |
| Primitives | `2,910,816` | `2,774,304` | `2,774,304` | — | Improved (`-136,512`, `-4.7%`) |

## Honest Findings & Boundary Notes

1. **VRAM & Static RAM meet minimum-spec budgets:** Both `mobile_battery` (`382.73 MB` VRAM, `61.78 MB` static RAM) and `low` (`384.38 MB` VRAM, `61.78 MB` static RAM) are strictly within their target memory budgets (`400 MB` and `600 MB` VRAM).
2. **Draw-call count (`2,413`) exceeds ADR preset budgets (`250`/`350`):** Driven primarily by Compatibility backend shadow/material state passes and the number of active chunk/prop MultiMesh and scene nodes inside the `1280×720` frame. Real-device draw-call parity on Android/iOS (`Vulkan Mobile` / `Metal`) is unverified on this Windows host and remains tracked under `ISS-007` (`STAGE R14`).
3. **Backend warnings:** Under OpenGL3 Compatibility, `volumetric_fog` and `screen_space_aa` emit engine fallback warnings; both are disabled on `mobile_battery` and `low` presets.
4. **No unverified hardware claims:** Physical low-end Android/iOS devices and Linux/macOS targets were not benchmarked here.
