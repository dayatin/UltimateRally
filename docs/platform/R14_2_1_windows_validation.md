# R14.2.1 — Windows Desktop Build Validation

- **Date:** 2026-12-28
- **Host:** Windows x86_64, Godot `4.7.2-stable`

## Export Preset & Output

- **Preset:** `[preset.0]` `"Windows Desktop"` in `game/export_presets.cfg` (`x86_64`, `s3tc_bptc=true`, `embed_pck=false`, `exclude_filter="tests/*"`, `codesign/enable=false`)
- **Command:** `godot --headless --path game --export-release "Windows Desktop" "../builds/release/windows/UltimateRally.exe"`
- **Artifacts Produced:**
  - `builds/release/windows/UltimateRally.exe` (**`104.21 MB`**)
  - `builds/release/windows/UltimateRally.pck` (**`67.71 MB`**)
- **Export Exit Code:** `0`

## Smoke Test

- **Command:** `builds/release/windows/UltimateRally.exe --headless --quit-after 20`
- **Result:** Clean startup and exit (`0` script/parse errors, `0` crashes).

## Notes

- Code signing is disabled (`codesign/enable=false`); release signing requires a production Windows Authenticode certificate.
- Non-headless windowed rendering on this host uses `--rendering-driver opengl3` due to the Intel Arc `32.0.101.8132` Vulkan driver crash documented earlier.
