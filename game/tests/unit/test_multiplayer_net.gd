extends RefCounted


func test_net_protocol_config_and_snapshot_validation() -> String:
	var cfg: Dictionary = NetProtocol.make_session_config(2026, 987654, 0, 3000.0, 0, 14.5)
	if int(cfg["proto"]) != NetProtocol.PROTOCOL_VERSION or int(cfg["world_seed"]) != 2026:
		return "NetProtocol session config mismatch"

	var snap: Dictionary = NetProtocol.make_vehicle_snapshot(2, 10, 1.5, Vector3(12.0, 1.0, -45.0), 0.15, 28.0, 46.5, -0.3)
	if not NetProtocol.is_valid_snapshot(snap):
		return "Valid snapshot rejected by NetProtocol.is_valid_snapshot"

	var bad_snap: Dictionary = snap.duplicate()
	bad_snap["px"] = NAN
	if NetProtocol.is_valid_snapshot(bad_snap):
		return "NaN snapshot should be rejected"

	var neg_seq: Dictionary = snap.duplicate()
	neg_seq["seq"] = -1
	if NetProtocol.is_valid_snapshot(neg_seq):
		return "Negative sequence snapshot should be rejected"
	return ""


func test_session_management_lobby_ready_and_capacity() -> String:
	var mgr: NetSessionManager = NetSessionManager.new()
	var cfg: Dictionary = NetProtocol.make_session_config(2026, 12345, 0, 3000.0, 0, 12.0)
	mgr.host_lobby("HostDriver", &"rally_awd_wrc", cfg)
	mgr.register_player(2, "RivalTwo", &"rally_fwd_junior")

	if mgr.start_race_countdown():
		mgr.free()
		return "Countdown should not start before all players are ready"

	mgr.set_player_ready(1, true)
	mgr.set_player_ready(2, true)
	if not mgr.start_race_countdown():
		mgr.free()
		return "Host should start countdown once all connected players are ready"
	mgr.begin_racing()
	var state_racing: bool = mgr.state == NetProtocol.SessionState.RACING

	# Enforce MAX_PLAYERS capacity
	for pid: int in range(3, NetProtocol.MAX_PLAYERS + 2):
		mgr.register_player(pid, "P%d" % pid, &"rally_fwd_junior")
	var capped_ok: bool = mgr.players.size() == NetProtocol.MAX_PLAYERS

	mgr.leave_session()
	var offline_ok: bool = mgr.state == NetProtocol.SessionState.OFFLINE and mgr.players.is_empty()
	mgr.free()
	if not state_racing or not capped_ok or not offline_ok:
		return "Session management check failed (racing=%s, capped=%s, offline=%s)" % [str(state_racing), str(capped_ok), str(offline_ok)]
	return ""


func test_vehicle_state_interpolation_and_stale_packet_rejection() -> String:
	var interp: NetVehicleInterpolator = NetVehicleInterpolator.new()
	var s1: Dictionary = NetProtocol.make_vehicle_snapshot(2, 1, 1.0, Vector3(0.0, 0.0, 0.0), 0.1, 20.0, 0.0, 0.0)
	var s2: Dictionary = NetProtocol.make_vehicle_snapshot(2, 2, 1.1, Vector3(0.0, 0.0, -10.0), -0.1, 20.0, 10.0, 0.2)
	var stale: Dictionary = NetProtocol.make_vehicle_snapshot(2, 1, 0.9, Vector3(99.0, 0.0, 99.0), 0.0, 20.0, 0.0, 0.0)

	if not interp.push_snapshot(s1) or not interp.push_snapshot(s2):
		return "Failed to push valid sequential snapshots"
	if interp.push_snapshot(stale) or interp.stale_packets_dropped != 1:
		return "Stale out-of-order snapshot was not rejected"

	var mid: Dictionary = interp.sample_peer_world_state(2, 1.05)
	var mid_pos: Vector3 = mid["world_pos"] as Vector3
	if not bool(mid["valid"]) or absf(mid_pos.z + 5.0) > 0.05:
		return "Midpoint interpolation mismatch: %s" % str(mid_pos)
	if absf(float(mid["spline_dist"]) - 5.0) > 0.05:
		return "Midpoint spline_dist interpolation mismatch: %.2f" % float(mid["spline_dist"])

	var ext: Dictionary = interp.sample_peer_world_state(2, 1.20) # 0.10s extrapolation
	var ext_pos: Vector3 = ext["world_pos"] as Vector3
	if ext_pos.z >= -10.5:
		return "Dead-reckoning extrapolation did not advance peer position: %s" % str(ext_pos)
	return ""


