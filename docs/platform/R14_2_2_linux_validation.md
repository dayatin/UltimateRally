# R14.2.2 — Linux Desktop Build Validation

- **Date:** 2026-12-28
- **Host:** Windows x86_64, Godot `4.7.2-stable`

## Export Preset & Output

- **Preset:** `[preset.1]` `"Linux"` in `game/export_presets.cfg` (`x86_64`, `s3tc_bptc=true`, `embed_pck=false`, `exclude_filter="tests/*"`)
- **Command:** `godot --headless --path game --export-release "Linux" "../builds/release/linux/UltimateRally.x86_64"`
- **Artifacts Produced:**
  - `builds/release/linux/UltimateRally.x86_64` (**`70.11 MB`**)
  - `builds/release/linux/UltimateRally.pck` (**`67.71 MB`**)
- **Export Exit Code:** `0`

## Honest Runtime Boundary (`ISS-007`)

- **Binary Execution:** Native Linux ELF execution (Vulkan/OpenGL3, PipeWire/ALSA audio, X11/Wayland input) was not verified directly on this Windows host.
- **Podman Runner:** `containers/linux-runner/` is scaffolded for containerized headless verification in CI or future Linux host runs.
