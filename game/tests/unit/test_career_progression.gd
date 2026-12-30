extends RefCounted


func test_career_championship_rewards_and_vehicle_unlocks() -> String:
	var prof: SaveProfileData = SaveProfileData.new()
	prof.credits = 5000

	# Cannot afford Classic RWD (18000 Cr) initially
	var fail_buy: Dictionary = CareerManager.purchase_vehicle(prof, &"rally_rwd_classic")
	if bool(fail_buy["ok"]) or str(fail_buy["reason"]) != "INSUFFICIENT_CREDITS":
		return "Should reject unaffordable vehicle purchase"

	# Win Alpine Tarmac Cup (15000 Cr) -> total 20000 Cr -> can now buy Classic RWD
	var res: Dictionary = CareerManager.record_event_result(
		prof,
		&"alpine_tarmac_cup",
		1,
		{"finished": true, "distance_m": 3500.0, "total_time_s": 112.4}
	)
	if int(res["credits_earned"]) != 15000 or str(res["medal"]) != "GOLD":
		return "Expected 15000 Cr GOLD reward, got %s" % str(res)

	var ok_buy: Dictionary = CareerManager.purchase_vehicle(prof, &"rally_rwd_classic")
	if not bool(ok_buy["ok"]) or prof.credits != 2000 or not (&"rally_rwd_classic" in prof.unlocked_vehicles):
		return "Vehicle purchase failed: %s (credits=%d)" % [str(ok_buy), prof.credits]
	return ""


func test_service_park_repair_economy() -> String:
	var prof: SaveProfileData = SaveProfileData.new()
	prof.credits = 4000
	var dmg: VehicleDamageController = VehicleDamageController.new()
	dmg.apply_impact(Vector3(0.0, 0.3, -1.9), 14000.0)
	var expected_cost: int = dmg.estimate_repair_cost()
	var rep: Dictionary = CareerManager.pay_for_service_repair(prof, dmg)
	if not bool(rep["ok"]) or int(rep["cost"]) != expected_cost or prof.credits != 4000 - expected_cost:
		return "Service park repair deduction mismatch: %s" % str(rep)
	if not is_equal_approx(dmg.state.overall_integrity(), 1.0):
		return "Expected 1.0 integrity after paid repair"
	return ""


func test_championship_points_unlock_progression_and_summary() -> String:
	var prof: SaveProfileData = SaveProfileData.new()
	if not CareerManager.is_event_unlocked(prof, &"club_forest_rally"):
		return "Tier 1 event must be unlocked by default"
	if CareerManager.is_event_unlocked(prof, &"alpine_tarmac_cup"):
		return "Tier 2 event should remain locked before Tier 1 completion"

	CareerManager.record_event_result(prof, &"club_forest_rally", 1, {"finished": true, "distance_m": 2500.0, "total_time_s": 85.0})
	if not CareerManager.is_event_unlocked(prof, &"alpine_tarmac_cup"):
		return "Tier 2 event must unlock after completing Tier 1"

	CareerManager.record_event_result(prof, &"alpine_tarmac_cup", 2, {"finished": true, "distance_m": 3500.0, "total_time_s": 115.0})
	var summary: Dictionary = CareerManager.get_championship_summary(prof)
	if int(summary["completed_events"]) != 2 or int(summary["championship_points"]) != 43 or int(summary["gold_medals"]) != 1:
		return "Championship summary mismatch: %s" % str(summary)
	return ""


func test_achievements_unlock_idempotently_and_persist() -> String:
	var prof: SaveProfileData = SaveProfileData.new()
	prof.credits = 0
	prof.best_endless_distance_m = 5200.0
	prof.total_distance_km = 26.0
	CareerManager.record_event_result(prof, &"club_forest_rally", 1, {"finished": true, "distance_m": 2500.0, "total_time_s": 82.0})
	var cr_before_ach: int = prof.credits

	var newly: Array[Dictionary] = CareerManager.evaluate_and_unlock_achievements(prof)
	var cr_after_ach: int = prof.credits
	var repeat: Array[Dictionary] = CareerManager.evaluate_and_unlock_achievements(prof)

	if newly.size() != 4: # first_finish, endless_5km, distance_25km, first_gold
		return "Expected 4 unlocked achievements, got %d (%s)" % [newly.size(), str(newly)]
	if not repeat.is_empty() or prof.credits != cr_after_ach:
		return "Achievements must not double-award credits on repeat evaluation"
	if cr_after_ach != cr_before_ach + 9000:
		return "Achievement reward sum mismatch (%d -> %d)" % [cr_before_ach, cr_after_ach]

	var roundtrip: SaveProfileData = SaveProfileData.from_dict(prof.to_dict())
	if roundtrip.unlocked_achievements.size() != 4:
		return "Unlocked achievements did not persist across SaveProfileData roundtrip"
	return ""


