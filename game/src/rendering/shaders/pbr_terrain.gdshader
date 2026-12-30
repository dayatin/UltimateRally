shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 road_albedo : source_color = vec3(0.46, 0.39, 0.30);
uniform vec3 verge_albedo : source_color = vec3(0.30, 0.33, 0.20);
uniform vec3 terrain_albedo : source_color = vec3(0.17, 0.26, 0.13);
uniform vec3 road_tint : source_color = vec3(1.0, 0.98, 0.94);
uniform vec3 verge_tint : source_color = vec3(0.95, 0.94, 0.88);
uniform vec3 terrain_tint : source_color = vec3(0.92, 0.96, 0.88);
uniform vec3 rock_tint : source_color = vec3(0.88, 0.88, 0.86);

uniform sampler2D road_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_orm_tex : filter_linear_mipmap, repeat_enable;

uniform sampler2D verge_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D verge_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D verge_orm_tex : filter_linear_mipmap, repeat_enable;

uniform sampler2D terrain_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D terrain_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D terrain_orm_tex : filter_linear_mipmap, repeat_enable;

uniform sampler2D rock_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_orm_tex : filter_linear_mipmap, repeat_enable;

uniform float road_roughness : hint_range(0.1, 1.0) = 0.84;
uniform float terrain_roughness : hint_range(0.2, 1.0) = 0.92;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float use_textures : hint_range(0.0, 1.0) = 1.0;
uniform float triplanar_sharpness : hint_range(1.0, 8.0) = 4.5;
uniform float macro_breakup_strength : hint_range(0.0, 1.0) = 0.65;
uniform float height_blend_depth : hint_range(0.04, 0.35) = 0.14;
uniform float snowline_altitude_m = 999.0;
uniform vec3 snow_tint : source_color = vec3(0.75, 0.79, 0.86);
uniform float is_paved_road : hint_range(0.0, 1.0) = 0.0;
uniform float is_urban_circuit : hint_range(0.0, 1.0) = 0.0;
uniform float double_yellow_center : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec2 v_road_uv;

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

// Shared dual-scale UV rotation helper keeps albedo, normal, and ORM locked during anti-tiling
vec2 rot_uv(vec2 uv, float rot_scale) {
	return vec2(uv.x * 0.866 - uv.y * 0.5, uv.x * 0.5 + uv.y * 0.866) * rot_scale + vec2(0.37, 0.61);
}

float antitile_weight(vec2 uv) {
	return smoothstep(0.25, 0.75, value_noise(uv * 0.35)) * 0.45;
}

vec3 sample_dual_rgb(sampler2D tex, vec2 uv, vec2 uv2, float w) {
	return mix(texture(tex, uv).rgb, texture(tex, uv2).rgb, w);
}

// 2-octave macro fBM breakup eliminates visible tiling across 140m valley walls (S3.1.2)
float macro_fbm(vec2 p) {
	float v0 = value_noise(p);
	float v1 = value_noise(p * 2.13 + vec2(31.7, -19.4));
	return v0 * 0.64 + v1 * 0.36;
}

// Triplanar projection eliminates vertical UV stretching on steep cliffs, slopes, and incised gullies
vec3 sample_triplanar_rgb(sampler2D tex, vec3 wp, vec3 n_abs, float uv_scale) {
	vec3 cx = texture(tex, wp.zy * uv_scale).rgb;
	vec3 cy = texture(tex, wp.xz * uv_scale).rgb;
	vec3 cz = texture(tex, wp.xy * uv_scale).rgb;
	return cx * n_abs.x + cy * n_abs.y + cz * n_abs.z;
}

// Slope-blended dual-scale + triplanar sampler: crisp planar dual-scale on flats, zero-stretch triplanar on slopes
vec3 sample_terrain_triplanar_rgb(sampler2D tex, vec3 wp, vec2 uv_p, vec2 uv_p2, float dual_w, vec3 n_abs, float slope_tri_w, float tri_scale) {
	vec3 planar_c = sample_dual_rgb(tex, uv_p, uv_p2, dual_w);
	if (slope_tri_w <= 0.01) {
		return planar_c;
	}
	vec3 tri_c = sample_triplanar_rgb(tex, wp, n_abs, tri_scale);
	return mix(planar_c, tri_c, slope_tri_w);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_road_uv = UV;
}

