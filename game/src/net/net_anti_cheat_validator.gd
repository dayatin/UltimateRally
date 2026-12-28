class_name NetAntiCheatValidator
extends RefCounted

const DISPLACEMENT_SLACK_M: float = 8.0
const MAX_STRIKES_BEFORE_FLAG: int = 3

var _last_snapshot: Dictionary = {} # peer_id -> Dictionary
var _strikes: Dictionary = {} # peer_id -> int


func validate_snapshot(packet: Dictionary) -> Dictionary:
	if not NetProtocol.is_valid_snapshot(packet):
		return {"ok": false, "reason": "INVALID_SCHEMA"}
	var peer_id: int = int(packet["peer_id"])
	var spd: float = float(packet["spd"])
	if absf(spd) > NetProtocol.MAX_PLAUSIBLE_SPEED_MPS:
		_add_strike(peer_id)
		return {"ok": false, "reason": "SPEED_HACK"}

	if _last_snapshot.has(peer_id):
		var prev: Dictionary = _last_snapshot[peer_id] as Dictionary
		var dt: float = float(packet["t"]) - float(prev["t"])
		if dt <= 0.0:
			_add_strike(peer_id)
			return {"ok": false, "reason": "TIME_REGRESSION"}
		var p_prev: Vector3 = Vector3(float(prev["px"]), float(prev["py"]), float(prev["pz"]))
		var p_curr: Vector3 = Vector3(float(packet["px"]), float(packet["py"]), float(packet["pz"]))
		var disp: float = p_prev.distance_to(p_curr)
		var max_allowed: float = NetProtocol.MAX_PLAUSIBLE_SPEED_MPS * dt + DISPLACEMENT_SLACK_M
		if disp > max_allowed:
			_add_strike(peer_id)
			return {"ok": false, "reason": "TELEPORT_DETECTED"}

	_last_snapshot[peer_id] = packet.duplicate()
	return {"ok": true, "reason": "OK"}


func get_strikes(peer_id: int) -> int:
	return int(_strikes.get(peer_id, 0))


func is_peer_flagged(peer_id: int) -> bool:
	return get_strikes(peer_id) >= MAX_STRIKES_BEFORE_FLAG


func reset_peer(peer_id: int) -> void:
	_last_snapshot.erase(peer_id)
	_strikes.erase(peer_id)


func _add_strike(peer_id: int) -> void:
	_strikes[peer_id] = int(_strikes.get(peer_id, 0)) + 1
