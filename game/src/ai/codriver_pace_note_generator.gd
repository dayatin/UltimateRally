class_name CoDriverPaceNoteGenerator
extends Node

signal pace_note_called(event: PaceNoteEvent, callout_text: String)

const MIN_LEAD_DISTANCE_M: float = 45.0
const MAX_LEAD_DISTANCE_M: float = 175.0
const LEAD_TIME_SECONDS: float = 2.8
const MIN_GAP_BETWEEN_NOTES_M: float = 35.0

var _last_scanned_dist_m: float = 0.0
var _last_emitted_event_dist_m: float = -999.0
var _last_known_surface: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL
var emitted_history: Array[PaceNoteEvent] = []


func reset(start_dist_m: float = 0.0, initial_surface: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL) -> void:
	_last_scanned_dist_m = start_dist_m
	_last_emitted_event_dist_m = start_dist_m - MIN_GAP_BETWEEN_NOTES_M
	_last_known_surface = initial_surface
	emitted_history.clear()


static func compute_lead_distance(speed_mps: float) -> float:
	return clampf(MIN_LEAD_DISTANCE_M + maxf(speed_mps, 0.0) * LEAD_TIME_SECONDS, MIN_LEAD_DISTANCE_M, MAX_LEAD_DISTANCE_M)


static func classify_severity(abs_curvature: float) -> int:
	if abs_curvature >= 0.025:
		return 1
	if abs_curvature >= 0.020:
		return 2
	if abs_curvature >= 0.015:
		return 3
	if abs_curvature >= 0.010:
		return 4
	if abs_curvature >= 0.006:
		return 5
	if abs_curvature >= 0.0032:
		return 6
	return 0


static func format_callout_text(ev: PaceNoteEvent) -> String:
	var parts: Array[String] = []
	if ev.direction < 0:
		parts.append("Left %d" % ev.severity)
	elif ev.direction > 0:
		parts.append("Right %d" % ev.severity)
	elif ev.modifier == &"crest":
		parts.append("Crest")
	elif ev.modifier == &"jump":
		parts.append("Big Jump")
	elif ev.modifier == &"surface_change":
		parts.append("Surface Change")

	if ev.direction != 0 and ev.severity == 1:
		parts.append("Hairpin")
	if ev.direction != 0 and ev.modifier != &"":
		match ev.modifier:
			&"tightens":
				parts.append("tightens")
			&"opens":
				parts.append("opens")
			&"crest":
				parts.append("over crest")
			&"jump":
				parts.append("into jump")
			&"surface_change":
				parts.append("surface change")

	var dist_round: int = int(round(ev.distance_ahead_m / 10.0)) * 10
	if dist_round >= 20:
		parts.append("%dm" % dist_round)
	return ", ".join(parts)


func update_for_vehicle(
	current_dist_m: float,
	speed_mps: float,
	spline: RoadSplineGenerator
) -> Array[PaceNoteEvent]:
	var newly_emitted: Array[PaceNoteEvent] = []
	if spline == null:
		return newly_emitted

	var lead_m: float = compute_lead_distance(speed_mps)
	var horizon_m: float = current_dist_m + lead_m
	if horizon_m <= _last_scanned_dist_m:
		return newly_emitted

	var scan_d: float = maxf(_last_scanned_dist_m, current_dist_m + 15.0)
	while scan_d <= horizon_m:
		if scan_d - _last_emitted_event_dist_m >= MIN_GAP_BETWEEN_NOTES_M:
			var ev: PaceNoteEvent = _analyze_point(scan_d, current_dist_m, spline)
			if ev != null:
				_last_emitted_event_dist_m = scan_d
				emitted_history.append(ev)
				newly_emitted.append(ev)
				pace_note_called.emit(ev, format_callout_text(ev))
		scan_d += 10.0

	_last_scanned_dist_m = horizon_m
	return newly_emitted


func _analyze_point(target_dist_m: float, current_dist_m: float, spline: RoadSplineGenerator) -> PaceNoteEvent:
	var s_prev: SplineSample = spline.sample_at_distance(maxf(target_dist_m - 15.0, 0.0))
	var s_now: SplineSample = spline.sample_at_distance(target_dist_m)
	var s_next: SplineSample = spline.sample_at_distance(target_dist_m + 20.0)

	var abs_k: float = absf(s_now.curvature)
	var severity: int = classify_severity(abs_k)
	var grade_drop: float = s_prev.grade_rad - s_next.grade_rad
	var is_jump: bool = s_prev.grade_rad > 0.07 and grade_drop > 0.13
	var is_crest: bool = s_prev.grade_rad > 0.04 and grade_drop > 0.07
	var surface_changed: bool = s_now.surface_type != _last_known_surface

	if surface_changed:
		_last_known_surface = s_now.surface_type

	if severity == 0 and not is_jump and not is_crest and not surface_changed:
		return null

	var ev: PaceNoteEvent = PaceNoteEvent.new()
	ev.distance_ahead_m = maxf(target_dist_m - current_dist_m, 0.0)

	if severity > 0:
		# Positive curvature in RoadSplineGenerator turns left (-1), negative turns right (+1)
		ev.direction = -1 if s_now.curvature > 0.0 else 1
		ev.severity = severity
		ev.priority = 3 if severity <= 2 else (2 if severity <= 4 else 1)

		var next_abs_k: float = absf(s_next.curvature)
		if is_jump:
			ev.modifier = &"jump"
		elif is_crest:
			ev.modifier = &"crest"
		elif next_abs_k > abs_k * 1.35:
			ev.modifier = &"tightens"
		elif next_abs_k < abs_k * 0.65 and abs_k > 0.008:
			ev.modifier = &"opens"
		elif surface_changed:
			ev.modifier = &"surface_change"
	else:
		ev.direction = 0
		ev.severity = 6
		if is_jump:
			ev.modifier = &"jump"
			ev.priority = 3
		elif is_crest:
			ev.modifier = &"crest"
			ev.priority = 2
		else:
			ev.modifier = &"surface_change"
			ev.priority = 2

	return ev
