class_name CareerManager
extends RefCounted


static func get_championship_events() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for tc: TrackConfig in TrackConfig.get_all_tracks():
		events.append(tc.to_event_dict())
	return events


static func get_event_by_id(event_id: StringName) -> Dictionary:
	for ev: Dictionary in get_championship_events():
		if ev["id"] == event_id:
			return ev
	return {}


static func get_championship_points(position: int) -> int:
	match clampi(position, 1, 4):
		1: return 25
		2: return 18
		3: return 15
		_: return 10


static func is_event_unlocked(profile: SaveProfileData, event_id: StringName) -> bool:
	var events: Array[Dictionary] = get_championship_events()
	for i: int in range(events.size()):
		if events[i]["id"] == event_id:
			if i == 0:
				return true
			var prev_key: String = String(events[i - 1]["id"])
			return profile.career_events_completed.has(prev_key)
	return false


static func get_championship_summary(profile: SaveProfileData) -> Dictionary:
	var events: Array[Dictionary] = get_championship_events()
	var total_points: int = 0
	var completed_count: int = 0
	var gold_count: int = 0
	var silver_count: int = 0
	var bronze_count: int = 0
	var next_unlocked_event_id: StringName = &""
	for ev: Dictionary in events:
		var eid: StringName = ev["id"] as StringName
		var key: String = String(eid)
		if profile.career_events_completed.has(key):
			var best_pos: int = int(profile.career_events_completed[key])
			completed_count += 1
			total_points += get_championship_points(best_pos)
			if best_pos == 1:
				gold_count += 1
			elif best_pos == 2:
				silver_count += 1
			elif best_pos == 3:
				bronze_count += 1
		elif next_unlocked_event_id == &"" and is_event_unlocked(profile, eid):
			next_unlocked_event_id = eid
	var total_events: int = events.size()
	var completion_pct: float = (float(completed_count) / maxf(float(total_events), 1.0)) * 100.0
	return {
		"total_events": total_events,
		"completed_events": completed_count,
		"gold_medals": gold_count,
		"silver_medals": silver_count,
		"bronze_medals": bronze_count,
		"completion_pct": completion_pct,
		"next_unlocked_event_id": next_unlocked_event_id,
		"championship_points": total_points,
		"max_points": total_events * 25,
		"season_complete": completed_count >= total_events,
	}


static func record_event_result(
	profile: SaveProfileData,
	event_id: StringName,
	finish_position: int,
	race_result: Dictionary
) -> Dictionary:
	var ev: Dictionary = get_event_by_id(event_id)
	var dist_m: float = float(race_result.get("distance_m", 0.0))
	profile.total_distance_km += dist_m / 1000.0

	var mode_id: int = int(race_result.get("mode", -1))
	if mode_id == int(RaceModeController.RaceMode.ENDLESS_HORIZON):
		profile.best_endless_distance_m = maxf(profile.best_endless_distance_m, dist_m)
		var endless_payout: int = int(round(dist_m * 1.2 + float(race_result.get("drift_score", 0)) * 0.2))
		profile.credits += maxi(endless_payout, 0)
		return {"credits_earned": endless_payout, "medal": "ENDLESS"}
	elif mode_id == int(RaceModeController.RaceMode.DRIFT_ATTACK) and ev.is_empty():
		var drift_payout: int = int(round(float(race_result.get("drift_score", 0)) * 0.8))
		profile.credits += maxi(drift_payout, 0)
		return {"credits_earned": drift_payout, "medal": "DRIFT"}
	elif mode_id == int(RaceModeController.RaceMode.HILL_CLIMB) and ev.is_empty():
		var climb_payout: int = int(round(dist_m * 0.8 + float(race_result.get("elevation_gain_m", 0.0)) * 12.0))
		profile.credits += maxi(climb_payout, 0)
		return {"credits_earned": climb_payout, "medal": "HILL_CLIMB"}

	if not bool(race_result.get("finished", false)) or ev.is_empty():
		return {"credits_earned": 0, "medal": "DNF"}

	var pos_clamped: int = clampi(finish_position, 1, 4)
	var rewards: Dictionary = ev["rewards"] as Dictionary
	var payout: int = int(rewards.get(pos_clamped, 1000))
	profile.credits += payout

	var medal: String = "GOLD" if pos_clamped == 1 else ("SILVER" if pos_clamped == 2 else ("BRONZE" if pos_clamped == 3 else "FINISHED"))
	var key: String = String(event_id)
	var prev_best_pos: int = int(profile.career_events_completed.get(key, 99))
	var is_new_best_pos: bool = pos_clamped < prev_best_pos
	if is_new_best_pos:
		profile.career_events_completed[key] = pos_clamped

	var total_t: float = float(race_result.get("total_time_s", 0.0))
	var is_new_best_time: bool = false
	if total_t > 0.0:
		var prev_t: float = float(profile.stage_best_times_s.get(key, 999999.0))
		if total_t < prev_t:
			profile.stage_best_times_s[key] = total_t
			is_new_best_time = true

	return {
		"credits_earned": payout,
		"medal": medal,
		"position": pos_clamped,
		"is_new_best_position": is_new_best_pos,
		"is_new_best_time": is_new_best_time,
	}


