---
trigger: model_decision
description: Enforce Godot gl_compatibility (OpenGL 3.3 / OpenGL ES 3.0) shader, lighting, and rendering constraints when editing shaders, materials, or rendering scripts.
---

# Rule: `gl_compatibility` Shader & Rendering Safety

1. **Zero Vulkan-Only Features:** Never introduce SDFGI, VoxelGI, SSR, Forward+ `Decal` nodes, or unguarded `hint_depth_texture` / compute shaders that fail on OpenGL 3.3 Desktop or OpenGL ES 3.0 Mobile.
2. **Calibrated ACES & PBR Albedo:** Clamp PBR linear albedo to `[0.03, 0.85]` (snow `<= 0.78` linear with cool sky fill) so white-clipped pixels stay `<= 5%` (`< 3%` in Russian City) and black-crushed pixels stay `<= 8%` daytime / `<= 35%` night.
3. **Zero Moiré Aliasing:** Never bind raw rocky/gravel high-frequency normal or ORM maps onto tall urban facades or flat glass panes. Use mipmapped anisotropic textures (`8–16x` Desktop, `4x` Mobile) and vertex AO (`COLOR`).
4. **Compat Reflections & Water:** Use equirectangular HDRI sky lookups for glass/paint/wet-asphalt reflections and Gerstner + Fresnel + vertex-depth foam for `water_surface.gdshader`.
