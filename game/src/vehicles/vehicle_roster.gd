class_name VehicleRoster
extends Object

const LIVERY_PRESETS: Array[Dictionary] = [
	{"name": "Factory Crimson", "primary": Color(0.76, 0.09, 0.08), "secondary": Color(0.11, 0.13, 0.16), "metallic": 0.62, "roughness": 0.20},
	{"name": "Nordic Blue", "primary": Color(0.08, 0.24, 0.68), "secondary": Color(0.90, 0.72, 0.12), "metallic": 0.72, "roughness": 0.18},
	{"name": "Alpine White", "primary": Color(0.86, 0.87, 0.86), "secondary": Color(0.10, 0.44, 0.22), "metallic": 0.28, "roughness": 0.22},
	{"name": "Desert Ochre", "primary": Color(0.74, 0.38, 0.10), "secondary": Color(0.12, 0.13, 0.15), "metallic": 0.48, "roughness": 0.24},
	{"name": "Stealth Carbon", "primary": Color(0.10, 0.11, 0.13), "secondary": Color(0.88, 0.26, 0.08), "metallic": 0.38, "roughness": 0.36},
	{"name": "British Racing", "primary": Color(0.06, 0.26, 0.16), "secondary": Color(0.86, 0.74, 0.24), "metallic": 0.68, "roughness": 0.19},
	{"name": "Riviera Cyan", "primary": Color(0.07, 0.46, 0.66), "secondary": Color(0.92, 0.94, 0.96), "metallic": 0.64, "roughness": 0.18},
	{"name": "Solar Gold", "primary": Color(0.84, 0.58, 0.08), "secondary": Color(0.10, 0.11, 0.14), "metallic": 0.70, "roughness": 0.20},
]


