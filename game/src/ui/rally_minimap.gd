class_name RallyMinimap
extends Control

var _track_points: PackedVector2Array = PackedVector2Array()
var _track_curvatures: PackedFloat32Array = PackedFloat32Array()
var _opponent_points: PackedVector2Array = PackedVector2Array()
var _start_finish_pos: Vector2 = Vector2(-9999.0, -9999.0)
var _has_start_finish: bool = false
var _danger_marker_count: int = 0
var _active_surface_label: String = "GRAVEL"


func _init() -> void:
	custom_minimum_size = Vector2(168.0, 168.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_track(
	spline: RoadSplineGenerator,
	current_dist_m: float,
	car_world_pos: Vector3,
	car_forward: Vector3,
	opponent_world_positions: Array[Vector3] = []
) -> void:
	if spline == null:
		return
	var fwd_xz: Vector2 = Vector2(car_forward.x, car_forward.z)
	if fwd_xz.length_squared() < 1e-4:
		fwd_xz = Vector2(0.0, -1.0)
	else:
		fwd_xz = fwd_xz.normalized()
	var right_xz: Vector2 = Vector2(-fwd_xz.y, fwd_xz.x)

	var origin_px: Vector2 = Vector2(size.x * 0.5, size.y * 0.72)
	var meters_to_px: float = 0.58

	var pts: PackedVector2Array = PackedVector2Array()
	var curvs: PackedFloat32Array = PackedFloat32Array()
	var danger_cnt: int = 0
	var start_d: float = (current_dist_m - 35.0) if spline.closed_loop else maxf(current_dist_m - 35.0, 0.0)
	var end_d: float = current_dist_m + 210.0
	var d: float = start_d
	while d <= end_d:
		var s: SplineSample = spline.sample_at_distance(d)
		var rel: Vector2 = Vector2(s.position.x - car_world_pos.x, s.position.z - car_world_pos.z)
		var local_x: float = rel.dot(right_xz) * meters_to_px
		var local_y: float = -rel.dot(fwd_xz) * meters_to_px
		pts.append(origin_px + Vector2(local_x, local_y))
		curvs.append(absf(s.curvature))
		if d > current_dist_m + 10.0 and absf(s.curvature) >= 0.015:
			danger_cnt += 1
		d += 10.0
	_track_points = pts
	_track_curvatures = curvs
	_danger_marker_count = danger_cnt

	# Start/Finish line marker for closed-loop circuits
	_has_start_finish = false
	if spline.closed_loop and spline.loop_length_m > 0.0:
		var sf_s: SplineSample = spline.sample_at_distance(0.0)
		var rel_sf: Vector2 = Vector2(sf_s.position.x - car_world_pos.x, sf_s.position.z - car_world_pos.z)
		var sf_local: Vector2 = origin_px + Vector2(rel_sf.dot(right_xz) * meters_to_px, -rel_sf.dot(fwd_xz) * meters_to_px)
		_start_finish_pos = sf_local
		_has_start_finish = true

	var cur_s: SplineSample = spline.sample_at_distance(current_dist_m)
	_active_surface_label = _surface_to_label(cur_s.surface_type)

	var opps: PackedVector2Array = PackedVector2Array()
	for op: Vector3 in opponent_world_positions:
		var rel_o: Vector2 = Vector2(op.x - car_world_pos.x, op.z - car_world_pos.z)
		var ox: float = rel_o.dot(right_xz) * meters_to_px
		var oy: float = -rel_o.dot(fwd_xz) * meters_to_px
		opps.append(origin_px + Vector2(ox, oy))
	_opponent_points = opps
	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var header_h: float = 24.0
	var map_clip: Rect2 = Rect2(Vector2(6.0, header_h + 2.0), Vector2(size.x - 12.0, size.y - header_h - 8.0))
	draw_rect(rect, Color(0.04, 0.06, 0.09, 0.80), true)
	draw_rect(rect, Color(0.32, 0.38, 0.48, 0.85), false, 1.8)

	# Clip-safe road ribbon draw kept strictly below header bar so it never overlaps labels
	if _track_points.size() >= 2:
		var clipped: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in _track_points:
			if map_clip.has_point(p):
				clipped.append(p)
		if clipped.size() >= 2:
			draw_polyline(clipped, Color(0.10, 0.12, 0.15, 0.95), 9.0, true)
			draw_polyline(clipped, Color(0.88, 0.82, 0.70, 0.94), 5.0, true)
		# Highlight tight upcoming corners with amber/red apex markers
		for idx: int in range(mini(_track_points.size(), _track_curvatures.size())):
			var curv: float = _track_curvatures[idx]
			if curv >= 0.015 and map_clip.has_point(_track_points[idx]):
				var col: Color = Color(1.0, 0.22, 0.16, 0.95) if curv >= 0.022 else Color(1.0, 0.72, 0.14, 0.92)
				draw_circle(_track_points[idx], 3.4, col)

	# Start/Finish line marker on closed-loop circuits
	if _has_start_finish and map_clip.has_point(_start_finish_pos):
		draw_rect(Rect2(_start_finish_pos - Vector2(6.0, 2.5), Vector2(12.0, 5.0)), Color(1.0, 1.0, 1.0, 0.96), true)
		draw_rect(Rect2(_start_finish_pos - Vector2(6.0, 2.5), Vector2(6.0, 2.5)), Color(0.06, 0.08, 0.10, 0.96), true)
		draw_rect(Rect2(_start_finish_pos, Vector2(6.0, 2.5)), Color(0.06, 0.08, 0.10, 0.96), true)

	# Opponent markers
	for op: Vector2 in _opponent_points:
		if map_clip.has_point(op):
			draw_circle(op, 4.4, Color(0.04, 0.06, 0.09, 0.85))
			draw_circle(op, 3.4, Color(0.24, 0.80, 1.0, 0.96))

	# Player directional chevron with subtle dark outline
	var p_pos: Vector2 = Vector2(size.x * 0.5, size.y * 0.72)
	var tri: PackedVector2Array = PackedVector2Array([
		p_pos + Vector2(0.0, -8.5),
		p_pos + Vector2(6.8, 6.2),
		p_pos + Vector2(0.0, 2.6),
		p_pos + Vector2(-6.8, 6.2),
	])
	draw_colored_polygon(tri, Color(0.98, 0.18, 0.14, 1.0))
	draw_polyline(tri, Color(0.04, 0.05, 0.08, 0.90), 1.0, true)

	# Dedicated translucent header bar prevents road/label overlap on all tracks
	draw_rect(Rect2(Vector2(1.0, 1.0), Vector2(size.x - 2.0, header_h - 1.0)), Color(0.03, 0.05, 0.08, 0.90), true)
	draw_line(Vector2(1.0, header_h), Vector2(size.x - 1.0, header_h), Color(0.28, 0.34, 0.42, 0.70), 1.0)
	var font: Font = ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(8.0, 16.0), "STAGE MAP", HORIZONTAL_ALIGNMENT_LEFT, 76.0, 10, Color(0.76, 0.82, 0.90, 0.92))
		draw_string(font, Vector2(size.x - 68.0, 16.0), _active_surface_label, HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 10, Color(0.98, 0.82, 0.36, 0.96))


