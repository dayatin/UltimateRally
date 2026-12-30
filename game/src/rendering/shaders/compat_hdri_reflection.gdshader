shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// S1.2.2 — gl_compatibility (OpenGL 3.3 / OpenGL ES 3.0) Equirectangular HDRI Sky Reflection
// & Baked Vertex-AO Shader for automotive glass, clearcoat paint, and wet surfaces.

uniform vec4 albedo_color : source_color = vec4(0.14, 0.20, 0.28, 1.0);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.45;
uniform float roughness_val : hint_range(0.04, 1.0) = 0.14;
uniform float reflection_strength : hint_range(0.0, 1.5) = 0.65;
uniform float fresnel_power : hint_range(1.0, 6.0) = 4.0;
uniform float vertex_ao_strength : hint_range(0.0, 1.0) = 0.85;
uniform float clearcoat_val : hint_range(0.0, 1.0) = 0.96;
uniform float dirt_wear : hint_range(0.0, 1.0) = 0.0;
uniform float edge_wear : hint_range(0.0, 1.0) = 0.0;
uniform float wetness_sheen : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dirt_tint : source_color = vec4(0.42, 0.34, 0.24, 1.0);
uniform float use_hdri_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D hdri_panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sky_zenith_color : source_color = vec3(0.24, 0.46, 0.78);
uniform vec3 sky_horizon_color : source_color = vec3(0.70, 0.78, 0.88);

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_local_pos;

const float INV_TAU = 0.15915494;
const float INV_PI = 0.31830988;

float wear_hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float wear_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = wear_hash21(i);
	float b = wear_hash21(i + vec2(1.0, 0.0));
	float c = wear_hash21(i + vec2(0.0, 1.0));
	float d = wear_hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// S2.1.3 / EC-18 — Concentrate mud/grime/snow on rocker panels, rear diffuser & wheel wells; keep roof clean.
float compute_bounded_wear_mask(vec3 lp) {
	float rocker = 1.0 - smoothstep(0.14, 0.48, lp.y);
	float rear_band = smoothstep(1.10, 1.92, lp.z) * (1.0 - smoothstep(0.30, 0.74, lp.y));
	float f_well = exp(-pow((abs(lp.z - (-1.28))) / 0.56, 2.0)) * (1.0 - smoothstep(0.22, 0.60, lp.y));
	float r_well = exp(-pow((abs(lp.z - 1.28)) / 0.58, 2.0)) * (1.0 - smoothstep(0.24, 0.64, lp.y));
	float base_zone = clamp(max(max(rocker * 0.92, rear_band * 0.95), max(f_well, r_well) * 0.90), 0.0, 1.0);
	// Smooth multi-octave organic splatter (zero blocky square cells)
	vec2 sp_uv = vec2(lp.z * 7.5 + lp.x * 4.5, lp.y * 11.0);
	float n1 = wear_vnoise(sp_uv);
	float n2 = wear_vnoise(sp_uv * 2.4 + vec2(3.7, -5.2));
	float n3 = wear_vnoise(sp_uv * 5.6 + vec2(-1.9, 8.3));
	float spatter = smoothstep(0.22, 0.82, n1 * 0.55 + n2 * 0.30 + n3 * 0.15);
	float spray_mask = clamp(0.45 + 0.55 * spatter, 0.0, 1.0);
	float roof_clean = 1.0 - smoothstep(0.76, 0.90, lp.y);
	return clamp(base_zone * spray_mask * roof_clean, 0.0, 1.0);
}

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 sample_sky_reflection(vec3 refl_dir) {
	vec3 d = normalize(refl_dir);
	vec3 fallback_sky = mix(sky_horizon_color, sky_zenith_color, clamp(d.y * 0.85 + 0.15, 0.0, 1.0));
	if (use_hdri_tex > 0.5) {
		float u = atan(d.x, d.z) * INV_TAU + 0.5;
		float v = acos(clamp(d.y, -1.0, 1.0)) * INV_PI;
		vec3 hdri_col = textureLod(hdri_panorama, vec2(u, v), roughness_val * 4.0).rgb;
		return clamp(hdri_col, vec3(0.0), vec3(1.8));
	}
	return fallback_sky;
}

void fragment() {
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 view_dir = normalize(cam_pos - v_world_pos);
	vec3 n_w = normalize(v_world_normal);
	float ndotv = clamp(dot(n_w, view_dir), 0.0, 1.0);
	float fresnel = mix(0.04, 1.0, pow(1.0 - ndotv, fresnel_power));

	vec3 refl_dir = reflect(-view_dir, n_w);
	vec3 sky_refl = sample_sky_reflection(refl_dir);
	float ao = mix(1.0, clamp(COLOR.r, 0.35, 1.0), vertex_ao_strength);

	float wear_zone = compute_bounded_wear_mask(v_local_pos);
	float local_dirt = clamp(dirt_wear * wear_zone, 0.0, 0.92);
	float local_edge = clamp(edge_wear * (0.35 + 0.65 * wear_zone), 0.0, 0.75);
	vec3 clean_rgb = clamp(albedo_color.rgb, vec3(0.03), vec3(0.85));
	vec3 grime_rgb = clamp(dirt_tint.rgb, vec3(0.04), vec3(0.78));
	vec3 worn_rgb = mix(clean_rgb, grime_rgb, local_dirt * 0.82);
	worn_rgb = mix(worn_rgb, vec3(0.32, 0.19, 0.14), local_edge * 0.28);
	vec3 base_rgb = worn_rgb * ao;

	float eff_rough = clamp(mix(roughness_val, 0.86, max(local_dirt, local_edge * 0.6)), 0.04, 0.98);
	eff_rough = clamp(eff_rough - wetness_sheen * (1.0 - local_dirt) * 0.12, 0.04, 0.98);
	float eff_coat = clamp(clearcoat_val * (1.0 - local_dirt * 0.85) + wetness_sheen * 0.16, 0.0, 1.0);
	float refl_w = clamp(fresnel * reflection_strength * eff_coat * (1.0 - eff_rough * 0.76), 0.0, 0.62);
	ALBEDO = mix(base_rgb, sky_refl, refl_w * 0.30);
	EMISSION = sky_refl * (refl_w * 0.10 * ao);
	METALLIC = clamp(metallic_val * (1.0 - local_dirt * 0.88), 0.0, 1.0);
	ROUGHNESS = eff_rough;
	SPECULAR = mix(0.72, 0.18, local_dirt);
	ALPHA = albedo_color.a;
}