func test_track_config_registry_and_roundtrip() -> String:
	var tracks: Array[TrackConfig] = TrackConfig.get_all_tracks()
	if tracks.size() != 13:
		return "Expected 13 total TrackConfigs, got %d" % tracks.size()

	var event_ids: Dictionary = {}
	var track_ids: Dictionary = {}
	var seeds: Dictionary = {}
	var biomes: Dictionary = {}
	for tc: TrackConfig in tracks:
		if event_ids.has(tc.event_id) or track_ids.has(tc.track_id) or seeds.has(tc.world_seed) or biomes.has(tc.biome):
			return "Duplicate event_id/track_id/seed/biome in TrackConfig registry: %s" % str(tc.track_id)
		event_ids[tc.event_id] = true
		track_ids[tc.track_id] = true
		seeds[tc.world_seed] = true
		biomes[tc.biome] = true
		if not tc.lock_single_biome or tc.preview_path.is_empty() or tc.primary_surface_label.is_empty():
			return "Incomplete metadata in TrackConfig: %s" % str(tc.track_id)

		var rt: TrackConfig = TrackConfig.from_event_dict(tc.to_event_dict())
		if rt.event_id != tc.event_id or rt.track_id != tc.track_id or rt.biome != tc.biome or rt.world_seed != tc.world_seed:
			return "TrackConfig roundtrip mismatch for %s" % str(tc.track_id)

	if TrackConfig.get_track_by_event_id(&"nordic_ice_masters").biome != RallyEnums.BiomeType.NORDIC_SNOW:
		return "TrackConfig lookup failed for nordic_ice_masters"
	return ""


func test_tiered_career_32_achievements_daily_replay_and_controls() -> String:
	# 1. Tiered championships, rival standings, sponsors, daily challenge seed & >= 30 achievements
	var tiers: Array[Dictionary] = CareerManager.get_championship_tiers()
	if tiers.size() < 4:
		return "Expected >= 4 championship tiers, got %d" % tiers.size()
	var achs: Array[Dictionary] = CareerManager.get_achievement_definitions()
	if achs.size() < 30:
		return "Expected >= 30 achievements, got %d" % achs.size()
	var prof: SaveProfileData = SaveProfileData.new()
	var standings: Array[Dictionary] = CareerManager.build_rival_standings(prof)
	if standings.size() != 12:
		return "Expected 12-entry rival standings table (player + 11 personas), got %d" % standings.size()
	var sponsors: Array[Dictionary] = CareerManager.get_sponsor_objectives(prof)
	if sponsors.size() < 4:
		return "Expected >= 4 sponsor objectives, got %d" % sponsors.size()
	var dc1: Dictionary = CareerManager.get_daily_challenge({"year": 2026, "month": 12, "day": 30})
	var dc2: Dictionary = CareerManager.get_daily_challenge({"year": 2026, "month": 12, "day": 30})
	var dc3: Dictionary = CareerManager.get_daily_challenge({"year": 2026, "month": 12, "day": 31})
	if int(dc1["seed"]) != int(dc2["seed"]) or int(dc1["seed"]) == int(dc3["seed"]):
		return "Daily challenge seed must be deterministic per date and vary across days"

	# 2. 30-second InstantReplayBuffer ring recording + playback
	var rep: InstantReplayBuffer = InstantReplayBuffer.new()
	for i: int in range(650):
		rep.record_sample(Vector3(0.0, 0.0, -float(i) * 0.5), Basis.IDENTITY, 20.0, 3, 4500.0, 0.0, 0.0, 0.05)
	if rep.get_sample_count() != InstantReplayBuffer.MAX_SAMPLES or rep.get_duration_s() < 28.0:
		return "Replay ring buffer failed 30s cap/duration (count=%d dur=%.1f)" % [rep.get_sample_count(), rep.get_duration_s()]
	if not rep.start_replay() or not bool(rep.step_replay(1.5).get("valid", false)):
		return "InstantReplayBuffer failed playback step"

	# 3. Manual/sequential gearbox & live brake-bias adjustment
	var car: RallyVehicleBody = RallyVehicleBody.new()
	car.set_manual_transmission(true)
	var manual_ok: bool = car.is_manual_transmission() and not car.config.automatic_gearbox
	var bias_before: float = car.config.brake_bias_front
	var bias_after: float = car.adjust_brake_bias(0.06)
	var bias_clamped: float = car.adjust_brake_bias(0.50)
	car.free()
	if not manual_ok or bias_after <= bias_before or bias_clamped > 0.781:
		return "Manual gearbox or live brake bias adjustment invalid"
	return ""
