class_name VehicleBuildSpec
extends Resource

## Canonical single-source-of-truth vehicle build specification (EC-11).
## Covers vehicle identity, exterior visuals, unique license plate, wheels/brakes,
## aero/glass, and mechanical upgrades (engine/turbo/nitrous/suspension/brake/diff).

const VALID_FINISHES: Array[StringName] = [&"gloss", &"metallic", &"matte", &"satin", &"pearl"]
const VALID_RIMS: Array[StringName] = [&"rally_multi", &"turbines", &"mesh_gold", &"steel_raid"]
const VALID_TYRES: Array[StringName] = [&"all_terrain", &"tarmac_soft", &"gravel_chunk", &"snow_stud"]
const VALID_AERO: Array[StringName] = [&"stock", &"rally_wing", &"widebody_gp", &"clean_street"]

const AI_TEAM_LIVERIES: Array[Dictionary] = [
	{"livery_id": &"cobalt_apex", "paint_hex": "1a52c7", "secondary_hex": "ebf0f5", "rim_hex": "d4d9e0", "caliper_hex": "f2b705", "finish": &"metallic", "num": "12"},
	{"livery_id": &"solar_horizon", "paint_hex": "e0ad14", "secondary_hex": "1e242e", "rim_hex": "2c3038", "caliper_hex": "d9211a", "finish": &"gloss", "num": "24"},
	{"livery_id": &"alpine_emerald", "paint_hex": "1a8f47", "secondary_hex": "ecece6", "rim_hex": "d8c068", "caliper_hex": "e6392e", "finish": &"metallic", "num": "31"},
	{"livery_id": &"nordic_ice", "paint_hex": "3b8ec2", "secondary_hex": "0f1e36", "rim_hex": "e6ebf0", "caliper_hex": "00a8e8", "finish": &"pearl", "num": "42"},
	{"livery_id": &"sahara_gold", "paint_hex": "c97a16", "secondary_hex": "241c15", "rim_hex": "302c28", "caliper_hex": "f54e1e", "finish": &"satin", "num": "55"},
	{"livery_id": &"crimson_works", "paint_hex": "b81d18", "secondary_hex": "f2f2f0", "rim_hex": "c7ccd4", "caliper_hex": "ffd000", "finish": &"metallic", "num": "68"},
	{"livery_id": &"midnight_carbon", "paint_hex": "242933", "secondary_hex": "e63926", "rim_hex": "b8221c", "caliper_hex": "ff6b00", "finish": &"matte", "num": "77"},
	{"livery_id": &"martini_silver", "paint_hex": "c7ccd4", "secondary_hex": "1b3d8a", "rim_hex": "e2e6eb", "caliper_hex": "cc1f1a", "finish": &"metallic", "num": "83"},
	{"livery_id": &"papaya_gt", "paint_hex": "e86a17", "secondary_hex": "171d26", "rim_hex": "242830", "caliper_hex": "1fb6ff", "finish": &"gloss", "num": "91"},
	{"livery_id": &"royal_violet", "paint_hex": "5e2a8c", "secondary_hex": "e6d9f2", "rim_hex": "d4c48a", "caliper_hex": "ff4d8d", "finish": &"pearl", "num": "19"},
	{"livery_id": &"gulf_sky", "paint_hex": "58a8d8", "secondary_hex": "f06a1a", "rim_hex": "282c34", "caliper_hex": "f06a1a", "finish": &"gloss", "num": "27"},
	{"livery_id": &"titanium_pro", "paint_hex": "68707a", "secondary_hex": "b8e61e", "rim_hex": "22262c", "caliper_hex": "a6e61e", "finish": &"satin", "num": "64"},
]

# Identity & Exterior Visuals
@export var vehicle_id: StringName = &"rally_fwd_junior"
@export var livery_id: StringName = &"factory_crimson"
@export var paint_hex: String = "c21714"
@export var secondary_hex: String = "1c2129"
@export var paint_finish: StringName = &"metallic"
@export var plate_text: String = "HRZ-101"

# Wheels, Brakes, Aero & Glass
@export var rim_style: StringName = &"rally_multi"
@export var rim_color_hex: String = "c2c7d1"
@export var caliper_color_hex: String = "d9211a"
@export var tyre_compound: StringName = &"all_terrain"
@export var aero_kit: StringName = &"rally_wing"
@export var mudflaps_installed: bool = true
@export_range(0.08, 0.65, 0.02) var window_tint: float = 0.28

