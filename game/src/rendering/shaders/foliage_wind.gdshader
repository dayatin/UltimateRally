shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.28;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.88;
uniform float wind_strength : hint_range(0.0, 1.5) = 0.14;
uniform float wind_speed : hint_range(0.0, 5.0) = 1.45;
uniform vec2 wind_dir = vec2(0.86, 0.50);
uniform float sway_base_y = 0.2;
uniform float sway_height = 6.0;
uniform vec3 wake_origin = vec3(0.0, -9999.0, 0.0);
uniform float wake_strength : hint_range(0.0, 1.5) = 0.0;

void vertex() {
	float h = clamp((VERTEX.y - sway_base_y) / max(sway_height, 0.25), 0.0, 1.0);
	float flex = h * h;
	vec3 world_origin = MODEL_MATRIX[3].xyz;
	float cam_dist = length(world_origin - CAMERA_POSITION_WORLD);
	float anim_lod = 1.0 - clamp((cam_dist - 110.0) / 110.0, 0.0, 1.0);
	float phase = dot(world_origin.xz, vec2(0.37, 0.29)) + dot(VERTEX.xz, vec2(1.1, 0.8));
	float gust = sin(TIME * wind_speed + phase) * 0.65 + sin(TIME * wind_speed * 2.13 + phase * 1.7) * 0.35;
	float cross_sway = sin(TIME * wind_speed * 0.87 + phase * 1.31) * 0.28;
	vec2 dir_n = normalize(wind_dir);
	vec2 perp_n = vec2(-dir_n.y, dir_n.x);
	vec2 wake_push = vec2(0.0);
	if (wake_strength > 0.01 && cam_dist < 85.0) {
		vec2 to_prop = world_origin.xz - wake_origin.xz;
		float dist = length(to_prop);
		if (dist < 10.0 && dist > 0.05) {
			float falloff = (1.0 - dist / 10.0);
			wake_push = (to_prop / dist) * (falloff * falloff * wake_strength * 0.45);
		}
	}
	vec2 sway_vec = (dir_n * (gust * wind_strength) + perp_n * (cross_sway * wind_strength)) * anim_lod;
	VERTEX.xz += (sway_vec + wake_push) * flex;
	VERTEX.y -= abs(gust) * wind_strength * 0.12 * flex * anim_lod;
}

void fragment() {
	vec4 tex_col = texture(albedo_tex, UV);
	ALBEDO = tex_col.rgb * albedo_tint.rgb;
	ALPHA = tex_col.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	ROUGHNESS = roughness_val;
	SPECULAR = 0.22;
}
