extends SceneTree

## S0.3.1 — Full-Lap Multi-Checkpoint Visual & Telemetry Audit Capture Harness
## Captures 0%, 15%, 35%, 55%, 75%, 90% spline checkpoints across all 13 tracks,
## plus Garage turntable, Night headlight throw, and Vehicle close-ups, and
## writes a structured audit_manifest.json for scripts/audit_frame_metrics.py.
##
## Usage (real GPU OpenGL3 window):
##   Godot --rendering-driver opengl3 --resolution 1280x720 --path game \
##     --script res://../scripts/capture_full_lap_audit.gd -- \
##     --tracks=all --out=docs/visual_checks/full_lap_audit
##
## Smoke / targeted subset:
##   Godot --rendering-driver opengl3 --resolution 1280x720 --path game \
##     --script res://../scripts/capture_full_lap_audit.gd -- \
##     --tracks=new_york_city_gp,desert_city_mirage,russian_city_winter_gp \
##     --checkpoints=0,55,90

const DEFAULT_CHECKPOINTS: Array[int] = [0, 15, 35, 55, 75, 90]


func _init() -> void:
	call_deferred("_run")


func _parse_args() -> Dictionary:
	var opts: Dictionary = {
		"tracks": "all",
		"checkpoints": DEFAULT_CHECKPOINTS.duplicate(),
		"out": "docs/visual_checks/full_lap_audit",
		"skip_garage": false,
		"skip_night": false,
		"skip_closeups": false,
	}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tracks="):
			opts["tracks"] = arg.substr(9).strip_edges()
		elif arg.begins_with("--checkpoints="):
			var raw_cps: PackedStringArray = arg.substr(14).split(",", false)
			var parsed: Array[int] = []
			for tok: String in raw_cps:
				parsed.append(clampi(int(tok.strip_edges()), 0, 98))
			if not parsed.is_empty():
				opts["checkpoints"] = parsed
		elif arg.begins_with("--out="):
			opts["out"] = arg.substr(6).strip_edges()
		elif arg == "--skip-garage":
			opts["skip_garage"] = true
		elif arg == "--skip-night":
			opts["skip_night"] = true
		elif arg == "--skip-closeups":
			opts["skip_closeups"] = true
	return opts


func _run() -> void:
	var opts: Dictionary = _parse_args()
	var out_rel: String = str(opts["out"])
	var out_abs: String = ProjectSettings.globalize_path("res://../").path_join(out_rel)
	DirAccess.make_dir_recursive_absolute(out_abs)

	var is_headless: bool = DisplayServer.get_name() == "headless"
	var captures: Array[Dictionary] = []

	var all_tracks: Array[TrackConfig] = TrackConfig.get_all_tracks()
	var filter_raw: String = str(opts["tracks"])
	var selected_tracks: Array[TrackConfig] = []
	if filter_raw == "all" or filter_raw.is_empty():
		selected_tracks = all_tracks
	else:
		var wanted: PackedStringArray = filter_raw.split(",", false)
		for tc: TrackConfig in all_tracks:
			if String(tc.event_id) in wanted:
				selected_tracks.append(tc)

	var checkpoints: Array[int] = opts["checkpoints"] as Array[int]
	print("AUDIT_CAPTURE_START tracks=%d checkpoints=%d headless=%s out=%s" % [
		selected_tracks.size(), checkpoints.size(), str(is_headless), out_abs
	])

	# 1. Full-lap multi-checkpoint captures across selected tracks
	for tc: TrackConfig in selected_tracks:
		var track_entries: Array[Dictionary] = await _capture_track_checkpoints(tc, checkpoints, out_abs, is_headless)
		captures.append_array(track_entries)

	# 2. Garage turntable capture
	if not bool(opts["skip_garage"]):
		var g_entry: Dictionary = await _capture_garage(out_abs, is_headless)
		if not g_entry.is_empty():
			captures.append(g_entry)

	# 3. Dedicated night headlight throw capture
	if not bool(opts["skip_night"]):
		var night_entries: Array[Dictionary] = await _capture_night_headlights(out_abs, is_headless)
		captures.append_array(night_entries)

	# 4. Vehicle exterior close-ups (procedural WRC + CC0 GLB)
	if not bool(opts["skip_closeups"]):
		var cu_entries: Array[Dictionary] = await _capture_vehicle_closeups(out_abs, is_headless)
		captures.append_array(cu_entries)

	var manifest: Dictionary = {
		"schema_version": 1,
		"headless": is_headless,
		"tracks_captured": selected_tracks.size(),
		"checkpoints_pct": checkpoints,
		"total_captures": captures.size(),
		"captures": captures,
	}
	var manifest_path: String = out_abs.path_join("audit_manifest.json")
	var f: FileAccess = FileAccess.open(manifest_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(manifest, "\t"))
		f.close()
	print("AUDIT_CAPTURE_DONE total=%d manifest=%s" % [captures.size(), manifest_path])
	StageLaunchConfig.configure_endless()
	_reset_world_origin()
	quit(0)