void fragment() {
	float w_road = COLOR.r;
	float w_verge = COLOR.g;
	float w_terrain = COLOR.b;
	// Organic edge break-up eliminates razor-straight road-to-verge vertex-splat transitions
	float edge_noise = (value_noise(v_world_pos.xz * 0.42 + vec2(7.3, -4.1)) - 0.5) * 0.28;
	w_road = smoothstep(0.18, 0.88, clamp(w_road + edge_noise * (1.0 - step(0.95, w_road)), 0.0, 1.0));
	float w_sum = max(w_road + w_verge + w_terrain, 0.001);
	w_road /= w_sum;
	w_verge /= w_sum;
	w_terrain /= w_sum;

	// Multi-scale macro noise breakup in world space (eliminates tiling on distant slopes)
	float n_macro = macro_fbm(v_world_pos.xz * 0.022);
	float n_mid = value_noise(v_world_pos.xz * 0.24);

	// Distance from camera (used for distant anti-tiling cross-fade and normal relief)
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cam_dist = length(cam_pos - v_world_pos);
	float dist_macro_w = smoothstep(32.0, 120.0, cam_dist) * macro_breakup_strength;

	// Balanced triplanar weights for steep slopes, cliff faces & incised gullies
	vec3 world_n = normalize(v_world_normal);
	vec3 n_abs = pow(abs(world_n), vec3(triplanar_sharpness));
	n_abs /= max(n_abs.x + n_abs.y + n_abs.z, 0.001);
	float slope_tri_w = smoothstep(0.92, 0.72, world_n.y);

	// Road uses spline-aligned metric UVs (no curve stretching); outer terrain uses world XZ + slope triplanar
	vec2 uv_road = v_road_uv * 0.24;
	vec2 uv_verge = v_world_pos.xz * 0.20;
	vec2 uv_terrain = v_world_pos.xz * 0.14;

	// Prime non-integer anti-tiling ratios keep texel density crisp without blurry low-freq patches
	vec2 uv_road2 = rot_uv(uv_road, 0.57);
	vec2 uv_verge2 = rot_uv(uv_verge, 0.63);
	vec2 uv_terrain2 = rot_uv(uv_terrain, 0.61);

	float m_road = antitile_weight(uv_road);
	float m_verge = antitile_weight(uv_verge);
	float m_terrain = antitile_weight(uv_terrain);

	vec3 col_road = sample_dual_rgb(road_albedo_tex, uv_road, uv_road2, m_road) * road_tint;
	// Third low-frequency macro road layer breaks up visible gravel/sand/asphalt repetition down long straights
	float m_road_far = smoothstep(0.32, 0.78, value_noise(v_world_pos.xz * 0.048 + vec2(-11.4, 23.7)));
	vec2 uv_road_macro = rot_uv(uv_road * 0.37, 1.0);
	col_road = mix(col_road, texture(road_albedo_tex, uv_road_macro).rgb * road_tint * mix(0.88, 1.08, n_macro), m_road_far * 0.34);

	vec3 col_verge = sample_terrain_triplanar_rgb(verge_albedo_tex, v_world_pos, uv_verge, uv_verge2, m_verge, n_abs, slope_tri_w, 0.18) * verge_tint;
	vec3 col_terrain = sample_terrain_triplanar_rgb(terrain_albedo_tex, v_world_pos, uv_terrain, uv_terrain2, m_terrain, n_abs, slope_tri_w, 0.13) * terrain_tint;
	// Distant macro-scale cross-fade eliminates hillside texture repetition beyond 32m
	if (dist_macro_w > 0.01) {
		vec3 col_terrain_far = texture(terrain_albedo_tex, rot_uv(uv_terrain * 0.33, 1.0)).rgb * terrain_tint;
		col_terrain = mix(col_terrain, col_terrain_far, dist_macro_w * 0.45);
	}
	vec3 col_rock = sample_triplanar_rgb(rock_albedo_tex, v_world_pos, n_abs, 0.14) * rock_tint;
	// Geological sedimentary strata banding on steep cliff walls and outcrops
	float strata_warp = macro_fbm(v_world_pos.xz * 0.028) * 4.2;
	float strata_band = sin((v_world_pos.y + strata_warp) * 0.85) * 0.5 + 0.5;
	float strata_fine = sin((v_world_pos.y * 2.35 + strata_warp * 1.4)) * 0.5 + 0.5;
	col_rock *= mix(0.76, 1.16, strata_band * 0.68 + strata_fine * 0.32);

	vec3 nrm_road = sample_dual_rgb(road_normal_tex, uv_road, uv_road2, m_road);
	vec3 nrm_verge = sample_terrain_triplanar_rgb(verge_normal_tex, v_world_pos, uv_verge, uv_verge2, m_verge, n_abs, slope_tri_w, 0.18);
	vec3 nrm_terrain = sample_terrain_triplanar_rgb(terrain_normal_tex, v_world_pos, uv_terrain, uv_terrain2, m_terrain, n_abs, slope_tri_w, 0.13);
	vec3 nrm_rock = sample_triplanar_rgb(rock_normal_tex, v_world_pos, n_abs, 0.14);

	vec3 orm_road = sample_dual_rgb(road_orm_tex, uv_road, uv_road2, m_road);
	vec3 orm_verge = sample_terrain_triplanar_rgb(verge_orm_tex, v_world_pos, uv_verge, uv_verge2, m_verge, n_abs, slope_tri_w, 0.18);
	vec3 orm_terrain = sample_terrain_triplanar_rgb(terrain_orm_tex, v_world_pos, uv_terrain, uv_terrain2, m_terrain, n_abs, slope_tri_w, 0.13);
	vec3 orm_rock = sample_triplanar_rgb(rock_orm_tex, v_world_pos, n_abs, 0.14);

	// Height-blended splat boundaries using layer AO/cavity height + micro-noise (S3.1.2)
	float n_edge = value_noise(v_world_pos.xz * 0.90) * 0.30;
	float h_road = w_road + (orm_road.r * 0.28 + n_edge * 0.45) * smoothstep(0.02, 0.24, w_road);
	float h_verge = w_verge + (orm_verge.r * 0.26 + n_edge * 0.42) * smoothstep(0.02, 0.24, w_verge);
	float h_terrain = w_terrain + (orm_terrain.r * 0.26 + (0.30 - n_edge) * 0.45) * smoothstep(0.02, 0.24, w_terrain);
	float h_cut = max(h_road, max(h_verge, h_terrain)) - height_blend_depth;
	w_road = max(h_road - h_cut, 0.0);
	w_verge = max(h_verge - h_cut, 0.0);
	w_terrain = max(h_terrain - h_cut, 0.0);
	float hw_sum = max(w_road + w_verge + w_terrain, 0.001);
	w_road /= hw_sum;
	w_verge /= hw_sum;
	w_terrain /= hw_sum;

	// Height-blended >42 deg rocky cliff strata (cos(42) = 0.743) + high ridged outcrops (S4.1.4 pumice/snow/rock contrast)
	float slope_rock = smoothstep(0.78, 0.64, world_n.y);
	float alt_rock = smoothstep(24.0, 46.0, v_world_pos.y) * 0.52;
	float raw_rock = max(slope_rock, alt_rock) * (1.0 - w_road);
	float rock_h_bias = (orm_rock.r - orm_terrain.r) * 0.34 + (n_mid - 0.5) * 0.16;
	float rock_mask = smoothstep(0.30, 0.66, clamp(raw_rock + rock_h_bias * smoothstep(0.05, 0.35, raw_rock), 0.0, 1.0));
	col_terrain = mix(col_terrain, col_rock, rock_mask);
	nrm_terrain = mix(nrm_terrain, nrm_rock, rock_mask);
	orm_terrain = mix(orm_terrain, orm_rock, rock_mask);

	// Height-blended Alpine snowline on gentle high slopes (sheds off >42 deg cliffs; clamped <= 0.78 linear)
	float snow_alt = smoothstep(snowline_altitude_m, snowline_altitude_m + 20.0, v_world_pos.y + (n_macro - 0.5) * 10.0);
	float snow_slope = smoothstep(0.66, 0.84, world_n.y);
	float snow_mask = clamp(snow_alt * snow_slope * (1.0 - w_road), 0.0, 1.0);
	if (snow_mask > 0.01) {
		float snow_hb = smoothstep(0.28, 0.72, clamp(snow_mask + (0.5 - orm_terrain.r) * 0.24, 0.0, 1.0));
		col_terrain = mix(col_terrain, clamp(snow_tint * mix(0.92, 1.04, n_macro), vec3(0.03), vec3(0.78)), snow_hb);
		orm_terrain = mix(orm_terrain, vec3(0.92, 0.66, 0.0), snow_hb);
	}

	// Organic soil/loam patches break up hillside grass into rich natural variation
	float n_soil = value_noise(v_world_pos.xz * 0.042 + vec2(17.3, -9.1));
	float soil_patch = smoothstep(0.46, 0.78, n_soil) * w_terrain * (1.0 - rock_mask) * 0.58;
	col_terrain = mix(col_terrain, col_verge * 0.92, soil_patch);
	nrm_terrain = mix(nrm_terrain, nrm_verge, soil_patch * 0.65);

	// Hillside erosion runoff streaks on mid-steep slopes (exposed earth & fine scree)
	float mid_slope = smoothstep(0.95, 0.80, v_world_normal.y) * smoothstep(0.52, 0.74, v_world_normal.y) * (1.0 - w_road);
	float n_erosion = value_noise(vec2(v_world_pos.x * 0.14, v_world_pos.z * 0.14 + v_world_pos.y * 0.35));
	float erosion_mask = mid_slope * smoothstep(0.48, 0.76, n_erosion) * 0.62;
	col_terrain = mix(col_terrain, col_rock * 0.84, erosion_mask);

	// Authentic rally roadbed wear: compacted dual tyre tracks (+-1.25m), eroded pothole wear, edge berm & drainage ditch
	// Aligned to 4.2.1 widened road half-widths (5.2–6.0m)
	float edge_jitter = (n_edge - 0.17) * 1.15;
	float abs_lat = abs(v_road_uv.x) + edge_jitter * (1.0 - smoothstep(0.0, 2.4, abs(v_road_uv.x)));
	float rut_track = exp(-pow((abs_lat - 1.25) / 0.56, 2.0)) * w_road;
	float center_loose = exp(-pow(abs_lat / 0.55, 2.0)) * w_road;
	float edge_berm = exp(-pow((abs_lat - 5.15) / 0.68, 2.0));
	float ditch_drain = exp(-pow((abs_lat - 6.45) / 0.92, 2.0)) * w_verge;
	float n_pebble = value_noise(v_world_pos.xz * 2.4);
	// Organic loose gravel/dust spill transitioning roadbed into inner shoulder verge
	float shoulder_spill = exp(-pow((abs(v_road_uv.x) - 5.60) / 1.40, 2.0)) * w_verge * smoothstep(0.28, 0.72, n_mid + n_edge * 0.4);
	col_verge = mix(col_verge, col_road * 0.96, shoulder_spill * 0.48);
	// Localized surface wear & eroded depression patches along compacted tyre lines
	float wear_patch = smoothstep(0.54, 0.80, value_noise(vec2(v_road_uv.x * 0.85, v_road_uv.y * 0.19 + 4.2))) * rut_track;
	// Tyre tracks slightly darker & smoother; center spine & edge berm hold brighter loose gravel
	col_road *= mix(1.0, 0.73, rut_track * 0.82);
	col_road *= mix(1.0, 0.78, wear_patch * 0.70);
	col_road *= mix(1.0, 1.07, center_loose * (0.55 + n_pebble * 0.45));
	col_road = mix(col_road, col_road * 1.12 + vec3(0.03, 0.025, 0.018), edge_berm * (0.35 + n_pebble * 0.25) * w_road);
	col_road *= mix(0.92, 1.06, n_pebble);
	// Drainage ditch retains damp darker silt along shoulder trough
	col_verge *= mix(1.0, 0.72, ditch_drain * 0.85);

	// S3.2.1: Paved asphalt/concrete road microdetails (tar cracks, rubber wear, chipped markings,
	// FIA apex kerbs, manholes, gutter drain grates, bridge expansion joints & cat's-eye studs)
	float road_metal = 0.0;
	float road_rough_override = -1.0;
	vec3 road_emission = vec3(0.0);
	if (is_paved_road > 0.5 && w_road > 0.05) {
		float lat_m = v_road_uv.x;
		float abs_l = abs(lat_m);
		float lon_m = v_road_uv.y;
		float chip_n = value_noise(v_world_pos.xz * 3.8 + vec2(5.1, -2.7));

		// 1. Rubber racing-line wear & polished tyre tracks
		float race_lane = (exp(-pow((abs_l - 1.55) / 0.62, 2.0)) + exp(-pow((abs_l - 3.35) / 0.58, 2.0)) * is_urban_circuit) * w_road;
		float rubber_var = smoothstep(0.28, 0.78, value_noise(vec2(lat_m * 0.5, lon_m * 0.045)));
		float rubber_w = clamp(race_lane * (0.45 + 0.55 * rubber_var), 0.0, 1.0);
		col_road *= mix(1.0, 0.76, rubber_w * 0.65);

		// 2. Sealed tar cracks (tar snakes) meandering across aged asphalt
		float crack_warp = value_noise(v_world_pos.xz * 0.48) * 2.4;
		float crack_a = 1.0 - smoothstep(0.0, 0.055, abs(fract((lon_m * 0.085 + crack_warp * 0.25)) - 0.5));
		float crack_b = 1.0 - smoothstep(0.0, 0.045, abs(fract((lat_m * 0.24 + crack_warp * 0.35)) - 0.5));
		float tar_crack = max(crack_a, crack_b * 0.75) * smoothstep(0.35, 0.72, n_mid) * w_road;
		col_road = mix(col_road, vec3(0.055, 0.058, 0.064), tar_crack * 0.82);

		// 3. Faded / chipped road markings (NYC double-yellow center, dashed white center, edge lines)
		float dash_on = step(0.42, fract(lon_m / 9.0));
		float center_white = (1.0 - smoothstep(0.055, 0.085, abs_l)) * dash_on * (1.0 - double_yellow_center);
		float dbl_yellow = (1.0 - smoothstep(0.045, 0.070, abs(abs_l - 0.14))) * double_yellow_center;
		float edge_line = (1.0 - smoothstep(0.055, 0.085, abs(abs_l - 4.55))) * (1.0 - is_urban_circuit * 0.25);
		float paint_chip = smoothstep(0.24, 0.68, chip_n) * (1.0 - rubber_w * 0.35);
		vec3 mark_white = vec3(0.76, 0.77, 0.75);
		vec3 mark_yellow = vec3(0.78, 0.60, 0.14);
		col_road = mix(col_road, mark_white, clamp((center_white + edge_line) * paint_chip * 0.82 * w_road, 0.0, 0.85));
		col_road = mix(col_road, mark_yellow, clamp(dbl_yellow * paint_chip * 0.86 * w_road, 0.0, 0.88));

		// S6.2.2: Glass-bead retroreflective return on lane lines (visible >= 120 m in headlights)
		float line_cam_d = length(CAMERA_POSITION_WORLD - v_world_pos);
		float line_vis = smoothstep(168.0, 22.0, line_cam_d) * smoothstep(2.0, 14.0, line_cam_d);
		float white_line_mask = clamp((center_white + edge_line) * paint_chip * w_road, 0.0, 1.0);
		float yellow_line_mask = clamp(dbl_yellow * paint_chip * w_road, 0.0, 1.0);
		road_emission += vec3(0.84, 0.87, 0.92) * white_line_mask * line_vis * 0.24;
		road_emission += vec3(0.95, 0.72, 0.18) * yellow_line_mask * line_vis * 0.28;

		// 4. FIA red/white apex kerbs along circuit edges in corner sectors
		float kerb_sector = smoothstep(0.52, 0.76, value_noise(vec2(lon_m * 0.014, 3.1)));
		float kerb_band = smoothstep(4.78, 4.86, abs_l) * (1.0 - smoothstep(5.32, 5.42, abs_l)) * kerb_sector * w_road;
		if (kerb_band > 0.02) {
			float kerb_stripe = step(0.5, fract(lon_m / 1.6));
			vec3 kerb_col = mix(vec3(0.76, 0.12, 0.10), vec3(0.80, 0.80, 0.78), kerb_stripe);
			col_road = mix(col_road, kerb_col * mix(0.84, 1.0, chip_n), kerb_band * 0.90);
		}

		// 5. Bridge / viaduct steel expansion joints every 90m
		float exp_d = abs(fract(lon_m / 90.0) - 0.5) * 90.0;
		float exp_joint = (1.0 - smoothstep(0.08, 0.14, exp_d)) * step(abs_l, 4.95) * w_road;
		if (exp_joint > 0.02) {
			float teeth = step(0.5, fract(lat_m * 6.0));
			col_road = mix(col_road, mix(vec3(0.11, 0.12, 0.13), vec3(0.24, 0.25, 0.27), teeth), exp_joint * 0.90);
			road_metal = max(road_metal, exp_joint * 0.55);
			road_rough_override = mix(0.55, 0.36, exp_joint);
		}

		// 6. Urban cast-iron manholes (every 48m) & slotted gutter storm drain grates (every 32m)
		if (is_urban_circuit > 0.5) {
			float mh_lon = (fract(lon_m / 48.0) - 0.5) * 48.0;
			float mh_dist = length(vec2(lat_m - 2.15, mh_lon));
			float mh_mask = (1.0 - smoothstep(0.38, 0.44, mh_dist)) * w_road;
			if (mh_mask > 0.02) {
				float mh_ring = smoothstep(0.32, 0.38, mh_dist);
				float mh_grid = step(0.5, fract(lat_m * 14.0)) * step(0.5, fract(lon_m * 14.0));
				vec3 iron_col = mix(vec3(0.14, 0.15, 0.16), vec3(0.24, 0.25, 0.26), mh_grid * 0.6 + mh_ring * 0.4);
				col_road = mix(col_road, iron_col, mh_mask * 0.92);
				road_metal = max(road_metal, mh_mask * 0.58);
				road_rough_override = 0.42;
			}
			float gr_lon = abs((fract(lon_m / 32.0) - 0.5) * 32.0);
			float gr_mask = (1.0 - smoothstep(0.36, 0.42, gr_lon)) * smoothstep(4.62, 4.70, abs_l) * (1.0 - smoothstep(5.16, 5.24, abs_l)) * w_road;
			if (gr_mask > 0.02) {
				float slots = step(0.42, fract(lon_m * 16.0));
				col_road = mix(col_road, mix(vec3(0.04, 0.04, 0.05), vec3(0.22, 0.23, 0.25), slots), gr_mask * 0.94);
				road_metal = max(road_metal, gr_mask * 0.50);
			}
		}

		// 7. Retroreflective cat's-eye road studs (centerline every 12m, shoulders every 16m)
		float stud_c_lon = abs((fract(lon_m / 12.0) - 0.5) * 12.0);
		float stud_c = (1.0 - smoothstep(0.055, 0.085, abs_l)) * (1.0 - smoothstep(0.06, 0.095, stud_c_lon)) * w_road;
		float stud_e_lon = abs((fract(lon_m / 16.0) - 0.5) * 16.0);
		float stud_e = (1.0 - smoothstep(0.055, 0.085, abs(abs_l - 4.55))) * (1.0 - smoothstep(0.06, 0.095, stud_e_lon)) * w_road;
		if (stud_c > 0.05 || stud_e > 0.05) {
			float stud_cam_d = length(CAMERA_POSITION_WORLD - v_world_pos);
			float stud_vis = smoothstep(165.0, 18.0, stud_cam_d) * mix(0.65, 1.35, smoothstep(12.0, 65.0, stud_cam_d));
			col_road = mix(col_road, vec3(0.75, 0.72, 0.65), max(stud_c, stud_e) * 0.85);
			road_emission += (vec3(0.98, 0.76, 0.24) * stud_c * 0.95 + vec3(0.86, 0.92, 1.0) * stud_e * 0.82) * stud_vis;
		}
		if (tar_crack > 0.2) {
			road_rough_override = 0.26;
		}
	}

	// Fallback procedural blend if textures disabled
	vec3 proc_col = (road_albedo * w_road + verge_albedo * w_verge + terrain_albedo * w_terrain) * mix(0.88, 1.12, n_mid);
	vec3 tex_col = col_road * w_road + col_verge * w_verge + col_terrain * w_terrain;
	vec3 base_col = mix(proc_col, tex_col, use_textures);

	// Rich macro color breakup so distant hills look natural and unrepeated
	base_col *= mix(0.78, 1.14, n_macro);

	vec3 blended_nrm = normalize(nrm_road * w_road + nrm_verge * w_verge + nrm_terrain * w_terrain);
	vec3 blended_orm = orm_road * w_road + orm_verge * w_verge + orm_terrain * w_terrain;

	float base_rough = mix(mix(terrain_roughness, road_roughness, w_road), blended_orm.g * 0.72 + mix(terrain_roughness, road_roughness, w_road) * 0.28, use_textures);
	base_rough = mix(base_rough, base_rough * 0.80, rut_track * 0.62);
	base_rough = clamp(base_rough + (n_pebble - 0.5) * 0.14 * w_road, 0.12, 0.98);

	// Micro-height crevice AO darkening adds physical stone/rut cavity depth
	float ao_val = mix(1.0, clamp(blended_orm.r, 0.30, 1.0), use_textures);
	float ao_crevice = mix(0.76, 1.0, smoothstep(0.28, 0.88, ao_val));
	base_col *= ao_crevice;

	// Physically based rain wetness & specular puddles in wheel ruts, wear depressions, drainage ditches, and low spots
	float puddle_noise = smoothstep(0.40, 0.70, n_mid * 0.65 + n_macro * 0.25 + rut_track * 0.25 + wear_patch * 0.35 + ditch_drain * 0.45);
	float puddle_mask = puddle_noise * max(wetness, ditch_drain * 0.22);
	base_col *= mix(1.0, 0.56, max(wetness * 0.7, puddle_mask));
	float wet_rough = mix(base_rough, 0.10, max(wetness * 0.60, puddle_mask));

	// Distance-aware normal relief + crisp close-up aggregate / micro-pebble detail normal (faded beyond 26m)
	float near_detail_w = (1.0 - smoothstep(6.0, 26.0, cam_dist)) * w_road * (1.0 - puddle_mask * 0.85) * use_textures;
	float detail_scale = mix(2.85, 4.35, is_paved_road);
	vec3 detail_nrm = texture(road_normal_tex, uv_road * detail_scale).rgb;
	blended_nrm = normalize(mix(blended_nrm, blended_nrm + (detail_nrm - vec3(0.5, 0.5, 1.0)) * mix(0.55, 0.72, is_paved_road), near_detail_w));
	float nrm_depth = mix(1.52, 0.62, smoothstep(18.0, 95.0, cam_dist));

	// S6.3.1: Animated raindrop concentric puddle ripples (0 samplers, gl_compatibility safe)
	if (puddle_mask > 0.16 && wetness > 0.12 && cam_dist < 48.0) {
		vec2 rip_uv = v_world_pos.xz * 1.45;
		vec2 rip_cell = floor(rip_uv);
		vec2 rip_f = fract(rip_uv) - 0.5;
		float rip_seed = fract(sin(dot(rip_cell, vec2(127.1, 311.7))) * 43758.5453);
		float rip_t = fract(TIME * (1.25 + rip_seed * 0.55) + rip_seed * 7.3);
		vec2 rip_c = (vec2(rip_seed, fract(rip_seed * 19.3)) - 0.5) * 0.48;
		vec2 rip_dvec = rip_f - rip_c;
		float rip_d = length(rip_dvec);
		float ripple_ring = sin((rip_d - rip_t * 0.46) * 52.0) * exp(-abs(rip_d - rip_t * 0.46) * 16.0) * (1.0 - rip_t);
		float rip_w = smoothstep(48.0, 8.0, cam_dist) * puddle_mask * wetness * 0.34;
		blended_nrm = normalize(blended_nrm + vec3(rip_dvec * ripple_ring * rip_w, 0.0));
	}

	// Compat-safe Fresnel sky reflection sheen on wet tarmac & rain puddles (S1.2.2 + S3.2.1)
	vec3 view_dir_w = normalize(cam_pos - v_world_pos);
	float wet_fresnel = pow(1.0 - clamp(dot(normalize(v_world_normal), view_dir_w), 0.0, 1.0), 4.0);
	vec3 wet_sky_refl = mix(vec3(0.42, 0.50, 0.62), vec3(0.72, 0.78, 0.86), clamp(view_dir_w.y + 0.35, 0.0, 1.0));
	float wet_refl_w = clamp(puddle_mask * (0.16 + wet_fresnel * 0.42) * w_road, 0.0, 0.48);

	float final_rough = (road_rough_override > 0.0) ? min(wet_rough, road_rough_override) : wet_rough;
	ALBEDO = clamp(mix(base_col, wet_sky_refl, wet_refl_w), vec3(0.03), vec3(0.85));
	METALLIC = clamp(road_metal, 0.0, 0.75);
	ROUGHNESS = clamp(final_rough, 0.08, 0.98);
	EMISSION = road_emission * (0.65 + 0.55 * wet_fresnel);
	AO = ao_val;
	AO_LIGHT_AFFECT = 0.42;
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), blended_nrm, use_textures * (1.0 - puddle_mask * 0.85));
	NORMAL_MAP_DEPTH = nrm_depth;
	SPECULAR = mix(0.44, 0.84, max(wetness, puddle_mask));
}
