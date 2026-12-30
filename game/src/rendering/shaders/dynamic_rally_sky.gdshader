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
uniform vec3 moon_direction = vec3(-0.34, 0.44, -0.83);
uniform vec3 moon_color : source_color = vec3(0.76, 0.84, 1.0);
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
	vec3 moon_dir = normalize(moon_direction);
	float up = clamp(d.y, 0.0, 1.0);
	float sun_dot = max(dot(d, sun_dir), 0.0);
	float moon_dot = max(dot(d, moon_dir), 0.0);
	float night_factor = 1.0 - smoothstep(0.04, 0.48, day_factor);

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

	// S6.1.1: Replace pitch-black night void with deep luminous indigo sky dome
	vec3 indigo_horizon = vec3(0.115, 0.168, 0.315);
	vec3 indigo_zenith = vec3(0.042, 0.072, 0.188);
	vec3 night_dome = mix(indigo_horizon, indigo_zenith, pow(up, 0.56));
	base_sky = mix(base_sky, night_dome, night_factor * 0.88);

	// Subtle procedural Milky Way dust veil + crisp twinkling starfield at night
	if (night_factor > 0.01 && d.y > 0.02) {
		float clear_night = night_factor * smoothstep(0.78, 0.12, cloud_cover) * smoothstep(0.02, 0.24, d.y);
		if (clear_night > 0.01) {
			// Tilted Milky Way band across zenith
			float mw_plane = abs(dot(d, normalize(vec3(0.58, 0.42, -0.70))));
			float mw_band = exp(-mw_plane * mw_plane * 14.0) * fbm(d.xz / (d.y + 0.35) * 3.8 + vec2(4.2, 9.1));
			base_sky += vec3(0.10, 0.14, 0.24) * mw_band * clear_night * 0.85;

			// Multi-scale crisp starfield on spherical coordinates
			vec2 s_uv = vec2(atan(d.x, d.z) * 48.0, asin(clamp(d.y, -1.0, 1.0)) * 48.0);
			vec2 cell = floor(s_uv);
			vec2 f = fract(s_uv) - 0.5;
			float rnd = hash21(cell);
			if (rnd > 0.968) {
				vec2 offset = vec2(hash21(cell + 17.3), hash21(cell + 31.7)) - 0.5;
				float dist = length(f - offset * 0.65);
				float twinkle = 0.72 + 0.28 * sin(TIME * (1.5 + rnd * 3.0) + rnd * 91.0);
				float star = smoothstep(0.16, 0.015, dist) * smoothstep(0.968, 0.999, rnd) * twinkle;
				vec3 star_tint = mix(vec3(0.72, 0.84, 1.0), vec3(1.0, 0.94, 0.80), hash21(cell + 5.1));
				base_sky += star_tint * star * clear_night * 1.45;
			}
			vec2 s_uv2 = s_uv * 1.9 + vec2(19.4, 7.8);
			vec2 cell2 = floor(s_uv2);
			vec2 f2 = fract(s_uv2) - 0.5;
			float rnd2 = hash21(cell2 + 101.2);
			if (rnd2 > 0.978) {
				float dist2 = length(f2);
				float faint_star = smoothstep(0.14, 0.02, dist2) * smoothstep(0.978, 1.0, rnd2);
				base_sky += vec3(0.80, 0.88, 1.0) * faint_star * clear_night * 0.65;
			}
		}

		// Crisp moon disc + soft atmospheric lunar halo aligned to moon_direction
		float moon_vis = night_factor * smoothstep(0.88, 0.16, cloud_cover) * smoothstep(-0.02, 0.10, moon_dir.y);
		float lunar_halo = pow(moon_dot, 16.0) * 0.28 + pow(moon_dot, 80.0) * 0.42;
		float moon_disc = smoothstep(0.9982, 0.9989, moon_dot);
		float mare = 0.76 + 0.24 * value_noise(d.xy * 110.0 + d.zz * 75.0);
		base_sky += moon_color * (lunar_halo + moon_disc * mare * 2.15) * moon_vis;
	}

	// Atmospheric Rayleigh horizon air-mass glow + twilight Belt of Venus
	float horizon_band = pow(1.0 - up, 3.6);
	float low_sun_t = 1.0 - smoothstep(0.18, 0.72, sun_dir.y);
	vec3 dusk_band = mix(vec3(0.46, 0.36, 0.50), sun_color * 1.15, pow(sun_dot, 2.5));
	vec3 haze_col = mix(horizon_haze_color, dusk_band, low_sun_t * 0.45 * day_factor);
	haze_col = mix(haze_col, sun_color, pow(sun_dot, 5.0) * 0.38 * day_factor);
	haze_col = mix(haze_col, indigo_horizon * 1.12, night_factor * 0.65);
	vec3 sky_col = mix(base_sky, haze_col * mix(0.78, 1.10, day_factor), horizon_band * haze_strength);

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
		// Soft ground hemisphere bounce for realistic lower-panel car reflections (deep indigo at night)
		vec3 ground_col = mix(vec3(0.068, 0.095, 0.165), horizon_haze_color * 0.36, day_factor);
		sky_col = mix(sky_col, ground_col, smoothstep(0.015, -0.25, d.y));
	}

	COLOR = max(sky_col, vec3(0.0));
}