static func purchase_vehicle(profile: SaveProfileData, vehicle_id: StringName) -> Dictionary:
	if vehicle_id in profile.unlocked_vehicles:
		return {"ok": false, "reason": "ALREADY_OWNED"}
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(vehicle_id)
	if entry["id"] != vehicle_id:
		return {"ok": false, "reason": "UNKNOWN_VEHICLE"}
	var cost: int = int(entry["cost"])
	if profile.credits < cost:
		return {"ok": false, "reason": "INSUFFICIENT_CREDITS", "missing": cost - profile.credits}
	profile.credits -= cost
	profile.unlocked_vehicles.append(vehicle_id)
	profile.active_vehicle_id = vehicle_id
	return {"ok": true, "remaining_credits": profile.credits}


static func get_upgrade_cost(current_level: int) -> int:
	match current_level:
		0: return 2500
		1: return 5000
		2: return 9000
		_: return -1 # Max level


static func purchase_upgrade(profile: SaveProfileData, vehicle_id: StringName, upgrade_key: String) -> Dictionary:
	if not (vehicle_id in profile.unlocked_vehicles):
		return {"ok": false, "reason": "VEHICLE_LOCKED"}
	var valid_keys: Array[String] = [
		"engine_upgrade_level",
		"turbo_upgrade_level",
		"suspension_upgrade_level",
		"brake_upgrade_level",
		"nitrous_level",
		"diff_level",
	]
	if not (upgrade_key in valid_keys):
		return {"ok": false, "reason": "UNKNOWN_UPGRADE"}
	var key_str: String = String(vehicle_id)
	var is_spec_only: bool = (upgrade_key == "nitrous_level" or upgrade_key == "diff_level")
	var spec: VehicleBuildSpec = profile.get_build_spec(vehicle_id)
	var raw: Dictionary = profile.vehicle_tunings.get(key_str, {}) as Dictionary
	var cur_lv: int = clampi(int(spec.get(upgrade_key)) if is_spec_only else int(raw.get(upgrade_key, 0)), 0, 3)
	if cur_lv >= 3:
		return {"ok": false, "reason": "MAX_LEVEL", "level": cur_lv}
	var cost: int = get_upgrade_cost(cur_lv)
	if profile.credits < cost:
		return {"ok": false, "reason": "INSUFFICIENT_CREDITS", "cost": cost}
	profile.credits -= cost
	var new_lv: int = cur_lv + 1
	if is_spec_only:
		spec.set(upgrade_key, new_lv)
		profile.set_build_spec(spec)
	else:
		var updated: Dictionary = raw.duplicate(true)
		updated[upgrade_key] = new_lv
		profile.vehicle_tunings[key_str] = VehicleTuningSetup.from_dict(updated).to_dict()
		match upgrade_key:
			"engine_upgrade_level": spec.engine_level = new_lv
			"turbo_upgrade_level": spec.turbo_level = new_lv
			"suspension_upgrade_level": spec.suspension_level = new_lv
			"brake_upgrade_level": spec.brake_level = new_lv
		profile.set_build_spec(spec)
	return {"ok": true, "level": new_lv, "cost": cost, "remaining_credits": profile.credits}


static func pay_for_service_repair(
	profile: SaveProfileData,
	damage_ctrl: VehicleDamageController,
	rig: RallyVehicleRig = null
) -> Dictionary:
	var cost: int = damage_ctrl.estimate_repair_cost()
	if cost <= 0:
		return {"ok": true, "cost": 0}
	if profile.credits < cost:
		return {"ok": false, "reason": "INSUFFICIENT_CREDITS", "cost": cost}
	profile.credits -= cost
	damage_ctrl.repair_all(rig)
	return {"ok": true, "cost": cost, "remaining_credits": profile.credits}


static func get_championship_tiers() -> Array[Dictionary]:
	return [
		{"tier": 1, "name": "Clubman Rally", "min_events": 0, "prize_bonus_cr": 5000, "events": ["club_forest_rally", "alpine_tarmac_cup", "savannah_dirt_rally"]},
		{"tier": 2, "name": "Regional GT", "min_events": 2, "prize_bonus_cr": 15000, "events": ["desert_canyon_run", "autumn_highland_rally", "coastal_cliff_rally"]},
		{"tier": 3, "name": "Urban Grand Prix", "min_events": 4, "prize_bonus_cr": 30000, "events": ["new_york_city_gp", "desert_city_mirage", "russian_city_winter_gp"]},
		{"tier": 4, "name": "World Legend", "min_events": 7, "prize_bonus_cr": 60000, "events": ["nordic_ice_masters", "volcanic_ash_sprint", "tropical_rain_rally", "night_mountain_rally"]},
	]


