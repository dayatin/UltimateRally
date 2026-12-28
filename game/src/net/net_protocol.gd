class_name NetProtocol
extends RefCounted

const PROTOCOL_VERSION: int = 1
const DEFAULT_PORT: int = 24770
const MAX_PLAYERS: int = 8
const SNAPSHOT_RATE_HZ: float = 20.0
const SNAPSHOT_INTERVAL_S: float = 1.0 / SNAPSHOT_RATE_HZ
const RECONNECT_GRACE_S: float = 15.0
const MAX_PLAUSIBLE_SPEED_MPS: float = 65.0

enum MessageType {
	HANDSHAKE,
	SESSION_CONFIG,
	LOBBY_STATE,
	RACE_START,
	VEHICLE_SNAPSHOT,
	CHECKPOINT_HIT,
	RACE_RESULT,
	DISCONNECT_NOTICE,
}

enum SessionState {
	OFFLINE,
	HOSTING_LOBBY,
	JOINING,
	IN_LOBBY,
	COUNTDOWN,
	RACING,
	RESULTS,
	RECONNECTING,
}


static func make_session_config(
	world_seed: int,
	world_digest: int,
	race_mode: int,
	stage_length_m: float,
	weather_type: int,
	time_of_day_hours: float
) -> Dictionary:
	return {
		"type": int(MessageType.SESSION_CONFIG),
		"proto": PROTOCOL_VERSION,
		"world_seed": world_seed,
		"world_digest": world_digest,
		"race_mode": race_mode,
		"stage_length_m": maxf(stage_length_m, 500.0),
		"weather_type": weather_type,
		"time_of_day_hours": fposmod(time_of_day_hours, 24.0),
	}


static func make_vehicle_snapshot(
	peer_id: int,
	seq: int,
	timestamp_s: float,
	world_pos: Vector3,
	yaw_rad: float,
	speed_mps: float,
	spline_dist_m: float,
	steer: float = 0.0
) -> Dictionary:
	return {
		"type": int(MessageType.VEHICLE_SNAPSHOT),
		"peer_id": peer_id,
		"seq": seq,
		"t": timestamp_s,
		"px": world_pos.x,
		"py": world_pos.y,
		"pz": world_pos.z,
		"yaw": yaw_rad,
		"spd": speed_mps,
		"dist": spline_dist_m,
		"steer": clampf(steer, -1.0, 1.0),
	}


static func is_valid_snapshot(packet: Dictionary) -> bool:
	for k: String in ["peer_id", "seq", "t", "px", "py", "pz", "yaw", "spd", "dist"]:
		if not packet.has(k):
			return false
	for fk: String in ["t", "px", "py", "pz", "yaw", "spd", "dist"]:
		var val: float = float(packet[fk])
		if not is_finite(val):
			return false
	return int(packet["seq"]) >= 0 and float(packet["dist"]) >= 0.0


## Endian-safe, cross-platform UTF-8 JSON packet codec (Windows/Linux/macOS/Android/iOS).
static func encode_packet(packet: Dictionary) -> PackedByteArray:
	return JSON.stringify(packet, "", true).to_utf8_buffer()


static func decode_packet(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty():
		return {}
	var text: String = bytes.get_string_from_utf8()
	var parser: JSON = JSON.new()
	if parser.parse(text) != OK or not (parser.data is Dictionary):
		return {}
	return parser.data as Dictionary


## Verifies protocol version and deterministic world digest parity between peers.
static func verify_handshake(host_cfg: Dictionary, client_proto: int, client_world_digest: int) -> Dictionary:
	if client_proto != int(host_cfg.get("proto", -1)):
		return {"ok": false, "reason": "PROTOCOL_MISMATCH"}
	if client_world_digest != int(host_cfg.get("world_digest", -1)):
		return {"ok": false, "reason": "WORLD_DIGEST_MISMATCH"}
	return {"ok": true, "reason": "OK"}
