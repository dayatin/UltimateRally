shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// S4.4.2: gl_compatibility (OpenGL 3.3 / OpenGL ES 3.0) vertex-animated pedestrians
// and cheering rally spectators (0 texture samplers, MultiMesh.use_colors outfits).
// Vertex UV convention:
//   UV.x = 1.0 on jacket/coat torso & sleeves (tinted by MultiMesh COLOR), 0.0 on skin/pants/boots.
//   UV.y = 0.0..1.0 arm/cheer wave weight (0 = planted legs/feet, 1 = raised waving forearms).

uniform float cheer_intensity : hint_range(0.0, 1.5) = 0.75;
uniform float anim_speed : hint_range(0.5, 5.0) = 2.6;
uniform vec3 base_cloth_tint : source_color = vec3(0.86, 0.86, 0.86);
uniform float roughness_val : hint_range(0.3, 1.0) = 0.82;

varying vec3 v_part_color;
varying float v_jacket_mask;

void vertex() {
	vec3 inst_origin = MODEL_MATRIX[3].xyz;
	float phase = dot(inst_origin.xz, vec2(0.73, 1.19)) + float(INSTANCE_ID % 17) * 0.61;
	float t = TIME * anim_speed;

	float body_h = clamp(VERTEX.y / 1.72, 0.0, 1.0);
	float arm_w = clamp(UV.y, 0.0, 1.0);
	v_jacket_mask = clamp(UV.x, 0.0, 1.0);

	// Distance fade stops animation cleanly beyond 120m to save mobile vertex ALU
	float cam_dist = length(inst_origin - CAMERA_POSITION_WORLD);
	float anim_lod = 1.0 - clamp((cam_dist - 85.0) / 45.0, 0.0, 1.0);

	// Planted feet stay anchored at y=0 while torso bounces and cheering arms wave overhead
	float bounce = abs(sin(t * 1.15 + phase)) * 0.075 * cheer_intensity * smoothstep(0.18, 0.72, body_h);
	float sway_x = sin(t * 0.55 + phase * 1.3) * 0.045 * smoothstep(0.25, 0.90, body_h);
	float arm_wave = sin(t * 2.1 + phase * 1.9 + sign(VERTEX.x) * 0.7) * 0.14 * arm_w * (0.45 + 0.55 * cheer_intensity);
	float arm_lift = (0.16 + 0.24 * cheer_intensity) * arm_w * (0.65 + 0.35 * sin(t * 1.45 + phase));

	VERTEX.x += (sway_x + arm_wave) * anim_lod;
	VERTEX.y += (bounce + arm_lift) * anim_lod;

	// MultiMesh.instance_color carries seasonal outfit hue; neutral base keeps skin/pants clean
	v_part_color = COLOR.rgb;
}

void fragment() {
	// Blend between seasonal jacket tint (MultiMesh COLOR) and realistic trousers/boots/skin fallback
	vec3 neutral_body = mix(vec3(0.20, 0.22, 0.26), vec3(0.76, 0.62, 0.52), step(0.95, 1.0 - v_jacket_mask));
	vec3 outfit = mix(neutral_body, v_part_color * base_cloth_tint, v_jacket_mask);
	ALBEDO = clamp(outfit, vec3(0.05), vec3(0.82));
	METALLIC = 0.0;
	ROUGHNESS = roughness_val;
	SPECULAR = 0.25;
}
