shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled, shadows_disabled;

// S6.2.1 — gl_compatibility volumetric headlight light cone (0 texture samplers,
// 0 depth/screen textures, smooth Fresnel edge roll-off + distance fade).

uniform vec4 beam_color : source_color = vec4(1.0, 0.96, 0.88, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 0.22;
uniform float mist_strength : hint_range(0.0, 2.0) = 0.35;

void fragment() {
	// CylinderMesh UV.y goes 1.0 (bottom/narrow lens origin) -> 0.0 (top/wide forward beam tip)
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float dist_fade = pow(1.0 - along, 1.85);
	float origin_soft = smoothstep(0.0, 0.08, along);
	float fresnel_edge = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.55);
	float alpha = dist_fade * origin_soft * fresnel_edge * intensity * (0.55 + mist_strength * 0.85);
	ALBEDO = beam_color.rgb * alpha;
	ALPHA = clamp(alpha, 0.0, 0.45);
}
