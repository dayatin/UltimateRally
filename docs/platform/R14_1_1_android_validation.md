# R14.1.1 — Android Build & Controls Validation

- **Date:** 2026-12-28
- **Host:** Windows x86_64, Godot `4.7.2-stable`

## Verified on This Host

1. **Export Preset (`game/export_presets.cfg`, `[preset.3]` `"Android"`):**
   - Package ID: `com.ultimaterally.infinitehorizons`
   - Architectures: `armeabi-v7a = true`, `arm64-v8a = true`
   - Texture Compression: `etc2_astc = true`, `s3tc_bptc = false`
   - Display: `screen/immersive_mode = true`, all screen sizes enabled
   - Test Exclusion: `exclude_filter = "tests/*"`
2. **Godot Export Templates:**
   - Verified installed at `%APPDATA%\Godot\export_templates\4.7.2.stable\`: `android_debug.apk`, `android_release.apk`, `android_source.zip`.
3. **Android Resource PCK Export (`--export-pack "Android"`):**
   - Output: `builds/validation/android_check.pck` (**`67.71 MB`**), exited `0` with no export errors.
4. **Mobile Controls & Touch/Tilt Arbitration:**
   - Covered by passing unit/integration tests in `run_tests.py` (`test_input_abstraction.gd::test_touch_and_tilt_arbitration`, `test_full_rally_stage_and_ui.gd::test_main_menu_and_touch_overlay_and_hud`, `test_responsive_landscape_hud_layouts`).
   - Mobile presets verified in `R13.3.1` (`Mobile Battery`, `Mobile Balanced`).

## Unverified / Host Environment Gaps (`ISS-007`)

- **JDK 17+ / Android SDK:** Not installed on host (`java` not found; `ANDROID_HOME` and `ANDROID_SDK_ROOT` unset).
- **Podman Builder:** `containers/android-builder/Containerfile` is scaffolded, not built/run in this subphase.
- **APK/AAB Packaging & Signing:** Not generated on this host without JDK/Android SDK.
- **Physical Android Device Testing:** Runtime frame rate, Vulkan Mobile draw calls, thermal throttling, touchscreen feel, and gyroscope calibration remain unverified.
