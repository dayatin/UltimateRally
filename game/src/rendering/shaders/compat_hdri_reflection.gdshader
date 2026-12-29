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
uniform float use_hdri_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D hdri_panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sky_zenith_color : source_color = vec3(0.24, 0.46, 0.78);
uniform vec3 sky_horizon_color : source_color = vec3(0.70, 0.78, 0.88);

varying vec3 v_world_pos;
varying vec3 v_world_normal;

const float INV_TAU = 0.15915494;
const float INV_PI = 0.31830988;

void vertex() {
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

	vec3 base_rgb = clamp(albedo_color.rgb, vec3(0.03), vec3(0.85)) * ao;
	float refl_w = clamp(fresnel * reflection_strength * (1.0 - roughness_val * 0.72), 0.0, 0.85);
	ALBEDO = mix(base_rgb, sky_refl, refl_w * 0.55);
	EMISSION = sky_refl * (refl_w * 0.22 * ao);
	METALLIC = metallic_val;
	ROUGHNESS = clamp(roughness_val, 0.04, 0.98);
	SPECULAR = 0.75;
	ALPHA = albedo_color.a;
}
