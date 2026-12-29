# `gl_compatibility` GLSL Guardrails

- Allowed: `render_mode cull_back, depth_draw_opaque, diffuse_burley, specular_schlick_ggx`, vertex `COLOR` AO, equirectangular `sampler2D` sky reflection, Gerstner wave vertex displacement, alpha-scissor foliage (`ALPHA_SCISSOR_THRESHOLD`).
- Forbidden: SDFGI, VoxelGI, SSR, Forward+ `Decal` nodes, Vulkan compute shaders, unguarded mobile depth-texture reads.
- Performance: Favor vertex-interpolated factors and early-out branches (`if (edge_mask <= 0.005)`) to protect mobile ES 3.0 fill rate.
