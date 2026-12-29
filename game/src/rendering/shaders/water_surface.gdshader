shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// S3.3.1: gl_compatibility (OpenGL 3.3 / OpenGL ES 3.0) Gerstner wave + Schlick Fresnel
// + vertex-depth shoreline foam water shader (pure vertex-color depth, mobile-safe).

uniform vec3 shallow_color : source_color = vec3(0.08, 0.34, 0.38);
uniform vec3 deep_color : source_color = vec3(0.03, 0.11, 0.22);
uniform vec3 sky_horizon_color : source_color = vec3(0.60, 0.72, 0.84);
uniform vec3 sky_zenith_color : source_color = vec3(0.24, 0.44, 0.74);
uniform vec3 foam_color : source_color = vec3(0.76, 0.80, 0.84);
uniform vec3 ice_color : source_color = vec3(0.72, 0.78, 0.84);

uniform float wave_amplitude : hint_range(0.0, 1.5) = 0.28;
uniform float wave_frequency : hint_range(0.05, 2.0) = 0.22;
uniform float wave_speed : hint_range(0.0, 4.0) = 1.15;
uniform float foam_width : hint_range(0.02, 0.55) = 0.24;
uniform float ice_blend : hint_range(0.0, 1.0) = 0.0;
uniform float base_roughness : hint_range(0.02, 0.50) = 0.07;

varying vec3 v_world_pos;
varying float v_depth;
varying float v_flow;
varying float v_crest;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

vec3 gerstner_wave(vec2 dir, float steepness, float wl, vec3 p, float t, inout vec3 tangent, inout vec3 binormal) {
	float k = 6.2831853 / max(wl, 0.5);
	float c = sqrt(9.8 / k) * wave_speed;
	vec2 d = normalize(dir);
	float f = k * (dot(d, p.xz) - c * t);
	float a = steepness / k;

	tangent += vec3(
		-d.x * d.x * (steepness * sin(f)),
		d.x * (steepness * cos(f)),
		-d.x * d.y * (steepness * sin(f))
	);
	binormal += vec3(
		-d.x * d.y * (steepness * sin(f)),
		d.y * (steepness * cos(f)),
		-d.y * d.y * (steepness * sin(f))
	);
	return vec3(d.x * (a * cos(f)), a * sin(f), d.y * (a * cos(f)));
}

void vertex() {
	// Vertex COLOR.r encodes normalized water depth (0=shoreline, 1=deep); COLOR.g encodes flow/surf
	v_depth = clamp(COLOR.r, 0.0, 1.0);
	v_flow = clamp(COLOR.g, 0.0, 1.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	float shore_atten = smoothstep(0.0, 0.25, v_depth) * (1.0 - ice_blend * 0.85);
	float amp = wave_amplitude * shore_atten;
	float t = TIME;

	vec3 tangent = vec3(1.0, 0.0, 0.0);
	vec3 binormal = vec3(0.0, 0.0, 1.0);
	vec3 disp = vec3(0.0);

	if (amp > 0.001) {
		float wl_base = 12.0 / max(wave_frequency * 4.5, 0.25);
		disp += gerstner_wave(vec2(0.86, 0.51), amp * 0.28, wl_base, wp, t, tangent, binormal);
		disp += gerstner_wave(vec2(-0.42, 0.91), amp * 0.20, wl_base * 0.62, wp, t * 1.12, tangent, binormal);
		disp += gerstner_wave(vec2(0.28, -0.96), amp * 0.14, wl_base * 0.37, wp, t * 1.35, tangent, binormal);
	}

	VERTEX += disp;
	NORMAL = normalize(cross(binormal, tangent));
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_crest = clamp(disp.y / max(wave_amplitude, 0.05), 0.0, 1.0);
}

void fragment() {
	// Procedural dual-layer micro-ripples perturb normal for crisp glint without extra texture samplers
	float t = TIME * max(wave_speed, 0.2);
	vec2 uv_r1 = v_world_pos.xz * 0.55 + vec2(t * 0.38, -t * 0.24);
	vec2 uv_r2 = v_world_pos.xz * 1.25 + vec2(-t * 0.31, t * 0.44);
	float r1 = value_noise(uv_r1);
	float r2 = value_noise(uv_r2);
	float ripple_h = (r1 * 0.62 + r2 * 0.38) - 0.5;
	vec3 n_w = normalize(NORMAL + vec3(ripple_h * 0.18, 0.0, (r2 - r1) * 0.18) * (1.0 - ice_blend * 0.7));

	// Beer-Lambert depth absorption from shallow turquoise to deep marine/river blue
	float depth_t = smoothstep(0.0, 0.85, v_depth);
	vec3 water_body = mix(shallow_color, deep_color, depth_t);

	// Schlick Fresnel sky reflection (gl_compatibility safe, zero probes/SSR required)
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 view_dir = normalize(cam_pos - v_world_pos);
	float ndotv = clamp(dot(n_w, view_dir), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndotv, 5.0);
	vec3 refl_dir = reflect(-view_dir, n_w);
	vec3 sky_refl = mix(sky_horizon_color, sky_zenith_color, clamp(refl_dir.y * 1.4, 0.0, 1.0));
	vec3 col = mix(water_body, sky_refl, clamp(fresnel * 0.86, 0.04, 0.92));

	// Vertex-depth shoreline foam + animated surf bands + wave-crest whitecaps
	float foam_n = value_noise(v_world_pos.xz * 1.65 + vec2(t * 0.45, t * 0.25));
	float surf_wave = sin(v_depth * 24.0 - t * 3.4 + foam_n * 4.5) * 0.5 + 0.5;
	float shore_band = (1.0 - smoothstep(0.0, foam_width, v_depth)) * smoothstep(0.22, 0.72, foam_n + surf_wave * 0.45);
	float crest_foam = smoothstep(0.55, 0.92, v_crest * (0.65 + foam_n * 0.65)) * 0.55;
	float flow_foam = v_flow * smoothstep(0.45, 0.82, foam_n) * 0.48;
	float foam_mask = clamp(max(shore_band, max(crest_foam, flow_foam)) * (1.0 - ice_blend * 0.85), 0.0, 1.0);
	vec3 safe_foam = clamp(foam_color, vec3(0.03), vec3(0.78));
	col = mix(col, safe_foam, foam_mask * 0.88);

	// Optional frozen riverbank shelf (Russian City / Nordic winter rivers)
	float ice_shelf = ice_blend * (1.0 - smoothstep(0.18, 0.62, v_depth - (foam_n - 0.5) * 0.18));
	if (ice_shelf > 0.01) {
		col = mix(col, clamp(ice_color * mix(0.90, 1.04, r1), vec3(0.03), vec3(0.78)), ice_shelf);
	}

	ALBEDO = clamp(col, vec3(0.03), vec3(0.82));
	METALLIC = 0.0;
	ROUGHNESS = clamp(mix(mix(base_roughness, 0.58, foam_mask), 0.32, ice_shelf), 0.04, 0.85);
	SPECULAR = mix(0.85, 0.35, max(foam_mask, ice_shelf * 0.6));
	ALPHA = clamp(mix(0.48, 0.95, smoothstep(0.0, 0.32, v_depth)) + foam_mask * 0.42 + ice_shelf * 0.45, 0.42, 0.98);
}
