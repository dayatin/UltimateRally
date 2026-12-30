class_name InstantReplayBuffer
extends RefCounted

## S7.3.2 — Fixed-memory 30-second instant replay ring buffer (20 Hz -> 600 frames max).

const MAX_DURATION_S: float = 30.0
const SAMPLE_INTERVAL_S: float = 0.05
const MAX_SAMPLES: int = 600

var _samples: Array[Dictionary] = []
var _record_accum_s: float = 0.0
var _replay_active: bool = false
var _replay_cursor_s: float = 0.0
var _elapsed_s: float = 0.0


func reset() -> void:
	_samples.clear()
	_record_accum_s = 0.0
	_replay_active = false
	_replay_cursor_s = 0.0
	_elapsed_s = 0.0


func record_sample(
	pos: Vector3,
	basis: Basis,
	speed_mps: float,
	gear: int,
	rpm: float,
	steer: float,
	brake: float,
	delta: float
) -> void:
	if _replay_active:
		return
	var dt: float = maxf(delta, 0.0)
	_elapsed_s += dt
	_record_accum_s += dt
	if not _samples.is_empty() and _record_accum_s < SAMPLE_INTERVAL_S:
		return
	_record_accum_s = 0.0
	_samples.append({
		"t": _elapsed_s,
		"pos": pos,
		"basis": basis,
		"speed_mps": speed_mps,
		"gear": gear,
		"rpm": rpm,
		"steer": steer,
		"brake": brake,
	})
	if _samples.size() > MAX_SAMPLES:
		_samples.pop_front()


func start_replay() -> bool:
	if _samples.size() < 2:
		return false
	_replay_active = true
	_replay_cursor_s = float(_samples[0]["t"])
	return true


func stop_replay() -> void:
	_replay_active = false


func is_active() -> bool:
	return _replay_active


func get_sample_count() -> int:
	return _samples.size()


func get_duration_s() -> float:
	if _samples.size() < 2:
		return 0.0
	return float(_samples[_samples.size() - 1]["t"]) - float(_samples[0]["t"])


func step_replay(delta: float, playback_rate: float = 1.0) -> Dictionary:
	if not _replay_active or _samples.size() < 2:
		return {"valid": false}
	var start_t: float = float(_samples[0]["t"])
	var end_t: float = float(_samples[_samples.size() - 1]["t"])
	_replay_cursor_s += maxf(delta, 0.0) * playback_rate
	if _replay_cursor_s >= end_t:
		_replay_cursor_s = start_t
	for i: int in range(_samples.size() - 1):
		var a: Dictionary = _samples[i]
		var b: Dictionary = _samples[i + 1]
		var ta: float = float(a["t"])
		var tb: float = float(b["t"])
		if _replay_cursor_s >= ta and _replay_cursor_s <= tb:
			var frac: float = clampf((_replay_cursor_s - ta) / maxf(tb - ta, 1e-4), 0.0, 1.0)
			return {
				"valid": true,
				"pos": (a["pos"] as Vector3).lerp(b["pos"] as Vector3, frac),
				"basis": (a["basis"] as Basis).slerp(b["basis"] as Basis, frac),
				"speed_mps": lerpf(float(a["speed_mps"]), float(b["speed_mps"]), frac),
				"gear": int(a["gear"]),
				"rpm": lerpf(float(a["rpm"]), float(b["rpm"]), frac),
				"steer": lerpf(float(a["steer"]), float(b["steer"]), frac),
				"brake": lerpf(float(a["brake"]), float(b["brake"]), frac),
				"progress": clampf((_replay_cursor_s - start_t) / maxf(end_t - start_t, 1e-4), 0.0, 1.0),
			}
	return {"valid": false}
