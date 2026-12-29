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

	// Height-blended >42 deg rocky cliff strata (cos(42) = 0.743) + high ridged outcrops
	float slope_rock = smoothstep(0.78, 0.66, world_n.y);
	float alt_rock = smoothstep(24.0, 46.0, v_world_pos.y) * 0.50;
	float raw_rock = max(slope_rock, alt_rock) * (1.0 - w_road);
	float rock_h_bias = (orm_rock.r - orm_terrain.r) * 0.26 + (n_mid - 0.5) * 0.14;
	float rock_mask = smoothstep(0.32, 0.68, clamp(raw_rock + rock_h_bias * smoothstep(0.05, 0.35, raw_rock), 0.0, 1.0));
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

	// Distance-aware normal relief + crisp close-up micro-pebble detail normal (faded beyond 26m)
	float near_detail_w = (1.0 - smoothstep(6.0, 26.0, cam_dist)) * w_road * (1.0 - puddle_mask * 0.85) * use_textures;
	vec3 detail_nrm = texture(road_normal_tex, uv_road * 2.85).rgb;
	blended_nrm = normalize(mix(blended_nrm, blended_nrm + (detail_nrm - vec3(0.5, 0.5, 1.0)) * 0.55, near_detail_w));
	float nrm_depth = mix(1.52, 0.62, smoothstep(18.0, 95.0, cam_dist));

	// Compat-safe Fresnel sky reflection sheen on wet tarmac & rain puddles (S1.2.2)
	vec3 view_dir_w = normalize(cam_pos - v_world_pos);
	float wet_fresnel = pow(1.0 - clamp(dot(normalize(v_world_normal), view_dir_w), 0.0, 1.0), 4.0);
	vec3 wet_sky_refl = mix(vec3(0.42, 0.50, 0.62), vec3(0.72, 0.78, 0.86), clamp(view_dir_w.y + 0.35, 0.0, 1.0));
	float wet_refl_w = clamp(puddle_mask * (0.16 + wet_fresnel * 0.42) * w_road, 0.0, 0.48);

	ALBEDO = clamp(mix(base_col, wet_sky_refl, wet_refl_w), vec3(0.03), vec3(0.85));
	METALLIC = 0.0;
	ROUGHNESS = clamp(wet_rough, 0.08, 0.98);
	AO = ao_val;
	AO_LIGHT_AFFECT = 0.42;
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), blended_nrm, use_textures * (1.0 - puddle_mask * 0.85));
	NORMAL_MAP_DEPTH = nrm_depth;
	SPECULAR = mix(0.44, 0.84, max(wetness, puddle_mask));
}
