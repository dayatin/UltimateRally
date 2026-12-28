class_name GhostRecorder
extends RefCounted

const SAMPLE_INTERVAL_S: float = 0.1

var samples: Array[Dictionary] = []
var _next_record_time_s: float = 0.0


func reset() -> void:
	samples.clear()
	_next_record_time_s = 0.0


func record_frame(time_s: float, dist_m: float, pos: Vector3, yaw_rad: float) -> void:
	if time_s < _next_record_time_s and not samples.is_empty():
		return
	samples.append({
		"t": time_s,
		"d": dist_m,
		"pos": pos,
		"yaw": yaw_rad,
	})
	_next_record_time_s = time_s + SAMPLE_INTERVAL_S


func sample_at_time(time_s: float) -> Dictionary:
	if samples.is_empty():
		return {"valid": false, "pos": Vector3.ZERO, "yaw": 0.0, "d": 0.0}
	if time_s <= float(samples[0]["t"]):
		var s0: Dictionary = samples[0]
		return {"valid": true, "pos": s0["pos"], "yaw": float(s0["yaw"]), "d": float(s0["d"])}
	var last: Dictionary = samples[samples.size() - 1]
	if time_s >= float(last["t"]):
		return {"valid": true, "pos": last["pos"], "yaw": float(last["yaw"]), "d": float(last["d"])}

	for i: int in range(samples.size() - 1):
		var a: Dictionary = samples[i]
		var b: Dictionary = samples[i + 1]
		var ta: float = float(a["t"])
		var tb: float = float(b["t"])
		if time_s >= ta and time_s <= tb:
			var frac: float = clampf((time_s - ta) / maxf(tb - ta, 1e-4), 0.0, 1.0)
			return {
				"valid": true,
				"pos": (a["pos"] as Vector3).lerp(b["pos"] as Vector3, frac),
				"yaw": lerp_angle(float(a["yaw"]), float(b["yaw"]), frac),
				"d": lerpf(float(a["d"]), float(b["d"]), frac),
			}
	return {"valid": false, "pos": Vector3.ZERO, "yaw": 0.0, "d": 0.0}


func get_time_at_distance(dist_m: float) -> float:
	if samples.is_empty():
		return -1.0
	if dist_m <= float(samples[0]["d"]):
		return float(samples[0]["t"])
	var last: Dictionary = samples[samples.size() - 1]
	if dist_m > float(last["d"]):
		return -1.0
	for i: int in range(samples.size() - 1):
		var a: Dictionary = samples[i]
		var b: Dictionary = samples[i + 1]
		var da: float = float(a["d"])
		var db: float = float(b["d"])
		if dist_m >= da and dist_m <= db:
			var frac: float = clampf((dist_m - da) / maxf(db - da, 1e-4), 0.0, 1.0)
			return lerpf(float(a["t"]), float(b["t"]), frac)
	return -1.0
