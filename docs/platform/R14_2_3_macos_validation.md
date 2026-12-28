# R14.2.3 — macOS Universal Build Validation

- **Date:** 2026-12-28
- **Host:** Windows x86_64, Godot `4.7.2-stable`

## Export Preset & Output

- **Preset:** `[preset.2]` `"macOS"` in `game/export_presets.cfg` (`universal`, `s3tc_bptc=true`, `codesign/codesign=0`, `notarization/notarization=0`, `exclude_filter="tests/*"`)
- **Command:** `godot --headless --path game --export-release "macOS" "../builds/release/macos/UltimateRally_macOS.zip"`
- **Artifact Produced:**
  - `builds/release/macos/UltimateRally_macOS.zip` (**`113.04 MB`**)
- **Export Exit Code:** `0`

## Honest Runtime Boundary (`ISS-007`)

- **Signing & Notarization:** Disabled (`codesign=0`, `notarization=0`); requires macOS + Apple Developer ID certificate.
- **Runtime Execution:** Apple Silicon / Intel macOS Metal rendering, CoreAudio, and GameController execution were not verified on this Windows host.
