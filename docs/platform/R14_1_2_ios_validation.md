# R14.1.2 — iOS Build & Controls Validation

- **Date:** 2026-12-28
- **Host:** Windows x86_64, Godot `4.7.2-stable`

## Verified on This Host

1. **Export Preset (`game/export_presets.cfg`, `[preset.4]` `"iOS"`):**
   - Bundle ID: `com.ultimaterally.infinitehorizons`
   - Architecture: `arm64 = true`
   - Texture Compression: `etc2_astc = true`, `s3tc_bptc = false`
   - Version: `0.1.0`
   - Test Exclusion: `exclude_filter = "tests/*"`
2. **Godot Export Template:**
   - Verified installed at `%APPDATA%\Godot\export_templates\4.7.2.stable\ios.zip`.
3. **iOS Resource PCK Export (`--export-pack "iOS"`):**
   - Output: `builds/validation/ios_check.pck` (**`67.71 MB`**), exited `0` with no export errors.
4. **Mobile Controls & Platform Helpers:**
   - `GraphicsQualityProfile.is_mobile_platform("iOS")` and `create_recommended_preset("iOS", true/false)` verified in `test_rendering_pipeline.gd` (`173/173` PASS).
   - Touch/tilt arbitration and responsive landscape HUD layouts verified in headless tests.

## Unverified / Host Environment Gaps (`ISS-007`)

- **macOS / Xcode / Metal / Signing:** Not available on Windows x86_64. No `.xcodeproj`, `.ipa`, provisioning profile, or App Store signing was performed.
- **App Store Team ID:** `application/app_store_team_id=""` (unset).
- **Physical iPhone/iPad Testing:** Metal renderer output, frame pacing, safe-area cutouts, gyroscope feel, and thermal behavior remain unverified.
