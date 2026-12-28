extends RefCounted


func _rm(path: String) -> void:
	for suf: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suf))


func test_save_manager_fuzz_malformed_inputs_never_crash() -> String:
	var path: String = "user://test_saves/fuzz_profile.json"
	var payloads: Array[String] = [
		"",
		"null",
		"[]",
		"{not_valid_json",
		"{\"payload\": \"not_a_dict\", \"sha256_integrity\": \"deadbeef\"}",
		"{\"payload\": {\"credits\": -99999, \"graphics_tier\": 99}, \"sha256_integrity\": \"0000\"}",
	]
	for raw: String in payloads:
		_rm(path)
		var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		f.store_string(raw)
		f.close()
		var loaded: Dictionary = SaveManager.load_profile(path)
		var prof: SaveProfileData = loaded["profile"] as SaveProfileData
		if prof == null or prof.credits < 0 or prof.unlocked_vehicles.is_empty():
			_rm(path)
			return "Fuzz payload produced invalid fallback profile: %s" % raw
	_rm(path)

	# Verify direct SaveProfileData.from_dict clamps hostile values
	var hostile: SaveProfileData = SaveProfileData.from_dict({
		"player_name": "A".repeat(200),
		"credits": -50000,
		"graphics_tier": 999,
		"unlocked_vehicles": [],
		"audio_volumes": {"Master": 50.0},
	})
	if hostile.player_name.length() > 32 or hostile.credits < 0 or int(hostile.graphics_tier) > 3:
		return "SaveProfileData.from_dict failed to sanitize hostile values"
	if float(hostile.audio_volumes["Master"]) > 1.0:
		return "Audio volume not clamped to 1.0"
	return ""