func get_track_point_count() -> int:
	return _track_points.size()


func get_danger_marker_count() -> int:
	return _danger_marker_count


func get_surface_label() -> String:
	return _active_surface_label


func set_surface_type(s_type: RallyEnums.SurfaceType) -> void:
	var next_label: String = _surface_to_label(s_type)
	if next_label != _active_surface_label:
		_active_surface_label = next_label
		queue_redraw()


static func _surface_to_label(s_type: RallyEnums.SurfaceType) -> String:
	match s_type:
		RallyEnums.SurfaceType.TARMAC: return "TARMAC"
		RallyEnums.SurfaceType.WET_TARMAC: return "WET TARMAC"
		RallyEnums.SurfaceType.GRAVEL: return "GRAVEL"
		RallyEnums.SurfaceType.DIRT: return "DIRT"
		RallyEnums.SurfaceType.MUD: return "MUD"
		RallyEnums.SurfaceType.SNOW: return "SNOW"
		RallyEnums.SurfaceType.SLUSH: return "SLUSH"
		RallyEnums.SurfaceType.ICE: return "ICE"
		RallyEnums.SurfaceType.GRASS: return "GRASS"
		RallyEnums.SurfaceType.SAND: return "SAND"
		RallyEnums.SurfaceType.VOLCANIC_ASH: return "ASH"
		RallyEnums.SurfaceType.WOOD_BRIDGE: return "BRIDGE"
		RallyEnums.SurfaceType.SHALLOW_WATER: return "WATER"
		_: return "MIXED"
