# R14.3.2 — Cross-Platform Asset & Save Compatibility Validation

- **Date:** 2026-12-28
- **Host:** Windows x86_64, Godot `4.7.2-stable`

## Asset Manifest & Cross-Platform PCK Parity

1. **Asset Manifest (`python scripts/validate_assets.py`):**
   - `OK: Validated 41 asset files and 41 manifest entries in H:\rally\game\assets\LICENSES.json.`
2. **Exported PCK Parity (`R14.1`–`R14.2`):**

| Target | Artifact | Size (bytes) | Size (MB) | Texture Config |
|---|---|---:|---:|---|
| Windows Desktop | `builds/release/windows/UltimateRally.pck` | `71,003,204` | `67.71 MB` | `s3tc_bptc=true` |
| Linux | `builds/release/linux/UltimateRally.pck` | `71,003,204` | `67.71 MB` | `s3tc_bptc=true` |
| Android | `builds/validation/android_check.pck` | `71,002,884` | `67.71 MB` | `etc2_astc=true` |
| iOS | `builds/validation/ios_check.pck` | `71,002,948` | `67.71 MB` | `etc2_astc=true` |

*Desktop Windows and Linux PCKs match to the exact byte (`71,003,204` bytes); mobile PCKs differ by only `256–320` bytes of export preset metadata.*

## Save-Data & Wire Format Compatibility

- **Save Format:** Canonical UTF-8 JSON with SHA-256 integrity hash (`SaveManager`), using `user://` cross-platform app-data paths.
- **JSON Numeric Normalization:** `SaveProfileData.from_dict()` normalizes JSON-parsed floats back to ints for `vehicle_tunings` and `career_events_completed` (fixed in `R10.4.3`), preventing cross-platform reload hash mismatches.
- **Multiplayer Wire Format:** Endian-safe UTF-8 JSON codec verified in `test_multiplayer_net.gd::test_cross_platform_wire_encoding_and_handshake_parity` (`174/174` suite PASS).
- **World Determinism:** Portable 64-bit SplitMix64 chunk seeding (`PropScatterGenerator.derive_chunk_seed()`) verified in `test_deterministic_world_digest_and_cross_seed_uniqueness`.
