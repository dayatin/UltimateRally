shader_type spatial;
render_mode cull_back;

// S6.2.2 — gl_compatibility prismatic retroreflector shader for chevrons,
// roadside delineators, and guardrail reflector tabs (>= 120 m night legibility).
// Zero texture samplers; safe on OpenGL 3.3 Desktop & OpenGL ES 3.0 Mobile.

uniform vec4 reflector_color : source_color = vec4(1.0, 0.76, 0.08, 1.0);
uniform float reflect_strength : hint_range(0.0, 4.0) = 1.65;
uniform float max_distance_m : hint_range(40.0, 260.0) = 165.0;

varying float v_cam_dist;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_cam_dist = length(CAMERA_POSITION_WORLD - world_pos);
}

void fragment() {
	vec3 base = reflector_color.rgb;
	ALBEDO = base;
	ROUGHNESS = 0.22;
	METALLIC = 0.15;

	// Prismatic glass-bead return peaks back toward headlight/camera axis up to >= 120 m
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float retro = mix(0.28, 1.0, pow(ndotv, 1.25));
	float dist_vis = smoothstep(max_distance_m, 24.0, v_cam_dist);
	// Slight boost past 25 m so distant corners pop cleanly in high/low beams
	float long_range_lift = mix(0.75, 1.35, smoothstep(14.0, 68.0, v_cam_dist));
	EMISSION = base * reflect_strength * retro * (0.28 + 0.72 * dist_vis) * long_range_lift;
}