static func get_all_vehicles() -> Array[Dictionary]:
	return [
		# --- Original 4 (indices 0..3 preserved for test/save compatibility) ---
		_make_entry(&"rally_fwd_junior", "Horizon R2 Junior", "R2 Junior", 0, &"wrc_hatch", VehicleConfig.DrivetrainType.FWD, 1080.0, 580.0, 1.85, 4.15, 0, Color(0.86, 0.87, 0.86), Color(0.10, 0.44, 0.22), "Agile FWD rally hatch tuned for high-speed launches."),
		_make_entry(&"rally_rwd_classic", "Stratos 78 Classic", "Classic RWD", 18000, &"wedge_coupe", VehicleConfig.DrivetrainType.RWD, 1020.0, 620.0, 1.90, 4.05, 1, Color(0.76, 0.09, 0.08), Color(0.12, 0.13, 0.16), "Mid-engine 70s wedge icon with lively tail rotation."),
		_make_entry(&"rally_awd_group_a", "Integrale Evo A", "Group A AWD", 35000, &"sedan_evo", VehicleConfig.DrivetrainType.AWD, 1220.0, 660.0, 1.95, 4.08, 2, Color(0.86, 0.87, 0.88), Color(0.76, 0.10, 0.12), "Box-flared homologation legend dominating mixed stages."),
		_make_entry(&"rally_awd_wrc", "Apex RS-4 Rally1", "Rally1 Pro", 65000, &"wrc_hatch", VehicleConfig.DrivetrainType.AWD, 1280.0, 700.0, 2.05, 4.10, 3, Color(0.08, 0.24, 0.68), Color(0.78, 0.92, 0.14), "Modern hybrid-inspired widebody WRC stage weapon."),
		# --- 10 New Distinct Rally Designs ---
		_make_entry(&"rally_corsa_037", "Corsa 037 Stradale", "Group B RWD", 42000, &"wedge_coupe", VehicleConfig.DrivetrainType.RWD, 980.0, 725.0, 2.00, 4.02, 4, Color(0.78, 0.10, 0.08), Color(0.88, 0.72, 0.18), "Featherweight supercharged RWD wedge racer."),
		_make_entry(&"rally_alpine_rgt", "A110 Alpine R-GT", "R-GT Coupe", 48000, &"fastback_coupe", VehicleConfig.DrivetrainType.RWD, 1120.0, 750.0, 2.05, 3.98, 5, Color(0.07, 0.46, 0.66), Color(0.92, 0.94, 0.96), "Low-slung French tarmac coupe with razor balance."),
		_make_entry(&"rally_bavaria_m3", "Bavaria E30 M-Rally", "Tarmac Classic", 52000, &"sedan_evo", VehicleConfig.DrivetrainType.RWD, 1140.0, 775.0, 1.95, 4.05, 6, Color(0.88, 0.89, 0.90), Color(0.08, 0.22, 0.56), "Crisp motorsport coupe built for high-speed asphalt."),
		_make_entry(&"rally_nordic_gr4", "Nordic GR-4 Turbo", "Rally2 AWD", 58000, &"wrc_hatch", VehicleConfig.DrivetrainType.AWD, 1240.0, 800.0, 2.15, 4.12, 7, Color(0.76, 0.79, 0.82), Color(0.82, 0.14, 0.10), "Short-wheelbase snow & gravel pocket rocket."),
		_make_entry(&"rally_fuji_sti", "Fuji 22B Spec-C", "Boxer AWD", 68000, &"sedan_evo", VehicleConfig.DrivetrainType.AWD, 1265.0, 825.0, 2.20, 4.10, 8, Color(0.08, 0.24, 0.68), Color(0.90, 0.72, 0.12), "Widebody boxer sedan icon with relentless traction."),
		_make_entry(&"rally_kansai_evo9", "Kansai Evo IX MR", "Super AWD", 76000, &"sedan_evo", VehicleConfig.DrivetrainType.AWD, 1290.0, 850.0, 2.25, 4.10, 9, Color(0.24, 0.26, 0.30), Color(0.82, 0.12, 0.10), "Active-diff tarmac/gravel predator with crisp yaw."),
		_make_entry(&"rally_stuttgart_dakar", "Stuttgart 911 Dakar", "Safari GT", 88000, &"fastback_coupe", VehicleConfig.DrivetrainType.AWD, 1320.0, 880.0, 2.15, 3.92, 10, Color(0.86, 0.84, 0.76), Color(0.09, 0.28, 0.66), "Lifted rear-engine GT built to conquer desert dunes."),
		_make_entry(&"rally_valhalla_s1", "Valhalla S1 Quattro", "Group B AWD", 98000, &"group_b_box", VehicleConfig.DrivetrainType.AWD, 1150.0, 910.0, 2.40, 4.15, 11, Color(0.86, 0.84, 0.80), Color(0.76, 0.38, 0.10), "Brutalist widebody Group B turbo monster."),
		_make_entry(&"rally_outback_v8", "Outback V8 Raid", "Baja Trophy", 110000, &"raid_pickup", VehicleConfig.DrivetrainType.AWD, 1680.0, 945.0, 1.95, 3.85, 12, Color(0.74, 0.38, 0.10), Color(0.12, 0.13, 0.15), "Long-travel V8 trophy truck for brutal off-road."),
		_make_entry(&"rally_dune_raider", "Dune Raider T1+", "Dakar Hyper", 125000, &"hyper_rally", VehicleConfig.DrivetrainType.AWD, 1450.0, 980.0, 2.50, 3.98, 13, Color(0.10, 0.11, 0.13), Color(0.92, 0.34, 0.06), "Experimental hyper-rally prototype with extreme aero."),
		# --- 9 Verified CC0 External GLB Rally Vehicles (Kenney Car Kit 3.1 + Quaternius Cars Pack) ---
		_make_glb_entry(&"car_ext_kenney_hatchback_sports", "K-Hatch Sport (CC0)", "CC0 Hatch", 0, &"wrc_hatch", VehicleConfig.DrivetrainType.AWD, 1180.0, 660.0, 1.95, 4.10, Color(0.84, 0.22, 0.16), Color(0.12, 0.14, 0.16), "Kenney Car Kit 3.1 CC0 rally sport hatchback.", "res://assets/models/vehicles/car_ext_kenney_hatchback_sports/car_ext_kenney_hatchback_sports.glb", 1.38, 180.0),
		_make_glb_entry(&"car_ext_kenney_sedan_sports", "K-Sedan GT (CC0)", "CC0 Sedan", 0, &"sedan_evo", VehicleConfig.DrivetrainType.AWD, 1240.0, 690.0, 2.00, 4.08, Color(0.14, 0.38, 0.78), Color(0.90, 0.92, 0.94), "Kenney Car Kit 3.1 CC0 sport rally sedan.", "res://assets/models/vehicles/car_ext_kenney_sedan_sports/car_ext_kenney_sedan_sports.glb", 1.38, 180.0),
		_make_glb_entry(&"car_ext_kenney_race", "K-Apex Cup (CC0)", "CC0 Cup", 0, &"fastback_coupe", VehicleConfig.DrivetrainType.RWD, 1090.0, 720.0, 2.05, 4.05, Color(0.90, 0.72, 0.12), Color(0.12, 0.13, 0.15), "Kenney Car Kit 3.1 CC0 lightweight cup racer.", "res://assets/models/vehicles/car_ext_kenney_race/car_ext_kenney_race.glb", 1.38, 180.0),
		_make_glb_entry(&"car_ext_kenney_race_future", "K-Proto EV (CC0)", "CC0 Proto", 0, &"hyper_rally", VehicleConfig.DrivetrainType.AWD, 1340.0, 820.0, 2.35, 4.02, Color(0.08, 0.62, 0.78), Color(0.10, 0.12, 0.15), "Kenney Car Kit 3.1 CC0 futuristic rally prototype.", "res://assets/models/vehicles/car_ext_kenney_race_future/car_ext_kenney_race_future.glb", 1.38, 180.0),
		_make_glb_entry(&"car_ext_kenney_suv", "K-Raid SUV (CC0)", "CC0 Raid", 0, &"raid_pickup", VehicleConfig.DrivetrainType.AWD, 1580.0, 780.0, 1.95, 3.92, Color(0.20, 0.48, 0.28), Color(0.14, 0.15, 0.16), "Kenney Car Kit 3.1 CC0 cross-country rally SUV.", "res://assets/models/vehicles/car_ext_kenney_suv/car_ext_kenney_suv.glb", 1.36, 180.0),
		_make_glb_entry(&"car_ext_kenney_truck", "K-Baja Truck (CC0)", "CC0 Truck", 0, &"raid_pickup", VehicleConfig.DrivetrainType.AWD, 1650.0, 820.0, 2.00, 3.88, Color(0.76, 0.40, 0.12), Color(0.12, 0.13, 0.15), "Kenney Car Kit 3.1 CC0 Baja raid truck.", "res://assets/models/vehicles/car_ext_kenney_truck/car_ext_kenney_truck.glb", 1.36, 180.0),
		_make_glb_entry(&"car_ext_quaternius_sportscar", "Q-Rally GT (CC0)", "CC0 GT", 0, &"fastback_coupe", VehicleConfig.DrivetrainType.AWD, 1210.0, 750.0, 2.10, 4.05, Color(0.78, 0.14, 0.12), Color(0.12, 0.13, 0.15), "Quaternius CC0 sports coupe adapted for rally stages.", "res://assets/models/vehicles/car_ext_quaternius_sportscar/car_ext_quaternius_sportscar.glb", 1.04, 180.0),
		_make_glb_entry(&"car_ext_quaternius_sportscar2", "Q-Strada V6 (CC0)", "CC0 Strada", 0, &"wedge_coupe", VehicleConfig.DrivetrainType.RWD, 1140.0, 770.0, 2.05, 4.02, Color(0.12, 0.28, 0.72), Color(0.90, 0.92, 0.94), "Quaternius CC0 wide-stance V6 rally coupe.", "res://assets/models/vehicles/car_ext_quaternius_sportscar2/car_ext_quaternius_sportscar2.glb", 1.04, 180.0),
		_make_glb_entry(&"car_ext_quaternius_suv", "Q-Dakar 4x4 (CC0)", "CC0 4x4", 0, &"raid_pickup", VehicleConfig.DrivetrainType.AWD, 1620.0, 800.0, 2.00, 3.90, Color(0.72, 0.64, 0.44), Color(0.14, 0.15, 0.16), "Quaternius CC0 Dakar-spec 4x4 raid SUV.", "res://assets/models/vehicles/car_ext_quaternius_suv/car_ext_quaternius_suv.glb", 1.02, 180.0),
	]


