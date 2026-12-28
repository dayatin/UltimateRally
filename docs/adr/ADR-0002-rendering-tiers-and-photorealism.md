# ADR-0002: Photorealistic Rendering Architecture & Cross-Platform Quality Tiers

- **Status:** Accepted
- **Date:** 2026-12-27
- **Stage / Subphase:** `STAGE 00 / 00.2.1`
- **Owner:** `AGENT 02: ARCHITECT`, `AGENT 05: GRAPHICS ENGINEER`
- **Reviewers:** `AGENT 10: PERFORMANCE ENGINEER`, `AGENT 15: INDEPENDENT REVIEWER`

## Context
The game requires photorealistic PBR materials, photogrammetry-based environments, HDRI lighting, dynamic day-night/weather, volumetric smoke/dust/gravel, and smooth frame pacing across both desktop GPUs (Windows/Linux/macOS, e.g., Intel Arc 130T 8 GB) and mobile GPUs (Android/iOS, 3–4 GB RAM budgets).

## Decision
1. **Renderer Strategy:**
   - **Desktop (`Windows`, `Linux`, `macOS`):** Godot `Forward+` (Vulkan / D3D12 / Metal) supporting volumetric fog, SDFGI/SSIL/SSR, cascaded directional shadows, and full HDRI IBL.
   - **Mobile (`Android`, `iOS`):** Godot `Mobile` renderer (Vulkan / Metal) with baked/lightweight sky IBL, 2-cascade shadows, half-res volumetric/billboard dust fallbacks, and disabled heavy screen-space passes.
2. **Color Management & PBR Discipline:**
   - **ACES Filmic** tonemapping (`TONE_MAPPER_ACES`) with calibrated physical exposure and linear workflow.
   - Strict PBR material ranges (albedo luminance `0.03–0.85`, micro-detail roughness/normal maps, ORM packed textures: Occlusion=R, Roughness=G, Metallic=B).
3. **Texture & Asset Compression:**
   - VRAM-compressed textures (`BC7/BPTC` on desktop, `ASTC` on mobile) with mipmaps; max 2K textures for roadside props and 2K–4K tiled splat textures for terrain/hero vehicles.
   - Mandatory LOD0–LOD3 chains for photogrammetry rocks, trees, and vehicles.
4. **Graphics Quality Tiers & Budgets:**

| Tier | Target Hardware | Target FPS | Resolution Scale | Shadow Map | Volumetric Fog | Max Draw Calls | VRAM Budget |
|---|---|---|---|---|---|---|---|
| `Low` | Entry Mobile / iGPU | 30–60 FPS | 0.75x | 1024 (2 cascades) | Off (distance fog) | <= 350 | <= 600 MB |
| `Medium` | Mid-range Mobile / Laptop | 60 FPS | 0.85–1.0x | 2048 (3 cascades) | Low / Half-res | <= 650 | <= 1.2 GB |
| `High` | Desktop Mid (Arc 130T+) | 60 FPS | 1.0x | 2048 (4 cascades) | On (standard) | <= 1,100 | <= 2.5 GB |
| `Ultra` | Desktop High-End | 60+ FPS | 1.0x | 4096 (4 cascades) | On (high + SSIL/SSR) | <= 1,600 | <= 4.0 GB |

## Alternatives Considered
1. **Single Compatibility (GLES3) Renderer Everywhere:** Cannot achieve desktop photorealism (no volumetric fog, SDFGI, or modern compute particles). Rejected.
2. **Forward+ Only on Mobile:** Unacceptable GPU frame times and thermal throttling on mid-range Android/iOS devices. Rejected.

## Consequences
- **Positive:** True photorealism on desktop without sacrificing playable 60 FPS on mobile; explicit measurable budgets for `AGENT 10`.
- **Trade-offs / Risks:** Requires maintaining and testing tier presets when authoring shaders/VFX.
- **Verification Criteria:** Visual regression + frame-time benchmarks verified across tiers in Stage 03 and Stage 08.
