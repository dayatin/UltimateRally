class_name NetVehicleInterpolator
extends RefCounted

const MAX_BUFFER_SIZE: int = 16
const MAX_EXTRAPOLATION_S: float = 0.15

var _buffers: Dictionary = {} # peer_id (int) -> Array[Dictionary]
var _last_seq: Dictionary = {} # peer_id (int) -> int
var stale_packets_dropped: int = 0


func push_snapshot(packet: Dictionary) -> bool:
	if not NetProtocol.is_valid_snapshot(packet):
		return false
	var peer_id: int = int(packet["peer_id"])
	var seq: int = int(packet["seq"])
	if _last_seq.has(peer_id) and seq <= int(_last_seq[peer_id]):
		stale_packets_dropped += 1
		return false

	_last_seq[peer_id] = seq
	if not _buffers.has(peer_id):
		_buffers[peer_id] = []
	var buf: Array = _buffers[peer_id] as Array
	buf.append(packet)
	while buf.size() > MAX_BUFFER_SIZE:
		buf.pop_front()
	return true


func sample_peer_world_state(peer_id: int, target_time_s: float) -> Dictionary:
	if not _buffers.has(peer_id):
		return {"valid": false}
	var buf: Array = _buffers[peer_id] as Array
	if buf.is_empty():
		return {"valid": false}

	if buf.size() == 1:
		return _unpack_snapshot(buf[0] as Dictionary)

	var first: Dictionary = buf[0] as Dictionary
	if target_time_s <= float(first["t"]):
		return _unpack_snapshot(first)

	for i: int in range(buf.size() - 1):
		var a: Dictionary = buf[i] as Dictionary
		var b: Dictionary = buf[i + 1] as Dictionary
		var ta: float = float(a["t"])
		var tb: float = float(b["t"])
		if target_time_s >= ta and target_time_s <= tb:
			var span: float = maxf(tb - ta, 1e-4)
			var alpha: float = clampf((target_time_s - ta) / span, 0.0, 1.0)
			var pa: Vector3 = Vector3(float(a["px"]), float(a["py"]), float(a["pz"]))
			var pb: Vector3 = Vector3(float(b["px"]), float(b["py"]), float(b["pz"]))
			return {
				"valid": true,
				"world_pos": pa.lerp(pb, alpha),
				"yaw": lerp_angle(float(a["yaw"]), float(b["yaw"]), alpha),
				"speed_mps": lerpf(float(a["spd"]), float(b["spd"]), alpha),
				"spline_dist": lerpf(float(a["dist"]), float(b["dist"]), alpha),
				"steer": lerpf(float(a.get("steer", 0.0)), float(b.get("steer", 0.0)), alpha),
			}

	# Dead-reckon slightly past latest snapshot up to MAX_EXTRAPOLATION_S
	var last: Dictionary = buf[buf.size() - 1] as Dictionary
	var dt_ext: float = clampf(target_time_s - float(last["t"]), 0.0, MAX_EXTRAPOLATION_S)
	var yaw_l: float = float(last["yaw"])
	var spd_l: float = float(last["spd"])
	var fwd: Vector3 = Vector3(-sin(yaw_l), 0.0, -cos(yaw_l))
	var base_pos: Vector3 = Vector3(float(last["px"]), float(last["py"]), float(last["pz"]))
	return {
		"valid": true,
		"world_pos": base_pos + fwd * (spd_l * dt_ext),
		"yaw": yaw_l,
		"speed_mps": spd_l,
		"spline_dist": float(last["dist"]) + spd_l * dt_ext,
		"steer": float(last.get("steer", 0.0)),
	}


func clear_peer(peer_id: int) -> void:
	_buffers.erase(peer_id)
	_last_seq.erase(peer_id)


func clear_all() -> void:
	_buffers.clear()
	_last_seq.clear()
	stale_packets_dropped = 0


static func _unpack_snapshot(s: Dictionary) -> Dictionary:
	return {
		"valid": true,
		"world_pos": Vector3(float(s["px"]), float(s["py"]), float(s["pz"])),
		"yaw": float(s["yaw"]),
		"speed_mps": float(s["spd"]),
		"spline_dist": float(s["dist"]),
		"steer": float(s.get("steer", 0.0)),
	}
