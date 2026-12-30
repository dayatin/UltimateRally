shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled, shadows_disabled;

// S6.3.1 — gl_compatibility desert heat shimmer / mirage haze ribbon.
// Uses zero screen/depth textures and zero samplers (safe on OpenGL 3.3 & GL ES 3.0).

uniform vec4 shimmer_color : source_color = vec4(1.0, 0.88, 0.68, 1.0);
uniform float shimmer_strength : hint_range(0.0, 1.0) = 0.24;

void fragment() {
	// Rising multi-frequency convection waves above hot tarmac/sand
	float wave_a = sin(UV.x * 26.0 + TIME * 4.2 + sin(UV.y * 12.0 - TIME * 2.8) * 1.6);
	float wave_b = sin(UV.x * 48.0 - TIME * 6.4 + UV.y * 18.0);
	float bands = smoothstep(0.15, 0.92, (wave_a * 0.55 + wave_b * 0.45) * 0.5 + 0.5);
	float edge_x = sin(clamp(UV.x, 0.0, 1.0) * PI);
	float edge_y = sin(clamp(UV.y, 0.0, 1.0) * PI);
	float alpha = bands * edge_x * edge_y * shimmer_strength * 0.28;
	ALBEDO = shimmer_color.rgb * alpha;
	ALPHA = clamp(alpha, 0.0, 0.22);
}
