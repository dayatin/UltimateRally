shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	if (blur_strength <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		vec2 center = vec2(0.5, 0.46);
		vec2 dir = SCREEN_UV - center;
		float dist = length(dir);
		// Keep hero vehicle (lower center) and road vanishing point tack-sharp
		vec2 car_rel = (SCREEN_UV - vec2(0.5, 0.72)) * vec2(1.5, 1.0);
		float car_protect = smoothstep(0.16, 0.36, length(car_rel));
		float edge_mask = smoothstep(0.22, 0.70, dist) * car_protect;
		if (edge_mask <= 0.005) {
			COLOR = vec4(0.0);
		} else {
			float amt = blur_strength * edge_mask * 0.018;
			vec3 acc = vec3(0.0);
			acc += texture(screen_tex, clamp(SCREEN_UV - dir * amt * 0.25, 0.001, 0.999)).rgb * 0.24;
			acc += texture(screen_tex, clamp(SCREEN_UV - dir * amt * 0.55, 0.001, 0.999)).rgb * 0.22;
			acc += texture(screen_tex, clamp(SCREEN_UV - dir * amt * 0.90, 0.001, 0.999)).rgb * 0.19;
			acc += texture(screen_tex, clamp(SCREEN_UV - dir * amt * 1.25, 0.001, 0.999)).rgb * 0.15;
			acc += texture(screen_tex, clamp(SCREEN_UV - dir * amt * 1.60, 0.001, 0.999)).rgb * 0.12;
			acc += texture(screen_tex, clamp(SCREEN_UV - dir * amt * 1.95, 0.001, 0.999)).rgb * 0.08;
			// Subtle peripheral speed-sense contrast tightening (never heavy vignette)
			acc *= mix(1.0, 0.93, edge_mask * blur_strength * 0.65);
			COLOR = vec4(acc, edge_mask * blur_strength * 0.86);
		}
	}
}
