class_name SaveManager
extends RefCounted

const DEFAULT_SAVE_PATH: String = "user://saves/profile.json"
const INTEGRITY_DOMAIN_TAG: String = "UR_IH_SAVE_V1::"


static func compute_integrity_hash(canonical_payload_json: String) -> String:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update((INTEGRITY_DOMAIN_TAG + canonical_payload_json).to_utf8_buffer())
	return ctx.finish().hex_encode()


static func save_profile(profile: SaveProfileData, save_path: String = DEFAULT_SAVE_PATH) -> bool:
	var dir_path: String = save_path.get_base_dir()
	var err_mk: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	if err_mk != OK and err_mk != ERR_ALREADY_EXISTS:
		return false

	var payload_dict: Dictionary = SaveProfileData.from_dict(profile.to_dict()).to_dict()
	var payload_json: String = JSON.stringify(payload_dict, "", true)
	var digest: String = compute_integrity_hash(payload_json)
	var envelope: Dictionary = {
		"schema_version": SaveProfileData.CURRENT_SCHEMA_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"payload": payload_dict,
		"sha256_integrity": digest,
	}
	var full_json: String = JSON.stringify(envelope, "  ", true)

	var tmp_path: String = save_path + ".tmp"
	var bak_path: String = save_path + ".bak"

	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(full_json)
	f.flush()
	f.close()

	# Rotate previous verified save to .bak before atomic swap
	var abs_save: String = ProjectSettings.globalize_path(save_path)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_bak: String = ProjectSettings.globalize_path(bak_path)

	if FileAccess.file_exists(save_path):
		var prev_check: Dictionary = _try_read_verified(save_path)
		if bool(prev_check["ok"]):
			if FileAccess.file_exists(bak_path):
				DirAccess.remove_absolute(abs_bak)
			DirAccess.rename_absolute(abs_save, abs_bak)
		else:
			DirAccess.remove_absolute(abs_save)

	return DirAccess.rename_absolute(abs_tmp, abs_save) == OK


static func ensure_free_vehicles_unlocked(profile: SaveProfileData) -> void:
	if profile == null:
		return
	for entry: Dictionary in VehicleRoster.get_all_vehicles():
		if int(entry.get("cost", 0)) <= 0:
			var vid: StringName = entry["id"] as StringName
			if not (vid in profile.unlocked_vehicles):
				profile.unlocked_vehicles.append(vid)


static func load_profile(save_path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path + ".bak"):
		var fresh: SaveProfileData = SaveProfileData.new()
		ensure_free_vehicles_unlocked(fresh)
		return {"status": "NEW_PROFILE", "profile": fresh}

	var primary: Dictionary = _try_read_verified(save_path)
	if bool(primary["ok"]):
		var p_prof: SaveProfileData = primary["profile"] as SaveProfileData
		ensure_free_vehicles_unlocked(p_prof)
		return {"status": "OK", "profile": p_prof}

	var backup: Dictionary = _try_read_verified(save_path + ".bak")
	if bool(backup["ok"]):
		var b_prof: SaveProfileData = backup["profile"] as SaveProfileData
		ensure_free_vehicles_unlocked(b_prof)
		return {"status": "RECOVERED_FROM_BACKUP", "profile": b_prof}

	var fallback: SaveProfileData = SaveProfileData.new()
	ensure_free_vehicles_unlocked(fallback)
	return {"status": "RESET_CORRUPTED", "profile": fallback}


static func _try_read_verified(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false}
	var raw: String = FileAccess.get_file_as_string(path)
	var json_parser: JSON = JSON.new()
	if json_parser.parse(raw) != OK:
		return {"ok": false}
	var parsed: Variant = json_parser.data
	if not (parsed is Dictionary):
		return {"ok": false}
	var env: Dictionary = parsed as Dictionary
	if not env.has("payload") or not env.has("sha256_integrity"):
		return {"ok": false}
	if not (env["payload"] is Dictionary):
		return {"ok": false}

	var payload_dict: Dictionary = env["payload"] as Dictionary
	var hydrated: SaveProfileData = SaveProfileData.from_dict(payload_dict)
	var canonical: String = JSON.stringify(hydrated.to_dict(), "", true)
	var expected_hash: String = compute_integrity_hash(canonical)
	if str(env["sha256_integrity"]) != expected_hash:
		return {"ok": false}

	return {"ok": true, "profile": hydrated}