func test_multiplayer_race_standings_and_checkpoints() -> String:
	var coord: NetRaceCoordinator = NetRaceCoordinator.new()
	coord.setup_race([1, 2], 1000.0)

	# Out-of-order checkpoint skip must be rejected
	if coord.record_checkpoint(1, 2):
		return "Skipped checkpoint should be rejected"
	if not coord.record_checkpoint(1, 1):
		return "Valid checkpoint 1 rejected"

	coord.ingest_snapshot(NetProtocol.make_vehicle_snapshot(1, 1, 35.0, Vector3(0.0, 0.0, -1000.0), 0.0, 30.0, 1000.0))
	coord.ingest_snapshot(NetProtocol.make_vehicle_snapshot(2, 1, 31.5, Vector3(0.0, 0.0, -1000.0), 0.0, 32.0, 1000.0))

	var board: Array[Dictionary] = coord.get_standings()
	if not coord.is_race_complete():
		return "Race should report complete when all peers finished"
	if int(board[0]["peer_id"]) != 2 or int(board[1]["peer_id"]) != 1:
		return "Finish time tie-breaking standings invalid: %s" % str(board)
	return ""


func test_leaderboard_sorting_top20_and_roundtrip() -> String:
	var lb: LeaderboardStore = LeaderboardStore.new()
	lb.submit_result("alpine_tt", "Slow", &"rally_fwd_junior", 120.5, 1000)
	var rank_fast: int = lb.submit_result("alpine_tt", "Fast", &"rally_awd_wrc", 88.2, 1500)
	if rank_fast != 1:
		return "Expected fastest entry at rank 1, got %d" % rank_fast

	for i: int in range(25):
		lb.submit_result("endless_global", "D%d" % i, &"rally_fwd_junior", 60.0, i * 100, true)
	var endless_top: Array[Dictionary] = lb.get_board("endless_global")
	if endless_top.size() != LeaderboardStore.MAX_ENTRIES_PER_BOARD or int(endless_top[0]["score"]) != 2400:
		return "Top-20 high-score leaderboard failed: size=%d top=%s" % [endless_top.size(), str(endless_top[0])]

	var reloaded: LeaderboardStore = LeaderboardStore.from_dict(lb.to_dict())
	if reloaded.get_board("alpine_tt").size() != 2 or str(reloaded.get_board("alpine_tt")[0]["player"]) != "Fast":
		return "Leaderboard serialization roundtrip mismatch"
	return ""


func test_cross_platform_wire_encoding_and_handshake_parity() -> String:
	var cfg: Dictionary = NetProtocol.make_session_config(2026, 777888, 1, 3000.0, 2, 16.5)
	var raw: PackedByteArray = NetProtocol.encode_packet(cfg)
	var decoded: Dictionary = NetProtocol.decode_packet(raw)

	var ok_roundtrip: bool = int(decoded.get("world_seed", -1)) == 2026 and int(decoded.get("world_digest", -1)) == 777888
	var ok_hs: Dictionary = NetProtocol.verify_handshake(decoded, NetProtocol.PROTOCOL_VERSION, 777888)
	var bad_proto: Dictionary = NetProtocol.verify_handshake(decoded, 999, 777888)
	var bad_digest: Dictionary = NetProtocol.verify_handshake(decoded, NetProtocol.PROTOCOL_VERSION, 111)
	var bad_bytes: Dictionary = NetProtocol.decode_packet("{broken".to_utf8_buffer())

	if not ok_roundtrip or not bool(ok_hs["ok"]) or bool(bad_proto["ok"]) or bool(bad_digest["ok"]) or not bad_bytes.is_empty():
		return "Cross-platform wire codec or handshake parity check failed"
	return ""


func test_network_reconnection_grace_window_and_expiry() -> String:
	var mgr: NetSessionManager = NetSessionManager.new()
	mgr.host_lobby("Host", &"rally_awd_wrc", NetProtocol.make_session_config(2026, 1, 0, 3000.0, 0, 12.0))
	mgr.register_player(2, "Peer2", &"rally_fwd_junior", 10.0)
	mgr.register_player(3, "Peer3", &"rally_rwd_classic", 10.0)

	mgr.mark_player_disconnected(2, 20.0)
	mgr.mark_player_disconnected(3, 20.0)

	var ok_rec: bool = mgr.attempt_reconnect(2, 28.0) # 8s <= 15s grace
	var expired_fail: bool = not mgr.attempt_reconnect(3, 40.0) # 20s > 15s grace
	var pruned: Array[int] = mgr.prune_expired_peers(40.0)
	var peer2_alive: bool = mgr.players.has(2) and bool((mgr.players[2] as Dictionary)["connected"])
	var peer3_gone: bool = not mgr.players.has(3)
	mgr.free()

	if not ok_rec or not expired_fail or pruned != [3] or not peer2_alive or not peer3_gone:
		return "Reconnection grace/expiry failed (rec=%s, exp=%s, pruned=%s)" % [str(ok_rec), str(expired_fail), str(pruned)]
	return ""


