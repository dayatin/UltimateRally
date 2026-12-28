# CC0 Vehicle & Audio Asset Provenance & License Audit

**Updated:** `2026-12-28` | **Audit Tool:** `python scripts/security_audit.py`

## 1. Currently Bundled & Verified Assets (`game/assets/`)
- **Photogrammetry 3D Models (CC0-1.0, Poly Haven):**
  - `rock_07_1k.gltf`, `boulder_01_1k.gltf`, `fern_02_1k.gltf` — verified commercial-use CC0-1.0, instanced via `MultiMeshInstance3D` with LOD ranges.
- **PBR Surface Textures & HDRIs:** Verified in `game/assets/manifest.json` (`100%` valid licenses, `0` secrets).
- **Vehicles (14 Cars / 7 Sculpted Archetypes):** In-house procedural Catmull-Rom PBR shells (`RallyCarMeshBuilder`), `100%` project-owned, zero third-party licensing encumbrance.
- **Audio:** Real-time physics-driven multilayer synthesis (`VehicleAudioSynthesizer`):
  - Engine startup/crank transient, RPM-scaled inline-4/boxer combustion harmonics + sub-octave rumble + `tanh` saturation.
  - Straight-cut sequential gearbox whine, gear-shift mechanical clunk + brief clutch cut.
  - Turbo spool whistle, lift-off blow-off valve flutter + exhaust crackle pops.
  - Handbrake ratchet/lockup click & cooldown-gated collision/suspension bottom-out thud.
  - Surface rolling/pebble/skid layers, weather layers (wind, rain, snow, dust), and **interior cockpit low-pass/attenuation mix** wired to camera mode.
  - `AudioBusBootstrap` enforces `Master` `AudioEffectLimiter` (`-0.5 dB` ceiling) and `CoDriver` `AudioEffectPanner`.
  - Clean `_exit_tree()` teardown (`0` `ObjectDB` leaks).

## 2. External Source License Verification (Why Raw Files Were Not Blindly Committed)

| Source | License Terms | Commercial Game Use | Raw Public GitHub Redistribution | Decision |
| :--- | :--- | :---: | :---: | :--- |
| **Kenney Car Kit** (`kenney.nl/assets/car-kit`) | CC0 1.0 | YES | YES | **Rejected for hero cars** — stylized low-poly arcade aesthetic is lower detail than our sculpted PBR rally chassis |
| **Quaternius Cars Pack** (`quaternius.com`) | CC0 1.0 | YES | YES | **Rejected for hero cars** — stylized low-poly aesthetic |
| **Poly Haven Vehicles** (`polyhaven.com/models`) | CC0 1.0 | YES | YES | **Not usable** — only hosts a static tarp-covered car |
| **OpenGameArt CC0 Audio** (`opengameart.org`) | CC0 1.0 *(verify per pack)* | YES | YES *(only explicit CC0 packs)* | Approved for future recorded bank swap; avoid `CC-BY` / `OGA-BY` unless attribution added |
| **Sonniss GDC Game Audio Bundle** (`sonniss.com`) | Royalty-Free Commercial *(NOT CC0)* | YES *(inside compiled game)* | **PROHIBITED** *(raw WAV redistribution & AI training forbidden)* | **Do NOT commit raw WAVs to public GitHub.** Keep local/private outside Git if purchased/downloaded and bundle only inside compiled releases with license notice |

## 3. Pass/Fail Status
- **Asset Licensing & Provenance:** **PASS** (`security_audit.py` clean, `0` unverified files committed)
- **Physics-Driven Multilayer Audio:** **PASS** (`test_spatial_audio.gd` including new transient & interior/exterior mix test)
- **Recorded `.ogg`/`.wav` Studio Audio Swap:** **DEFERRED (Optional External Input)** — architecture is ready; requires verified CC0 or private local Sonniss WAV files.
