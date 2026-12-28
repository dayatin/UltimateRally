extends RefCounted


func _cleanup_test_files(base_path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var p: String = base_path + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_save_roundtrip_tamper_detection_and_backup_recovery() -> String:
	var path: String = "user://test_saves/unit_profile.json"
	_cleanup_test_files(path)

	# Save #1 (becomes .bak after Save #2)
	var p1: SaveProfileData = SaveProfileData.new()
	p1.player_name = "RallyPro"
	p1.credits = 24500
	p1.best_endless_distance_m = 4320.5
	p1.unlocked_vehicles.append(&"rally_rwd_classic")
	if not SaveManager.save_profile(p1, path):
		_cleanup_test_files(path)
		return "Initial save_profile failed"

	# Save #2 (updates primary and rotates Save #1 to .bak)
	var p2: SaveProfileData = SaveProfileData.new()
	p2.player_name = "RallyPro"
	p2.credits = 31000
	p2.best_endless_distance_m = 6100.0
	if not SaveManager.save_profile(p2, path):
		_cleanup_test_files(path)
		return "Second save_profile failed"

	var load_ok: Dictionary = SaveManager.load_profile(path)
	if str(load_ok["status"]) != "OK" or (load_ok["profile"] as SaveProfileData).credits != 31000:
		_cleanup_test_files(path)
		return "Clean round-trip load failed: %s" % str(load_ok["status"])

	# Tamper with primary save on disk (unauthorized credit edit)
	var raw: String = FileAccess.get_file_as_string(path).replace("31000", "9999999")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(raw)
	f.close()

	var load_recovered: Dictionary = SaveManager.load_profile(path)
	var rec_status: String = str(load_recovered["status"])
	var rec_credits: int = (load_recovered["profile"] as SaveProfileData).credits

	# Corrupt backup too -> must safely fall back to default profile without crash
	var fb: FileAccess = FileAccess.open(path + ".bak", FileAccess.WRITE)
	fb.store_string("{broken json")
	fb.close()
	var load_reset: Dictionary = SaveManager.load_profile(path)
	var reset_status: String = str(load_reset["status"])
	_cleanup_test_files(path)

	if rec_status != "RECOVERED_FROM_BACKUP" or rec_credits != 24500:
		return "Tamper detection / backup recovery failed (status=%s, credits=%d)" % [rec_status, rec_credits]
	if reset_status != "RESET_CORRUPTED":
		return "Double-corruption fallback failed (status=%s)" % reset_status
	return ""


func test_full_r10_progression_save_load_and_backup_recovery() -> String:
	var path: String = "user://test_saves/r10_progression_profile.json"
	_cleanup_test_files(path)

	var p: SaveProfileData = SaveProfileData.new()
	p.credits = 20000
	p.best_endless_distance_m = 5600.0
	p.total_distance_km = 28.0
	CareerManager.record_event_result(p, &"club_forest_rally", 1, {"finished": true, "distance_m": 2500.0, "total_time_s": 81.5})
	CareerManager.purchase_upgrade(p, &"rally_fwd_junior", "engine_upgrade_level")
	CareerManager.purchase_upgrade(p, &"rally_fwd_junior", "turbo_upgrade_level")
	CareerManager.evaluate_and_unlock_achievements(p)
	var expected_credits: int = p.credits
	var expected_achs: int = p.unlocked_achievements.size()

	if not SaveManager.save_profile(p, path):
		_cleanup_test_files(path)
		return "Failed saving R10 progression profile"

	var loaded: Dictionary = SaveManager.load_profile(path)
	_cleanup_test_files(path)
	if str(loaded["status"]) != "OK":
		return "R10 progression save integrity failed on reload: %s" % str(loaded["status"])

	var out_p: SaveProfileData = loaded["profile"] as SaveProfileData
	var tuning: VehicleTuningSetup = VehicleTuningSetup.from_dict(out_p.vehicle_tunings.get("rally_fwd_junior", {}) as Dictionary)
	if out_p.credits != expected_credits or out_p.unlocked_achievements.size() != expected_achs:
		return "R10 credits or achievements lost on reload"
	if tuning.engine_upgrade_level != 1 or tuning.turbo_upgrade_level != 1:
		return "R10 vehicle upgrade levels lost on reload (eng=%d, trb=%d)" % [tuning.engine_upgrade_level, tuning.turbo_upgrade_level]
	return ""