func test_anti_cheat_speed_teleport_and_strike_detection() -> String:
	var ac: NetAntiCheatValidator = NetAntiCheatValidator.new()
	var ok1: Dictionary = ac.validate_snapshot(NetProtocol.make_vehicle_snapshot(7, 1, 1.0, Vector3(0.0, 0.0, 0.0), 0.0, 30.0, 0.0))
	var ok2: Dictionary = ac.validate_snapshot(NetProtocol.make_vehicle_snapshot(7, 2, 1.2, Vector3(0.0, 0.0, -6.0), 0.0, 30.0, 6.0))
	var bad_spd: Dictionary = ac.validate_snapshot(NetProtocol.make_vehicle_snapshot(7, 3, 1.4, Vector3(0.0, 0.0, -12.0), 0.0, 140.0, 12.0))
	var bad_tp: Dictionary = ac.validate_snapshot(NetProtocol.make_vehicle_snapshot(7, 4, 1.4, Vector3(0.0, 0.0, -500.0), 0.0, 30.0, 500.0))
	var bad_time: Dictionary = ac.validate_snapshot(NetProtocol.make_vehicle_snapshot(7, 5, 1.1, Vector3(0.0, 0.0, -8.0), 0.0, 30.0, 8.0))

	if not bool(ok1["ok"]) or not bool(ok2["ok"]):
		return "Legitimate snapshots rejected by anti-cheat"
	if bool(bad_spd["ok"]) or str(bad_spd["reason"]) != "SPEED_HACK":
		return "Speed hack was not caught: %s" % str(bad_spd)
	if bool(bad_tp["ok"]) or bool(bad_time["ok"]):
		return "Teleport or time regression was not caught"
	if not ac.is_peer_flagged(7):
		return "Expected peer 7 flagged after 3 strikes (got %d)" % ac.get_strikes(7)
	return ""


func test_multiplayer_stability_latency_and_packet_loss_soak() -> String:
	var coord: NetRaceCoordinator = NetRaceCoordinator.new()
	var ac: NetAntiCheatValidator = NetAntiCheatValidator.new()
	var lb: LeaderboardStore = LeaderboardStore.new()
	var peers: Array[int] = [1, 2, 3, 4]
	coord.setup_race(peers, 500.0)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261233
	var dropped_count: int = 0

	# Simulate 400 ticks at 20Hz (20s) with ~10% packet loss and jitter (all peers reach >= 500m)
	for tick: int in range(1, 401):
		var t_s: float = float(tick) * NetProtocol.SNAPSHOT_INTERVAL_S
		for p_idx: int in range(peers.size()):
			var pid: int = peers[p_idx]
			if tick < 400 and rng.randf() < 0.10:
				dropped_count += 1
				continue
			var spd: float = 28.0 + float(p_idx) * 2.5
			var dist: float = spd * t_s
			var raw_pkt: Dictionary = NetProtocol.make_vehicle_snapshot(
				pid, tick, t_s, Vector3(float(p_idx) * 2.0, 0.0, -dist), 0.0, spd, dist
			)
			var decoded: Dictionary = NetProtocol.decode_packet(NetProtocol.encode_packet(raw_pkt))
			var check: Dictionary = ac.validate_snapshot(decoded)
			if not bool(check["ok"]):
				return "False-positive anti-cheat rejection for peer %d tick %d: %s" % [pid, tick, str(check["reason"])]
			coord.ingest_snapshot(decoded)

	var board: Array[Dictionary] = coord.get_standings()
	for row: Dictionary in board:
		lb.submit_result("mp_soak", "P%d" % int(row["peer_id"]), &"rally_awd_wrc", float(row["finish_time_s"]), int(row["dist_m"]))

	if dropped_count == 0:
		return "Expected simulated packet drops during soak"
	if not coord.is_race_complete():
		return "Not all 4 peers completed after 200-tick soak"
	if int(board[0]["peer_id"]) != 4:
		return "Fastest peer 4 did not finish P1: %s" % str(board)
	if lb.get_board("mp_soak").size() != 4:
		return "Leaderboard did not record all 4 soak finishers"
	return ""