# Mechanical Upgrade Levels (0 = Stock, 1 = Street, 2 = Sport, 3 = Works Pro)
@export_range(0, 3, 1) var engine_level: int = 0
@export_range(0, 3, 1) var turbo_level: int = 0
@export_range(0, 3, 1) var nitrous_level: int = 0
@export_range(0, 3, 1) var suspension_level: int = 0
@export_range(0, 3, 1) var brake_level: int = 0
@export_range(0, 3, 1) var diff_level: int = 0


static func generate_plate_for_id(vid: StringName, slot_idx: int = 0) -> String:
	var s: String = String(vid)
	var h: int = 5381 + slot_idx * 97
	for i: int in range(s.length()):
		h = ((h * 33) + s.unicode_at(i)) & 0x7FFFFFFF
	var prefixes: Array[String] = ["NY", "DX", "RU", "AL", "NR", "GT", "RS", "WR"]
	var pfx: String = prefixes[(h + slot_idx) % prefixes.size()]
	var num: int = 100 + ((h / 7 + slot_idx * 37) % 899)
	return "%s-%03d" % [pfx, num]


static func sanitize_plate(raw: String, fallback_vid: StringName = &"rally_fwd_junior", slot_idx: int = 0) -> String:
	var cleaned: String = ""
	var up: String = raw.strip_edges().to_upper()
	for i: int in range(up.length()):
		var ch: String = up.substr(i, 1)
		var code: int = ch.unicode_at(0)
		var is_alnum: bool = (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or ch == "-"
		if is_alnum:
			cleaned += ch
			if cleaned.length() >= 8:
				break
	if cleaned.is_empty() or cleaned == "UR-07":
		return generate_plate_for_id(fallback_vid, slot_idx)
	return cleaned


static func sanitize_hex(raw: String, fallback: String) -> String:
	var h: String = raw.strip_edges().trim_prefix("#").to_lower()
	if h.length() == 6 and Color.html_is_valid(h):
		return h
	return fallback


static func from_roster_entry(entry: Dictionary, slot_idx: int = 0) -> VehicleBuildSpec:
	var spec: VehicleBuildSpec = VehicleBuildSpec.new()
	var vid: StringName = entry.get("id", &"rally_fwd_junior") as StringName
	spec.vehicle_id = vid
	var pcol: Color = entry.get("primary_color", Color(0.76, 0.09, 0.08)) as Color
	var scol: Color = entry.get("secondary_color", Color(0.11, 0.13, 0.16)) as Color
	spec.paint_hex = pcol.to_html(false)
	spec.secondary_hex = scol.to_html(false)
	spec.plate_text = generate_plate_for_id(vid, slot_idx)
	return spec


static func create_ai_team_spec(entry: Dictionary, slot_idx: int, used_plates: Array[String] = []) -> VehicleBuildSpec:
	var spec: VehicleBuildSpec = from_roster_entry(entry, slot_idx)
	var team: Dictionary = AI_TEAM_LIVERIES[absi(slot_idx - 1) % AI_TEAM_LIVERIES.size()]
	spec.livery_id = team["livery_id"] as StringName
	spec.paint_hex = str(team["paint_hex"])
	spec.secondary_hex = str(team["secondary_hex"])
	spec.rim_color_hex = str(team["rim_hex"])
	spec.caliper_color_hex = str(team["caliper_hex"])
	spec.paint_finish = team["finish"] as StringName
	var attempt: int = slot_idx
	var candidate: String = generate_plate_for_id(spec.vehicle_id, attempt)
	while candidate == "UR-07" or candidate in used_plates:
		attempt += 1
		candidate = generate_plate_for_id(spec.vehicle_id, attempt)
	spec.plate_text = candidate
	return spec


func get_race_number() -> String:
	var digits: String = ""
	for i: int in range(plate_text.length()):
		var ch: String = plate_text.substr(i, 1)
		var code: int = ch.unicode_at(0)
		if code >= 48 and code <= 57:
			digits += ch
	if digits.length() >= 2:
		var num_str: String = digits.substr(digits.length() - 2, 2)
		if num_str != "07" and num_str != "00":
			return num_str
	var s: String = String(vehicle_id) + "|" + plate_text
	var h: int = 17
	for i: int in range(s.length()):
		h = ((h * 31) + s.unicode_at(i)) & 0x7FFFFFFF
	var n: int = 10 + (h % 89)
	return "%02d" % n


static func from_tuning_setup(vid: StringName, setup: VehicleTuningSetup, slot_idx: int = 0) -> VehicleBuildSpec:
	var spec: VehicleBuildSpec = VehicleBuildSpec.new()
	spec.vehicle_id = vid
	spec.plate_text = generate_plate_for_id(vid, slot_idx)
	if setup == null:
		return spec
	spec.livery_id = StringName(setup.livery_name.to_lower().replace(" ", "_"))
	spec.paint_hex = setup.primary_color.to_html(false)
	spec.secondary_hex = setup.secondary_color.to_html(false)
	spec.paint_finish = &"matte" if setup.paint_roughness >= 0.45 else (&"metallic" if setup.paint_metallic >= 0.45 else &"gloss")
	spec.rim_color_hex = setup.wheel_rim_color.to_html(false)
	spec.tyre_compound = setup.tyre_compound if setup.tyre_compound in VALID_TYRES else &"all_terrain"
	spec.aero_kit = &"rally_wing" if setup.rear_wing_installed else &"clean_street"
	spec.mudflaps_installed = setup.mudflaps_installed
	spec.engine_level = clampi(setup.engine_upgrade_level, 0, 3)
	spec.turbo_level = clampi(setup.turbo_upgrade_level, 0, 3)
	spec.suspension_level = clampi(setup.suspension_upgrade_level, 0, 3)
	spec.brake_level = clampi(setup.brake_upgrade_level, 0, 3)
	return spec


func to_tuning_setup() -> VehicleTuningSetup:
	var setup: VehicleTuningSetup = VehicleTuningSetup.new()
	setup.livery_name = String(livery_id).replace("_", " ").capitalize()
	setup.primary_color = get_paint_color()
	setup.secondary_color = get_secondary_color()
	setup.paint_metallic = get_paint_metallic()
	setup.paint_roughness = get_paint_roughness()
	setup.wheel_rim_color = get_rim_color()
	setup.tyre_compound = tyre_compound
	setup.rear_wing_installed = (aero_kit != &"clean_street")
	setup.mudflaps_installed = mudflaps_installed
	setup.engine_upgrade_level = clampi(engine_level, 0, 3)
	setup.turbo_upgrade_level = clampi(turbo_level, 0, 3)
	setup.suspension_upgrade_level = clampi(suspension_level, 0, 3)
	setup.brake_upgrade_level = clampi(brake_level, 0, 3)
	return setup


func get_paint_color() -> Color:
	return Color.html(sanitize_hex(paint_hex, "c21714"))


func get_secondary_color() -> Color:
	return Color.html(sanitize_hex(secondary_hex, "1c2129"))


func get_rim_color() -> Color:
	return Color.html(sanitize_hex(rim_color_hex, "c2c7d1"))


func get_caliper_color() -> Color:
	return Color.html(sanitize_hex(caliper_color_hex, "d9211a"))


func get_paint_metallic() -> float:
	match paint_finish:
		&"matte":
			return 0.08
		&"satin":
			return 0.32
		&"gloss":
			return 0.22
		&"pearl":
			return 0.78
		_:
			return 0.62


func get_paint_roughness() -> float:
	match paint_finish:
		&"matte":
			return 0.58
		&"satin":
			return 0.36
		&"gloss":
			return 0.16
		&"pearl":
			return 0.14
		_:
			return 0.20


func apply_to_config(base_config: VehicleConfig) -> VehicleConfig:
	var tuned: VehicleConfig = base_config.duplicate(true) as VehicleConfig
	var eng_lv: int = clampi(engine_level, 0, 3)
	var trb_lv: int = clampi(turbo_level, 0, 3)
	var sus_lv: int = clampi(suspension_level, 0, 3)
	var brk_lv: int = clampi(brake_level, 0, 3)
	var dif_lv: int = clampi(diff_level, 0, 3)

	tuned.peak_torque_nm = base_config.peak_torque_nm * (1.0 + 0.05 * float(eng_lv))
	tuned.max_boost_bar = base_config.max_boost_bar + 0.08 * float(trb_lv)
	var sus_mult: float = 1.0 + 0.06 * float(sus_lv)
	tuned.damper_bump_front *= sus_mult
	tuned.damper_rebound_front *= sus_mult
	tuned.damper_bump_rear *= sus_mult
	tuned.damper_rebound_rear *= sus_mult
	tuned.max_brake_torque_nm = base_config.max_brake_torque_nm * (1.0 + 0.06 * float(brk_lv))
	tuned.lsd_lock_ratio = clampf(base_config.lsd_lock_ratio + 0.06 * float(dif_lv), 0.20, 0.90)

	match tyre_compound:
		&"tarmac_soft":
			tuned.drag_coefficient *= 0.98
		&"gravel_chunk":
			tuned.drag_coefficient *= 1.02
		&"snow_stud":
			tuned.drag_coefficient *= 1.04
		_:
			pass

	match aero_kit:
		&"clean_street":
			tuned.downforce_coefficient = base_config.downforce_coefficient * 0.55
			tuned.drag_coefficient *= 0.96
		&"widebody_gp":
			tuned.downforce_coefficient = base_config.downforce_coefficient * 1.22
			tuned.drag_coefficient *= 1.04
		&"rally_wing":
			tuned.downforce_coefficient = base_config.downforce_coefficient * 1.08
		_:
			pass

	return tuned


func to_dict() -> Dictionary:
	return {
		"vehicle_id": String(vehicle_id),
		"livery_id": String(livery_id),
		"paint_hex": sanitize_hex(paint_hex, "c21714"),
		"secondary_hex": sanitize_hex(secondary_hex, "1c2129"),
		"paint_finish": String(paint_finish),
		"plate_text": sanitize_plate(plate_text, vehicle_id),
		"rim_style": String(rim_style),
		"rim_color_hex": sanitize_hex(rim_color_hex, "c2c7d1"),
		"caliper_color_hex": sanitize_hex(caliper_color_hex, "d9211a"),
		"tyre_compound": String(tyre_compound),
		"aero_kit": String(aero_kit),
		"mudflaps_installed": mudflaps_installed,
		"window_tint": clampf(window_tint, 0.08, 0.65),
		"engine_level": clampi(engine_level, 0, 3),
		"turbo_level": clampi(turbo_level, 0, 3),
		"nitrous_level": clampi(nitrous_level, 0, 3),
		"suspension_level": clampi(suspension_level, 0, 3),
		"brake_level": clampi(brake_level, 0, 3),
		"diff_level": clampi(diff_level, 0, 3),
	}


static func from_dict(data: Dictionary) -> VehicleBuildSpec:
	var s: VehicleBuildSpec = VehicleBuildSpec.new()
	if data.has("vehicle_id"):
		s.vehicle_id = StringName(str(data["vehicle_id"]))
	if data.has("livery_id"):
		s.livery_id = StringName(str(data["livery_id"]))
	if data.has("paint_hex"):
		s.paint_hex = sanitize_hex(str(data["paint_hex"]), s.paint_hex)
	if data.has("secondary_hex"):
		s.secondary_hex = sanitize_hex(str(data["secondary_hex"]), s.secondary_hex)
	if data.has("paint_finish"):
		var f: StringName = StringName(str(data["paint_finish"]))
		s.paint_finish = f if f in VALID_FINISHES else &"metallic"
	if data.has("plate_text"):
		s.plate_text = sanitize_plate(str(data["plate_text"]), s.vehicle_id)
	else:
		s.plate_text = generate_plate_for_id(s.vehicle_id)
	if data.has("rim_style"):
		var r: StringName = StringName(str(data["rim_style"]))
		s.rim_style = r if r in VALID_RIMS else &"rally_multi"
	if data.has("rim_color_hex"):
		s.rim_color_hex = sanitize_hex(str(data["rim_color_hex"]), s.rim_color_hex)
	if data.has("caliper_color_hex"):
		s.caliper_color_hex = sanitize_hex(str(data["caliper_color_hex"]), s.caliper_color_hex)
	if data.has("tyre_compound"):
		var t: StringName = StringName(str(data["tyre_compound"]))
		s.tyre_compound = t if t in VALID_TYRES else &"all_terrain"
	if data.has("aero_kit"):
		var a: StringName = StringName(str(data["aero_kit"]))
		s.aero_kit = a if a in VALID_AERO else &"rally_wing"
	if data.has("mudflaps_installed"):
		s.mudflaps_installed = bool(data["mudflaps_installed"])
	if data.has("window_tint"):
		s.window_tint = clampf(float(data["window_tint"]), 0.08, 0.65)
	if data.has("engine_level"):
		s.engine_level = clampi(int(data["engine_level"]), 0, 3)
	if data.has("turbo_level"):
		s.turbo_level = clampi(int(data["turbo_level"]), 0, 3)
	if data.has("nitrous_level"):
		s.nitrous_level = clampi(int(data["nitrous_level"]), 0, 3)
	if data.has("suspension_level"):
		s.suspension_level = clampi(int(data["suspension_level"]), 0, 3)
	if data.has("brake_level"):
		s.brake_level = clampi(int(data["brake_level"]), 0, 3)
	if data.has("diff_level"):
		s.diff_level = clampi(int(data["diff_level"]), 0, 3)
	return s
