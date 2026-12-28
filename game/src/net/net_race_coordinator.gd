class_name NetRaceCoordinator
extends RefCounted

var interpolator: NetVehicleInterpolator = NetVehicleInterpolator.new()
var stage_length_m: float = 3000.0
var race_clock_s: float = 0.0
var _progress: Dictionary = {} # peer_id -> {dist_m, checkpoints, finished, finish_time_s}


func setup_race(peer_ids: Array[int], length_m: float) -> void:
	stage_length_m = maxf(length_m, 500.0)
	race_clock_s = 0.0
	interpolator.clear_all()
	_progress.clear()
	for pid: int in peer_ids:
		_progress[pid] = {
			"dist_m": 0.0,
			"checkpoints": 0,
			"finished": false,
			"finish_time_s": -1.0,
		}


func ingest_snapshot(packet: Dictionary) -> bool:
	if not interpolator.push_snapshot(packet):
		return false
	var pid: int = int(packet["peer_id"])
	if not _progress.has(pid):
		return false
	var entry: Dictionary = _progress[pid] as Dictionary
	var d: float = float(packet["dist"])
	entry["dist_m"] = maxf(float(entry["dist_m"]), d)
	if not bool(entry["finished"]) and d >= stage_length_m:
		entry["finished"] = true
		entry["finish_time_s"] = float(packet["t"])
	return true


func record_checkpoint(peer_id: int, checkpoint_index: int) -> bool:
	if not _progress.has(peer_id):
		return false
	var entry: Dictionary = _progress[peer_id] as Dictionary
	var expected: int = int(entry["checkpoints"]) + 1
	if checkpoint_index != expected:
		return false
	entry["checkpoints"] = checkpoint_index
	return true


func get_standings() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for k: Variant in _progress.keys():
		var pid: int = int(k)
		var e: Dictionary = _progress[pid] as Dictionary
		rows.append({
			"peer_id": pid,
			"dist_m": float(e["dist_m"]),
			"checkpoints": int(e["checkpoints"]),
			"finished": bool(e["finished"]),
			"finish_time_s": float(e["finish_time_s"]),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var fa: bool = bool(a["finished"])
		var fb: bool = bool(b["finished"])
		if fa and fb:
			return float(a["finish_time_s"]) < float(b["finish_time_s"])
		if fa != fb:
			return fa
		return float(a["dist_m"]) > float(b["dist_m"])
	)
	return rows


func is_race_complete() -> bool:
	if _progress.is_empty():
		return false
	for k: Variant in _progress.keys():
		if not bool((_progress[k] as Dictionary)["finished"]):
			return false
	return true