static func get_vehicle_by_id(vehicle_id: StringName) -> Dictionary:
	for entry: Dictionary in get_all_vehicles():
		if entry["id"] == vehicle_id:
			return entry
	return get_all_vehicles()[0]


const WIDEBODY_GLB_IDS: Array[StringName] = [
	&"rally_fwd_junior",
	&"rally_rwd_classic",
	&"rally_awd_group_a",
	&"rally_awd_wrc",
	&"rally_corsa_037",
	&"rally_alpine_rgt",
	&"rally_bavaria_m3",
	&"rally_nordic_gr4",
	&"rally_fuji_sti",
	&"rally_kansai_evo9",
	&"rally_stuttgart_dakar",
	&"rally_valhalla_s1",
	&"rally_outback_v8",
	&"rally_dune_raider",
]


## Returns the first-party sculpted Blender widebody GLB path for upgraded procedural rigs (S2.1.1 / S2.1.2).
static func get_widebody_glb_path(vehicle_id: StringName) -> String:
	if vehicle_id in WIDEBODY_GLB_IDS:
		return "res://assets/models/vehicles_widebody/wb_%s/wb_%s.glb" % [String(vehicle_id), String(vehicle_id)]
	return ""


static func format_vehicle_title(entry: Dictionary) -> String:
	var cfg: VehicleConfig = entry.get("config", null) as VehicleConfig
	var raw_name: String = cfg.display_name if cfg != null else str(entry.get("id", "Rally Car"))
	var cls_name: String = str(entry.get("class_name", "")).strip_edges()
	var clean_name: String = raw_name.replace(" (CC0)", "").strip_edges() if cls_name.contains("CC0") else raw_name.strip_edges()
	if cls_name.is_empty():
		return clean_name
	return "%s  •  %s" % [clean_name, cls_name]