func _capture_track_checkpoints(
	tc: TrackConfig,
	checkpoints: Array[int],
	out_abs: String,
	is_headless: bool
) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	StageLaunchConfig.configure_track(tc)
	var packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var stage: Node3D = packed.instantiate() as Node3D
	root.add_child(stage)
	await _settle_frames(12, 4)

	var is_urban: bool = (
		tc.biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or tc.biome == RallyEnums.BiomeType.DESERT_CITY
		or tc.biome == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	var is_night: bool = tc.time_of_day_hour < 6.0 or tc.time_of_day_hour >= 19.5
	var stage_len: float = maxf(tc.length_m, 1200.0)
	var pv: Node3D = stage.get("player_vehicle") as Node3D
	var streamer: Object = stage.get("streamer") as Object
	if streamer != null:
		streamer.set("use_background_threads", false)
	var landmark_root: Node3D = stage.get("landmark_root") as Node3D

	# Collect unique vehicle plates once per track grid
	var grid_plates: Array[String] = _collect_stage_plates(stage)

	for pct: int in checkpoints:
		var target_d: float = maxf(10.0, stage_len * (float(pct) / 100.0))
		if pv != null and streamer != null and streamer.get("spline") != null:
			var spline_obj: Object = streamer.get("spline") as Object
			var is_loop: bool = bool(spline_obj.get("closed_loop"))
			if is_loop:
				var loop_len: float = float(spline_obj.get("loop_length_m"))
				if loop_len > 100.0:
					target_d = fposmod(maxf(10.0, loop_len * (float(pct) / 100.0)), loop_len)
			var s: Object = spline_obj.call("sample_at_distance", target_d) as Object
			var world_pos: Vector3 = (s.get("position") as Vector3) + Vector3(0.0, 0.72, 0.0)
			if pv is RigidBody3D:
				(pv as RigidBody3D).linear_velocity = Vector3.ZERO
				(pv as RigidBody3D).angular_velocity = Vector3.ZERO
			# Reset streamer focus distance before update_for_focus() so large checkpoint jumps
			# (>160m projection search window) always stream the actual road chunks at target_d.
			streamer.set("current_distance_m", target_d)
			pv.global_position = world_pos - _get_world_offset()
			pv.global_transform.basis = Basis.looking_at(s.get("forward") as Vector3, Vector3.UP)
			streamer.call("update_for_focus", world_pos - _get_world_offset())
			if landmark_root != null:
				var lm_script: GDScript = load("res://src/world/track_landmark_library.gd") as GDScript
				if lm_script != null:
					lm_script.call("update_spatial_streaming", landmark_root, world_pos - _get_world_offset(), 640.0)
			var cam_rig: Node = stage.get("camera_rig") as Node
			if cam_rig != null and cam_rig.has_method("snap_to_target"):
				cam_rig.call("snap_to_target", pv.global_transform)
		await _settle_frames(14, 6)

		var fname: String = "%s_cp%02d.png" % [String(tc.event_id), pct]
		var img_path: String = out_abs.path_join(fname)
		var saved: bool = _save_viewport_png(img_path, is_headless)

		var surf_info: Dictionary = _sample_surface_truth(stage, pv, streamer, target_d)
		var prop_count_150m: int = _count_nearby_urban_props(stage, pv, 150.0)
		var draw_calls: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var primitives: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		var ai_arr: Array = stage.get("ai_vehicles") as Array

		entries.append({
			"kind": "track_checkpoint",
			"event_id": String(tc.event_id),
			"track_name": tc.display_name,
			"biome": int(tc.biome),
			"is_urban": is_urban,
			"is_night": is_night,
			"checkpoint_pct": pct,
			"spline_dist_m": snappedf(target_d, 0.1),
			"stage_length_m": stage_len,
			"image_file": fname if saved else "",
			"image_path": img_path if saved else "",
			"hud_surface_label": str(surf_info["hud_label"]),
			"expected_road_surface": str(surf_info["expected_label"]),
			"urban_prop_count_150m": prop_count_150m,
			"draw_calls": draw_calls,
			"primitives": primitives,
			"plates": grid_plates,
			"ai_count": ai_arr.size() if ai_arr != null else 0,
		})
		print("CAPTURED %s cp=%02d%% props150m=%d dc=%d hud=%s" % [
			String(tc.event_id), pct, prop_count_150m, draw_calls, str(surf_info["hud_label"])
		])

	stage.queue_free()
	await _settle_frames(4, 2)
	_reset_world_origin()
	return entries


func _capture_garage(out_abs: String, is_headless: bool) -> Dictionary:
	var packed: PackedScene = load("res://scenes/garage/garage_menu.tscn") as PackedScene
	if packed == null:
		return {}
	var garage: Node = packed.instantiate()
	if garage == null:
		return {}
	root.add_child(garage)
	await _settle_frames(10, 6)
	var fname: String = "garage_turntable.png"
	var img_path: String = out_abs.path_join(fname)
	var saved: bool = _save_viewport_png(img_path, is_headless)
	var draw_calls: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	garage.queue_free()
	await _settle_frames(4, 2)
	return {
		"kind": "garage",
		"event_id": "garage_turntable",
		"is_urban": false,
		"is_night": false,
		"image_file": fname if saved else "",
		"image_path": img_path if saved else "",
		"draw_calls": draw_calls,
	}


func _capture_night_headlights(out_abs: String, is_headless: bool) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var tc: TrackConfig = TrackConfig.get_track_by_event_id(&"night_mountain_rally")
	if tc == null:
		return entries
	StageLaunchConfig.configure_track(tc)
	var packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var stage: Node3D = packed.instantiate() as Node3D
	root.add_child(stage)
	await _settle_frames(14, 6)

	var fname: String = "night_headlight_throw.png"
	var img_path: String = out_abs.path_join(fname)
	var saved: bool = _save_viewport_png(img_path, is_headless)
	var draw_calls: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	entries.append({
		"kind": "night_headlights",
		"event_id": "night_mountain_rally",
		"is_urban": false,
		"is_night": true,
		"image_file": fname if saved else "",
		"image_path": img_path if saved else "",
		"draw_calls": draw_calls,
		"plates": _collect_stage_plates(stage),
	})

	stage.queue_free()
	await _settle_frames(4, 2)
	_reset_world_origin()
	return entries


func _capture_vehicle_closeups(out_abs: String, is_headless: bool) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var vehicle_ids: Array[StringName] = [&"rally_awd_wrc", &"cc0_quaternius_dakar"]
	var packed: PackedScene = load("res://scenes/garage/garage_menu.tscn") as PackedScene
	if packed == null:
		return entries
	var garage: Node = packed.instantiate()
	if garage == null:
		return entries
	root.add_child(garage)
	await _settle_frames(6, 4)

	var roster: Array[Dictionary] = VehicleRoster.get_all_vehicles()
	for vid: StringName in vehicle_ids:
		for idx: int in range(roster.size()):
			if (roster[idx]["id"] as StringName) == vid:
				garage.set("selected_index", idx)
				if garage.has_method("_refresh_vehicle_view"):
					garage.call("_refresh_vehicle_view")
				break
		await _settle_frames(8, 5)
		var fname: String = "closeup_%s.png" % String(vid)
		var img_path: String = out_abs.path_join(fname)
		var saved: bool = _save_viewport_png(img_path, is_headless)
		entries.append({
			"kind": "vehicle_closeup",
			"event_id": String(vid),
			"is_urban": false,
			"is_night": false,
			"image_file": fname if saved else "",
			"image_path": img_path if saved else "",
			"draw_calls": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		})

	garage.queue_free()
	await _settle_frames(4, 2)
	return entries


func _collect_stage_plates(stage: Node3D) -> Array[String]:
	var plates: Array[String] = []
	var p_rig: Object = stage.get("player_rig") as Object
	if p_rig != null:
		var pt: String = str(p_rig.get("applied_plate_text"))
		if not pt.is_empty():
			plates.append(pt)
	var ai_rigs_arr: Array = stage.get("ai_rigs") as Array
	if ai_rigs_arr != null:
		for r_var: Variant in ai_rigs_arr:
			var r: Object = r_var as Object
			if r != null:
				var rt: String = str(r.get("applied_plate_text"))
				if not rt.is_empty():
					plates.append(rt)
	return plates


func _sample_surface_truth(stage: Node3D, pv: Node3D, streamer: Object, target_d: float) -> Dictionary:
	var hud_label: String = "UNKNOWN"
	var hud: Node = stage.get("hud") as Node
	if hud != null:
		var sl: Label = hud.get("surface_label") as Label
		if sl != null and not sl.text.is_empty():
			hud_label = sl.text.strip_edges().to_upper()
	var expected_label: String = "UNKNOWN"
	if streamer != null and streamer.get("spline") != null and pv != null:
		var cb: Callable = pv.get("surface_query_callback") as Callable
		if cb.is_valid():
			var spline_obj: Object = streamer.get("spline") as Object
			var s: Object = spline_obj.call("sample_at_distance", target_d) as Object
			# surface_query_callback expects local-space position (it adds accumulated origin offset internally).
			var hit: Object = cb.call((s.get("position") as Vector3) - _get_world_offset()) as Object
			if hit != null:
				var st_keys: Array = RallyEnums.SurfaceType.keys()
				var st_idx: int = int(hit.get("surface_type"))
				expected_label = str(st_keys[st_idx]).to_upper() if st_idx >= 0 and st_idx < st_keys.size() else "UNKNOWN"
				if hud_label == "UNKNOWN":
					hud_label = expected_label
	return {"hud_label": hud_label, "expected_label": expected_label}


func _count_nearby_urban_props(stage: Node3D, pv: Node3D, radius_m: float) -> int:
	if pv == null:
		return 0
	var count: int = 0
	var p_pos: Vector3 = pv.global_position
	var r2: float = radius_m * radius_m
	var roots: Array[Node] = []
	var lm_root: Node = stage.get("landmark_root") as Node
	if lm_root != null:
		roots.append(lm_root)
	var streamer: Node = stage.get("streamer") as Node
	if streamer != null:
		roots.append(streamer)
	for root_n: Node in roots:
		count += _count_props_recursive(root_n, p_pos, r2)
	return count


func _count_props_recursive(node: Node, origin: Vector3, radius_sq: float) -> int:
	var total: int = 0
	var mmi: MultiMeshInstance3D = node as MultiMeshInstance3D
	if mmi != null and mmi.visible and mmi.multimesh != null:
		var ic: int = mmi.multimesh.visible_instance_count
		if ic < 0:
			ic = mmi.multimesh.instance_count
		var base_xf: Transform3D = mmi.global_transform
		for i: int in range(ic):
			var xf: Transform3D = base_xf * mmi.multimesh.get_instance_transform(i)
			if xf.origin.distance_squared_to(origin) <= radius_sq:
				total += 1
		return total
	var n3: Node3D = node as Node3D
	if n3 != null and n3.visible:
		var nm: String = n3.name.to_lower()
		if nm.begins_with("lm_") or nm.contains("prop") or nm.contains("building") or nm.contains("lamp") or nm.contains("tree") or nm.contains("bench") or nm.contains("traffic") or nm.contains("ped") or nm.contains("parked"):
			if n3.global_position.distance_squared_to(origin) <= radius_sq:
				total += 1
	for child: Node in node.get_children():
		total += _count_props_recursive(child, origin, radius_sq)
	return total


func _save_viewport_png(abs_path: String, is_headless: bool) -> bool:
	if is_headless:
		return false
	var tex: ViewportTexture = root.get_texture()
	if tex == null:
		return false
	var img: Image = tex.get_image()
	if img == null or img.get_width() <= 0:
		return false
	return img.save_png(abs_path) == OK


func _settle_frames(phys_n: int, proc_n: int) -> void:
	for _i: int in range(phys_n):
		await physics_frame
	for _j: int in range(proc_n):
		await process_frame


func _get_world_offset() -> Vector3:
	var wo: Node = root.get_node_or_null("/root/WorldOrigin")
	if wo != null:
		var v: Variant = wo.get("accumulated_world_offset")
		if v is Vector3:
			return v as Vector3
	return Vector3.ZERO


func _reset_world_origin() -> void:
	var wo: Node = root.get_node_or_null("/root/WorldOrigin")
	if wo != null and wo.has_method("reset_origin"):
		wo.call("reset_origin")
