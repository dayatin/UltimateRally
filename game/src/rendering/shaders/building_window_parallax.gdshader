shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// S4.1.1: gl_compatibility (OpenGL 3.3 / OpenGL ES 3.0) 3D interior-mapped parallax
// building window shader with recessed rooms, Venetian blinds, architectural mullions,
// Schlick Fresnel sky reflections & warm/cool dusk-night interior lighting.

uniform vec3 glass_tint : source_color = vec3(0.18, 0.28, 0.38);
uniform vec3 mullion_color : source_color = vec3(0.16, 0.18, 0.21);
uniform vec3 sky_horizon_color : source_color = vec3(0.64, 0.74, 0.86);
uniform vec3 sky_zenith_color : source_color = vec3(0.24, 0.44, 0.74);
uniform vec2 room_size_m = vec2(3.2, 3.6);
uniform float room_depth : hint_range(0.35, 1.8) = 0.90;
uniform float night_emission_strength : hint_range(0.0, 2.5) = 0.32;
uniform float reflection_strength : hint_range(0.0, 1.2) = 0.72;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_vcolor;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 43.21);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_vcolor = COLOR.rgb;
}

void fragment() {
	vec3 nw = normalize(v_world_normal);
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 view_w = normalize(cam_pos - v_world_pos);

	// World-aligned facade tangent frame (works cleanly on box-mapped & triplanar GLBs)
	vec3 tang_u = (abs(nw.x) > abs(nw.z)) ? vec3(0.0, 0.0, sign(nw.x)) : vec3(-sign(nw.z), 0.0, 0.0);
	vec3 tang_v = vec3(0.0, 1.0, 0.0);
	float face_u = dot(v_world_pos, tang_u) / max(room_size_m.x, 0.5);
	float face_v = v_world_pos.y / max(room_size_m.y, 0.5);

	vec2 cell_id = floor(vec2(face_u, face_v));
	vec2 uv = fract(vec2(face_u, face_v));

	// Architectural mullions & floor spandrel bands
	float m_u = step(uv.x, 0.055) + step(0.945, uv.x);
	float m_v = step(uv.y, 0.12) + step(0.93, uv.y);
	float is_frame = clamp(m_u + m_v, 0.0, 1.0);

	// Per-room deterministic variation (occupancy, lighting warmth, blinds height)
	float r_seed = hash21(cell_id + vec2(11.3, 7.1));
	float r_warm = hash21(cell_id + vec2(29.7, 53.9));
	float r_blind = hash21(cell_id + vec2(71.1, 19.3));
	float room_lit = step(0.32, r_seed);

	// Interior ray-box projection in room-cell tangent space (u, v in [0,1], depth in [0, room_depth])
	vec3 ray_in = vec3(
		-dot(view_w, tang_u),
		-dot(view_w, tang_v),
		max(abs(dot(view_w, nw)), 0.15)
	);
	vec3 p0 = vec3(uv.x, uv.y, 0.0);
	float tx = (ray_in.x > 0.0) ? (1.0 - p0.x) / max(ray_in.x, 0.001) : -p0.x / min(ray_in.x, -0.001);
	float ty = (ray_in.y > 0.0) ? (1.0 - p0.y) / max(ray_in.y, 0.001) : -p0.y / min(ray_in.y, -0.001);
	float tz = room_depth / ray_in.z;
	float t_hit = min(tz, min(tx, ty));
	vec3 hit_p = p0 + ray_in * t_hit;

	// Shade recessed room surfaces (ceiling, floor, side walls, back wall)
	vec3 wall_base = mix(vec3(0.46, 0.44, 0.40), vec3(0.38, 0.44, 0.50), r_warm);
	vec3 room_col = wall_base;
	if (t_hit >= tz - 0.001) {
		// Back wall with subtle framed decor / vertical partition hint
		float back_stripe = 0.88 + 0.12 * sin(hit_p.x * 12.56);
		room_col = wall_base * (0.78 * back_stripe);
	} else if (t_hit >= ty - 0.001) {
		if (ray_in.y > 0.0) {
			// Ceiling with recessed light panel
			float panel = step(0.28, hit_p.x) * step(hit_p.x, 0.72) * step(0.25, hit_p.z / room_depth) * step(hit_p.z / room_depth, 0.75);
			room_col = mix(vec3(0.58, 0.58, 0.56), vec3(0.95, 0.92, 0.84), panel * room_lit);
		} else {
			// Floor (darker hardwood / office carpet)
			room_col = vec3(0.18, 0.16, 0.15);
		}
	} else {
		// Side walls
		room_col = wall_base * 0.68;
	}
	// Recessed depth AO darkening toward back corners
	float depth_ao = mix(1.0, 0.56, clamp(hit_p.z / max(room_depth, 0.1), 0.0, 1.0));
	room_col *= depth_ao;

	// Venetian blinds lowered on ~48% of windows
	float blind_drop = (r_blind > 0.52) ? mix(0.22, 0.62, fract(r_blind * 7.3)) : 0.0;
	float in_blind = step(1.0 - blind_drop, uv.y) * (1.0 - is_frame);
	if (in_blind > 0.5) {
		float slat = 0.78 + 0.22 * sin(uv.y * 95.0);
		vec3 blind_col = vec3(0.68, 0.66, 0.62) * slat;
		room_col = mix(room_col, blind_col, 0.84);
	}

	// Warm residential tungsten vs cool office interior light color
	vec3 light_tint = mix(vec3(1.0, 0.78, 0.48), vec3(0.82, 0.90, 1.0), step(0.58, r_warm));
	vec3 interior_lit = room_col * mix(vec3(0.28, 0.30, 0.34), light_tint, room_lit);

	// Schlick Fresnel sky reflection across outer glass pane
	float ndotv = clamp(dot(nw, view_w), 0.0, 1.0);
	float fresnel = 0.06 + 0.94 * pow(1.0 - ndotv, 5.0);
	vec3 refl_dir = reflect(-view_w, nw);
	vec3 sky_refl = mix(sky_horizon_color, sky_zenith_color, clamp(refl_dir.y * 1.35 + 0.12, 0.0, 1.0));
	vec3 glass_pane = mix(interior_lit * mix(vec3(1.0), glass_tint * 2.2, 0.32), sky_refl, clamp(fresnel * reflection_strength, 0.08, 0.88));

	vec3 final_albedo = mix(glass_pane, mullion_color, is_frame) * clamp(v_vcolor, vec3(0.55), vec3(1.0));
	vec3 final_emission = interior_lit * room_lit * night_emission_strength * (1.0 - is_frame) * (1.0 - in_blind * 0.65);

	ALBEDO = clamp(final_albedo, vec3(0.03), vec3(0.85));
	METALLIC = mix(0.22, 0.78, is_frame);
	ROUGHNESS = mix(0.09, 0.42, is_frame);
	SPECULAR = mix(0.88, 0.45, is_frame);
	EMISSION = clamp(final_emission, vec3(0.0), vec3(1.2));
}