static func _make_entry(
	id: StringName,
	display: String,
	cls_name: String,
	cost: int,
	body_style: StringName,
	drivetrain: VehicleConfig.DrivetrainType,
	mass_kg: float,
	torque_nm: float,
	boost_bar: float,
	final_drive: float,
	_variant_idx: int,
	primary: Color,
	secondary: Color,
	desc: String
) -> Dictionary:
	var cfg: VehicleConfig = _make_config(id, display, body_style, drivetrain, mass_kg, torque_nm, boost_bar, final_drive)
	return {
		"id": id,
		"class_name": cls_name,
		"cost": cost,
		"body_style": body_style,
		"primary_color": primary,
		"secondary_color": secondary,
		"description": desc,
		"config": cfg,
	}


static func _make_glb_entry(
	id: StringName,
	display: String,
	cls_name: String,
	cost: int,
	body_style: StringName,
	drivetrain: VehicleConfig.DrivetrainType,
	mass_kg: float,
	torque_nm: float,
	boost_bar: float,
	final_drive: float,
	primary: Color,
	secondary: Color,
	desc: String,
	glb_path: String,
	glb_scale: float = 1.0,
	glb_yaw_offset_deg: float = 180.0
) -> Dictionary:
	var entry: Dictionary = _make_entry(id, display, cls_name, cost, body_style, drivetrain, mass_kg, torque_nm, boost_bar, final_drive, 0, primary, secondary, desc)
	entry["external_glb_path"] = glb_path
	entry["glb_scale"] = glb_scale
	entry["glb_yaw_offset_deg"] = glb_yaw_offset_deg
	return entry


static func _make_config(
	id: StringName,
	display: String,
	body_style: StringName,
	drivetrain: VehicleConfig.DrivetrainType,
	mass_kg: float,
	torque_nm: float,
	boost_bar: float,
	final_drive: float
) -> VehicleConfig:
	var c: VehicleConfig = VehicleConfig.new()
	c.vehicle_id = id
	c.display_name = display
	c.body_style = body_style
	c.drivetrain = drivetrain
	c.mass_kg = mass_kg
	c.peak_torque_nm = torque_nm
	c.max_boost_bar = boost_bar
	c.final_drive_ratio = final_drive
	match body_style:
		&"wedge_coupe":
			c.wheelbase_m = 2.42
			c.track_width_m = 1.72
			c.wheel_radius_m = 0.325
			c.drag_coefficient = 0.33
			c.downforce_coefficient = 0.50
		&"fastback_coupe":
			c.wheelbase_m = 2.48
			c.track_width_m = 1.70
			c.wheel_radius_m = 0.335
			c.drag_coefficient = 0.31
			c.downforce_coefficient = 0.48
		&"sedan_evo":
			c.wheelbase_m = 2.62
			c.track_width_m = 1.68
			c.wheel_radius_m = 0.33
			c.drag_coefficient = 0.37
			c.downforce_coefficient = 0.52
		&"group_b_box":
			c.wheelbase_m = 2.38
			c.track_width_m = 1.78
			c.wheel_radius_m = 0.34
			c.drag_coefficient = 0.42
			c.downforce_coefficient = 0.68
		&"raid_pickup":
			c.wheelbase_m = 2.84
			c.track_width_m = 1.88
			c.wheel_radius_m = 0.40
			c.suspension_rest_length_m = 0.48
			c.suspension_travel_m = 0.32
			c.drag_coefficient = 0.48
			c.downforce_coefficient = 0.36
		&"hyper_rally":
			c.wheelbase_m = 2.66
			c.track_width_m = 1.84
			c.wheel_radius_m = 0.355
			c.drag_coefficient = 0.29
			c.downforce_coefficient = 0.78
		_:
			c.wheelbase_m = 2.56
			c.track_width_m = 1.68
			c.wheel_radius_m = 0.33
	return c
