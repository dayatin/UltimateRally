shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// S2.1.4 / EC-18 — Single-draw-call, textured, ground-hugging LOD2 outer-grid AI rally car shader.
// Compatible with OpenGL 3.3 / OpenGL ES 3.0 (gl_compatibility); 1 mipmapped procedural atlas, 0 depth/screen samplers.
// Vertex COLOR region encoding:
//   R > 0.7  => Body paint (tinted by body_color uniform * vertex COLOR.a AO)
//   G > 0.7  => Front headlight housing (live emission driven by headlight_energy)
//   B > 0.7  => Rear taillight bar (live emission driven by brake_energy)
//   else A > 0.6 => Tinted safety glass (reflective Fresnel sky glint)
//   else     => Matte tyre tread / alloy wheel hub / carbon rear wing & underbody skirt

uniform vec4 body_color : source_color = vec4(0.80, 0.14, 0.10, 1.0);
uniform float headlight_energy : hint_range(0.0, 6.0) = 0.45;
uniform float brake_energy : hint_range(0.0, 6.0) = 0.35;
uniform sampler2D proxy_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sky_horizon_color : source_color = vec3(0.68, 0.76, 0.86);
uniform vec3 sky_zenith_color : source_color = vec3(0.24, 0.46, 0.78);

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_col;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_col = COLOR;
}

void fragment() {
	vec3 tex_rgb = texture(proxy_atlas, UV).rgb;
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 view_dir = normalize(cam_pos - v_world_pos);
	vec3 n_w = normalize(v_world_normal);
	float ndotv = clamp(dot(n_w, view_dir), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 3.6);
	vec3 sky_col = mix(sky_horizon_color, sky_zenith_color, clamp(reflect(-view_dir, n_w).y * 0.8 + 0.2, 0.0, 1.0));

	if (v_col.r > 0.7) {
		float ao = clamp(v_col.a, 0.45, 1.0);
		vec3 paint = clamp(body_color.rgb, vec3(0.04), vec3(0.84)) * tex_rgb * ao;
		ALBEDO = mix(paint, sky_col, fresnel * 0.18);
		EMISSION = sky_col * (fresnel * 0.05 * ao);
		METALLIC = 0.28;
		ROUGHNESS = 0.36;
		SPECULAR = 0.62;
	} else if (v_col.g > 0.7) {
		ALBEDO = vec3(0.86, 0.90, 0.95) * tex_rgb;
		EMISSION = vec3(1.0, 0.95, 0.82) * headlight_energy;
		METALLIC = 0.20;
		ROUGHNESS = 0.14;
		SPECULAR = 0.85;
	} else if (v_col.b > 0.7) {
		float b_e = clamp(brake_energy * 0.45, 0.0, 1.15);
		ALBEDO = vec3(0.32, 0.0, 0.0) * tex_rgb;
		EMISSION = vec3(1.0, 0.015, 0.01) * b_e;
		METALLIC = 0.0;
		ROUGHNESS = 0.55;
		SPECULAR = 0.12;
	} else if (v_col.a > 0.6) {
		vec3 glass = vec3(0.11, 0.18, 0.26) * tex_rgb;
		ALBEDO = mix(glass, sky_col, fresnel * 0.58);
		EMISSION = sky_col * (fresnel * 0.20);
		METALLIC = 0.28;
		ROUGHNESS = 0.08;
		SPECULAR = 0.92;
	} else {
		ALBEDO = tex_rgb;
		EMISSION = vec3(0.0);
		METALLIC = 0.08;
		ROUGHNESS = 0.86;
		SPECULAR = 0.28;
	}
}
