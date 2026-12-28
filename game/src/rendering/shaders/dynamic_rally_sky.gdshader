shader_type sky;

uniform sampler2D panorama_tex : source_color, filter_linear, repeat_enable;
uniform sampler2D panorama_tex_b : source_color, filter_linear, repeat_enable;
uniform float panorama_blend : hint_range(0.0, 1.0) = 0.0;
uniform float panorama_yaw_offset = 0.0;
uniform float use_panorama = 1.0;
uniform float energy_multiplier = 1.05;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.25;
uniform float cloud_speed = 0.012;
uniform float day_factor : hint_range(0.0, 1.0) = 1.0;
uniform vec3 sun_direction = vec3(0.35, 0.55, -0.75);
uniform vec3 sun_color : source_color = vec3(1.0, 0.96, 0.89);
uniform vec3 horizon_haze_color : source_color = vec3(0.74, 0.81, 0.90);
uniform vec3 zenith_tint_color : source_color = vec3(0.34, 0.52, 0.78);
uniform float haze_strength : hint_range(0.0, 1.0) = 0.42;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = rot * p * 2.06 + vec2(11.3, 7.1);
		a *= 0.50;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 sun_dir = normalize(sun_direction);
	float up = clamp(d.y, 0.0, 1.0);
	float sun_dot = max(dot(d, sun_dir), 0.0);

	// Base sky from equirectangular HDRI panorama (right-side up: v=0 at zenith)
	vec3 base_sky;
	if (use_panorama > 0.5) {
		float az = atan(d.x, d.z) + panorama_yaw_offset;
		vec2 sky_uv = vec2(
			fract(az / (2.0 * PI) + 0.5),
			acos(clamp(d.y, -1.0, 1.0)) / PI
		);
		vec3 pano_a = texture(panorama_tex, sky_uv).rgb;
		vec3 pano_b = texture(panorama_tex_b, sky_uv).rgb;
		vec3 pano = mix(pano_a, pano_b, clamp(panorama_blend, 0.0, 1.0)) * energy_multiplier;
		// Soften overly saturated cobalt zenith in daylight HDRIs with natural Rayleigh gradient
		float rayleigh_mix = smoothstep(0.05, 0.85, up) * mix(0.16, 0.30, day_factor);
		vec3 lift = mix(horizon_haze_color, zenith_tint_color, pow(up, 0.62)) * mix(0.45, 1.25, day_factor);
		base_sky = mix(pano, lift, rayleigh_mix);
	} else {
		base_sky = mix(horizon_haze_color, zenith_tint_color, pow(up, 0.58)) * mix(0.32, 1.15, day_factor);
	}

	// Atmospheric Rayleigh horizon air-mass glow + twilight Belt of Venus
	float horizon_band = pow(1.0 - up, 3.6);
	float low_sun_t = 1.0 - smoothstep(0.18, 0.72, sun_dir.y);
	vec3 dusk_band = mix(vec3(0.46, 0.36, 0.50), sun_color * 1.15, pow(sun_dot, 2.5));
	vec3 haze_col = mix(horizon_haze_color, dusk_band, low_sun_t * 0.45 * day_factor);
	haze_col = mix(haze_col, sun_color, pow(sun_dot, 5.0) * 0.38 * day_factor);
	vec3 sky_col = mix(base_sky, haze_col * mix(0.52, 1.10, day_factor), horizon_band * haze_strength);

	// Physically inspired Henyey-Greenstein Mie forward scattering aureole + crisp soft sun disc
	float clear_sun = smoothstep(0.68, 0.08, cloud_cover) * smoothstep(0.05, 0.35, day_factor);
	float g_mie = 0.76;
	float g2 = g_mie * g_mie;
	float hg = (1.0 - g2) / max(4.0 * PI * pow(1.0 + g2 - 2.0 * g_mie * sun_dot, 1.5), 0.05);
	float mie = (hg * 0.32 + pow(sun_dot, 14.0) * 0.16) * clear_sun;
	float sun_disc = smoothstep(0.9991, 0.9997, sun_dot) * 3.8 * clear_sun;
	sky_col += sun_color * (mie + sun_disc);

	// Drifting perspective-projected procedural cloud layer (cirrus + cumulus)
	if (d.y > 0.015) {
		float plane_scale = 1.0 / (d.y + 0.16);
		vec2 wind_offset = vec2(TIME * cloud_speed, TIME * cloud_speed * 0.38);
		vec2 c_uv = d.xz * plane_scale * 0.72 + wind_offset;
		float n_main = fbm(c_uv);
		float n_detail = fbm(c_uv * 2.4 - wind_offset * 0.7);
		float cloud_field = n_main * 0.72 + n_detail * 0.28;

		// Only layer soft wisps over clear skies; dense overcast fills cleanly
		float thresh = mix(0.70, 0.34, cloud_cover);
		float coverage = smoothstep(thresh, thresh + 0.24, cloud_field);
		float horizon_fade = smoothstep(0.015, 0.22, d.y);
		float cloud_alpha = coverage * horizon_fade * mix(0.32, 0.82, cloud_cover);

		float silver = pow(sun_dot, 6.0) * 0.45 * (1.0 - cloud_cover * 0.45);
		// High-altitude wispy cirrus veil drifting slowly above cumulus deck
		vec2 ci_uv = (d.xz * plane_scale * 0.42) * vec2(1.75, 0.68) + wind_offset * 0.55;
		float cirrus = smoothstep(0.56, 0.84, fbm(ci_uv)) * smoothstep(0.04, 0.26, d.y) * 0.24 * (1.0 - cloud_cover * 0.5);
		vec3 cirrus_col = mix(vec3(0.72, 0.76, 0.82), vec3(1.0, 0.98, 0.95), day_factor) + sun_color * silver * 0.5;
		sky_col = mix(sky_col, cirrus_col, cirrus);

		// Cloud shading: warm silver-lining near sun, cool slate undersides
		vec3 cloud_lit = mix(vec3(0.58, 0.63, 0.70), vec3(0.98, 0.97, 0.94), day_factor) + sun_color * silver;
		vec3 cloud_shadow = mix(vec3(0.18, 0.22, 0.29), vec3(0.46, 0.50, 0.57), day_factor);
		float lit_factor = clamp(n_detail * 1.15 - 0.10 + (1.0 - cloud_cover) * 0.25, 0.0, 1.0);
		vec3 cloud_col = mix(cloud_shadow, cloud_lit, lit_factor);

		sky_col = mix(sky_col, cloud_col, cloud_alpha);
		// Soft horizon mist softening distant mountain-to-sky seam
		float valley_mist = pow(1.0 - clamp(d.y / 0.14, 0.0, 1.0), 2.2) * mix(0.20, 0.48, haze_strength);
		sky_col = mix(sky_col, haze_col * mix(0.52, 1.06, day_factor), valley_mist);
	} else {
		// Soft ground hemisphere bounce for realistic lower-panel car reflections
		vec3 ground_col = horizon_haze_color * mix(0.18, 0.36, day_factor);
		sky_col = mix(sky_col, ground_col, smoothstep(0.015, -0.25, d.y));
	}

	COLOR = max(sky_col, vec3(0.0));
}