static func build_rival_standings(profile: SaveProfileData) -> Array[Dictionary]:
	var summary: Dictionary = get_championship_summary(profile)
	var player_pts: int = int(summary["championship_points"])
	var done_ev: int = int(summary["completed_events"])
	var rows: Array[Dictionary] = [{"name": profile.player_name, "points": player_pts, "is_player": true}]
	for i: int in range(mini(11, AiDifficultyProfile.DRIVER_PERSONAS.size())):
		var persona: Dictionary = AiDifficultyProfile.DRIVER_PERSONAS[i]
		var avg_per_ev: float = 21.5 - float(i) * 1.4
		var pts: int = int(round(maxf(float(done_ev) * avg_per_ev + float((11 - i) * 2), 0.0)))
		rows.append({"name": str(persona["name"]), "points": pts, "is_player": false})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["points"]) > int(b["points"]))
	return rows


static func get_sponsor_objectives(profile: SaveProfileData) -> Array[Dictionary]:
	var summary: Dictionary = get_championship_summary(profile)
	var done_ev: int = int(summary["completed_events"])
	var golds: int = int(summary["gold_medals"])
	var cars: int = profile.unlocked_vehicles.size()
	return [
		{"id": "sponsor_rookie", "sponsor": "Apex Oil", "title": "Complete 3 Championship Events", "progress": mini(done_ev, 3), "target": 3, "reward_cr": 6000, "completed": done_ev >= 3},
		{"id": "sponsor_gold", "sponsor": "Volt Turbo", "title": "Claim 3 Gold Medals", "progress": mini(golds, 3), "target": 3, "reward_cr": 12000, "completed": golds >= 3},
		{"id": "sponsor_distance", "sponsor": "Horizon Tyres", "title": "Drive 50 Total km", "progress": mini(int(profile.total_distance_km), 50), "target": 50, "reward_cr": 8500, "completed": profile.total_distance_km >= 50.0},
		{"id": "sponsor_garage", "sponsor": "Forge Wheels", "title": "Own 6 Rally Vehicles", "progress": mini(cars, 6), "target": 6, "reward_cr": 14000, "completed": cars >= 6},
	]


static func get_daily_challenge(date_dict: Dictionary = {}) -> Dictionary:
	var dt: Dictionary = date_dict if not date_dict.is_empty() else Time.get_date_dict_from_system()
	var y: int = int(dt.get("year", 2026))
	var m: int = int(dt.get("month", 12))
	var d: int = int(dt.get("day", 30))
	var seed_val: int = (y * 10000 + m * 100 + d) ^ 0x51A7C3
	var tracks: Array[TrackConfig] = TrackConfig.get_all_tracks()
	var tc: TrackConfig = tracks[absi(seed_val) % tracks.size()]
	var weathers: Array[WeatherState.WeatherType] = [
		WeatherState.WeatherType.CLEAR,
		WeatherState.WeatherType.OVERCAST,
		WeatherState.WeatherType.LIGHT_RAIN,
		WeatherState.WeatherType.DENSE_FOG,
		WeatherState.WeatherType.SNOWFALL,
	]
	return {
		"date_key": "%04d-%02d-%02d" % [y, m, d],
		"seed": absi(seed_val),
		"event_id": tc.event_id,
		"track_name": tc.display_name,
		"weather": weathers[absi(seed_val / 7) % weathers.size()],
		"target_time_s": 95.0 + float(absi(seed_val) % 45),
		"reward_cr": 15000,
	}


