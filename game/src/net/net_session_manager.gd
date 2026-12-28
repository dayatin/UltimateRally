class_name NetSessionManager
extends Node

signal session_state_changed(new_state: NetProtocol.SessionState)
signal lobby_updated(players: Dictionary)
signal peer_disconnected_notice(peer_id: int)

var state: NetProtocol.SessionState = NetProtocol.SessionState.OFFLINE
var is_host: bool = false
var local_peer_id: int = 1
var session_config: Dictionary = {}
var players: Dictionary = {} # peer_id (int) -> {id, name, vehicle_id, ready, connected, last_seen_s}
var _peer: ENetMultiplayerPeer = null


func host_lobby(host_name: String, vehicle_id: StringName, config: Dictionary) -> void:
	is_host = true
	local_peer_id = 1
	players.clear()
	session_config = config.duplicate(true)
	register_player(1, host_name, vehicle_id)
	_set_state(NetProtocol.SessionState.HOSTING_LOBBY)


func create_enet_host(port: int = NetProtocol.DEFAULT_PORT) -> Error:
	close_peer()
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = enet.create_server(port, NetProtocol.MAX_PLAYERS)
	if err == OK:
		_peer = enet
	return err


func create_enet_client(address: String, port: int = NetProtocol.DEFAULT_PORT) -> Error:
	close_peer()
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = enet.create_client(address, port)
	if err == OK:
		_peer = enet
		is_host = false
		_set_state(NetProtocol.SessionState.JOINING)
	return err


func close_peer() -> void:
	if _peer != null:
		_peer.close()
		_peer = null


func register_player(peer_id: int, display_name: String, vehicle_id: StringName, now_s: float = 0.0) -> bool:
	if players.has(peer_id):
		var existing: Dictionary = players[peer_id] as Dictionary
		existing["connected"] = true
		existing["last_seen_s"] = now_s
		lobby_updated.emit(players)
		return true
	if players.size() >= NetProtocol.MAX_PLAYERS:
		return false
	players[peer_id] = {
		"id": peer_id,
		"name": display_name.substr(0, 24),
		"vehicle_id": String(vehicle_id),
		"ready": false,
		"connected": true,
		"last_seen_s": now_s,
	}
	lobby_updated.emit(players)
	return true


func set_player_ready(peer_id: int, ready: bool) -> bool:
	if not players.has(peer_id):
		return false
	(players[peer_id] as Dictionary)["ready"] = ready
	lobby_updated.emit(players)
	return true


func mark_player_disconnected(peer_id: int, now_s: float = 0.0) -> void:
	if not players.has(peer_id):
		return
	var p: Dictionary = players[peer_id] as Dictionary
	p["connected"] = false
	p["disconnected_at_s"] = now_s
	peer_disconnected_notice.emit(peer_id)
	lobby_updated.emit(players)


func attempt_reconnect(peer_id: int, now_s: float) -> bool:
	if not players.has(peer_id):
		return false
	var p: Dictionary = players[peer_id] as Dictionary
	if bool(p["connected"]):
		p["last_seen_s"] = now_s
		return true
	var disc_at: float = float(p.get("disconnected_at_s", now_s))
	if now_s - disc_at > NetProtocol.RECONNECT_GRACE_S:
		return false
	p["connected"] = true
	p["last_seen_s"] = now_s
	p.erase("disconnected_at_s")
	if state == NetProtocol.SessionState.RECONNECTING:
		_set_state(NetProtocol.SessionState.RACING)
	lobby_updated.emit(players)
	return true


func prune_expired_peers(now_s: float) -> Array[int]:
	var expired: Array[int] = []
	for k: Variant in players.keys():
		var pid: int = int(k)
		var p: Dictionary = players[pid] as Dictionary
		if not bool(p["connected"]):
			var disc_at: float = float(p.get("disconnected_at_s", now_s))
			if now_s - disc_at > NetProtocol.RECONNECT_GRACE_S:
				expired.append(pid)
	for pid: int in expired:
		players.erase(pid)
	if not expired.is_empty():
		lobby_updated.emit(players)
	return expired


func remove_player(peer_id: int) -> void:
	if players.erase(peer_id):
		lobby_updated.emit(players)


func all_connected_ready() -> bool:
	var connected_count: int = 0
	for k: Variant in players.keys():
		var p: Dictionary = players[k] as Dictionary
		if bool(p["connected"]):
			connected_count += 1
			if not bool(p["ready"]):
				return false
	return connected_count > 0


func start_race_countdown() -> bool:
	if not is_host or not all_connected_ready():
		return false
	_set_state(NetProtocol.SessionState.COUNTDOWN)
	return true


func begin_racing() -> void:
	if state == NetProtocol.SessionState.COUNTDOWN:
		_set_state(NetProtocol.SessionState.RACING)


func finish_race() -> void:
	if state == NetProtocol.SessionState.RACING:
		_set_state(NetProtocol.SessionState.RESULTS)


func leave_session() -> void:
	close_peer()
	players.clear()
	session_config.clear()
	is_host = false
	_set_state(NetProtocol.SessionState.OFFLINE)


func _set_state(new_state: NetProtocol.SessionState) -> void:
	if state == new_state:
		return
	state = new_state
	session_state_changed.emit(state)