static func get_achievement_definitions() -> Array[Dictionary]:
	# Preserve the 4 original early-game milestones + expand catalog to 32 total achievements (>= 30).
	return [
		{"id": "first_finish", "title": "First Stage Cleared", "reward_cr": 1000},
		{"id": "endless_5km", "title": "Horizon Explorer", "reward_cr": 2500},
		{"id": "distance_25km", "title": "Rally Veteran", "reward_cr": 3000},
		{"id": "first_gold", "title": "Podium Winner", "reward_cr": 2500},
		{"id": "season_champion", "title": "Championship Crown", "reward_cr": 10000},
		{"id": "collector", "title": "Full Garage", "reward_cr": 7500},
		{"id": "events_2", "title": "Momentum Builder", "reward_cr": 1500},
		{"id": "events_4", "title": "Series Contender", "reward_cr": 3000},
		{"id": "events_6", "title": "Halfway Legend", "reward_cr": 5000},
		{"id": "events_8", "title": "Globe Trotter", "reward_cr": 6500},
		{"id": "events_10", "title": "Ten Stage Master", "reward_cr": 8500},
		{"id": "events_12", "title": "Almost Immortal", "reward_cr": 10000},
		{"id": "golds_2", "title": "Double Gold", "reward_cr": 3000},
		{"id": "golds_4", "title": "Golden Streak", "reward_cr": 5000},
		{"id": "golds_6", "title": "Dominant Force", "reward_cr": 7500},
		{"id": "golds_8", "title": "Ace of Stages", "reward_cr": 9500},
		{"id": "golds_10", "title": "Unstoppable", "reward_cr": 12000},
		{"id": "golds_13", "title": "Perfect Season", "reward_cr": 25000},
		{"id": "endless_10km", "title": "Long Haul", "reward_cr": 4000},
		{"id": "endless_20km", "title": "Endless Nomad", "reward_cr": 7500},
		{"id": "distance_50km", "title": "Half Century", "reward_cr": 4500},
		{"id": "distance_100km", "title": "Centurion Driver", "reward_cr": 8000},
		{"id": "distance_250km", "title": "Iron Marathon", "reward_cr": 15000},
		{"id": "collector_8", "title": "Curator", "reward_cr": 9000},
		{"id": "collector_12", "title": "Works Fleet", "reward_cr": 14000},
		{"id": "collector_18", "title": "Museum Owner", "reward_cr": 20000},
		{"id": "collector_23", "title": "Complete Collection", "reward_cr": 30000},
		{"id": "credits_50k", "title": "High Roller", "reward_cr": 5000},
		{"id": "credits_150k", "title": "Factory Patron", "reward_cr": 10000},
		{"id": "urban_nyc", "title": "Manhattan King", "reward_cr": 4000},
		{"id": "urban_desert", "title": "Mirage Master", "reward_cr": 4000},
		{"id": "urban_russian", "title": "Winter Tsar", "reward_cr": 4000},
	]


static func evaluate_and_unlock_achievements(profile: SaveProfileData) -> Array[Dictionary]:
	var summary: Dictionary = get_championship_summary(profile)
	var unlocked_now: Array[Dictionary] = []
	var done_ev: int = int(summary["completed_events"])
	var golds: int = int(summary["gold_medals"])
	var cars: int = profile.unlocked_vehicles.size()
	for ach: Dictionary in get_achievement_definitions():
		var aid: String = str(ach["id"])
		if aid in profile.unlocked_achievements:
			continue
		var earned: bool = false
		match aid:
			"first_finish": earned = done_ev >= 1 or profile.best_endless_distance_m >= 500.0
			"endless_5km": earned = profile.best_endless_distance_m >= 5000.0
			"distance_25km": earned = profile.total_distance_km >= 25.0
			"first_gold": earned = golds >= 1
			"season_champion": earned = bool(summary["season_complete"])
			"collector": earned = cars >= 4
			"events_2": earned = done_ev >= 2
			"events_4": earned = done_ev >= 4
			"events_6": earned = done_ev >= 6
			"events_8": earned = done_ev >= 8
			"events_10": earned = done_ev >= 10
			"events_12": earned = done_ev >= 12
			"golds_2": earned = golds >= 2
			"golds_4": earned = golds >= 4
			"golds_6": earned = golds >= 6
			"golds_8": earned = golds >= 8
			"golds_10": earned = golds >= 10
			"golds_13": earned = golds >= 13
			"endless_10km": earned = profile.best_endless_distance_m >= 10000.0
			"endless_20km": earned = profile.best_endless_distance_m >= 20000.0
			"distance_50km": earned = profile.total_distance_km >= 50.0
			"distance_100km": earned = profile.total_distance_km >= 100.0
			"distance_250km": earned = profile.total_distance_km >= 250.0
			"collector_8": earned = cars >= 8
			"collector_12": earned = cars >= 12
			"collector_18": earned = cars >= 18
			"collector_23": earned = cars >= 23
			"credits_50k": earned = profile.credits >= 50000
			"credits_150k": earned = profile.credits >= 150000
			"urban_nyc": earned = int(profile.career_events_completed.get("new_york_city_gp", 99)) == 1
			"urban_desert": earned = int(profile.career_events_completed.get("desert_city_mirage", 99)) == 1
			"urban_russian": earned = int(profile.career_events_completed.get("russian_city_winter_gp", 99)) == 1
		if earned:
			profile.unlocked_achievements.append(aid)
			profile.credits += int(ach["reward_cr"])
			unlocked_now.append(ach)
	return unlocked_now
