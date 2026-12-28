class_name VehicleRoster
extends Object

const LIVERY_PRESETS: Array[Dictionary] = [
	{"name": "Factory Crimson", "primary": Color(0.82, 0.12, 0.10), "secondary": Color(0.12, 0.14, 0.18), "metallic": 0.55, "roughness": 0.22},
	{"name": "Nordic Blue", "primary": Color(0.10, 0.28, 0.74), "secondary": Color(0.85, 0.72, 0.12), "metallic": 0.65, "roughness": 0.20},
	{"name": "Alpine White", "primary": Color(0.84, 0.85, 0.85), "secondary": Color(0.12, 0.48, 0.24), "metallic": 0.25, "roughness": 0.26},
	{"name": "Desert Ochre", "primary": Color(0.76, 0.44, 0.14), "secondary": Color(0.15, 0.15, 0.15), "metallic": 0.40, "roughness": 0.30},
	{"name": "Stealth Carbon", "primary": Color(0.10, 0.11, 0.12), "secondary": Color(0.78, 0.18, 0.12), "metallic": 0.30, "roughness": 0.42},
]


static func get_all_vehicles() -> Array[Dictionary]:
	return [
		{
			"id": &"rally_fwd_junior",
			"class_name": "R2 Junior",
			"cost": 0,
			"config": _make_config(&"rally_fwd_junior", "Horizon R2 Junior", VehicleConfig.DrivetrainType.FWD, 1080.0, 285.0, 1.05, 4.30),
		},
		{
			"id": &"rally_rwd_classic",
			"class_name": "Classic RWD",
			"cost": 18000,
			"config": _make_config(&"rally_rwd_classic", "Stratos 78 Classic", VehicleConfig.DrivetrainType.RWD, 1020.0, 340.0, 1.15, 3.95),
		},
		{
			"id": &"rally_awd_group_a",
			"class_name": "Group A AWD",
			"cost": 35000,
			"config": _make_config(&"rally_awd_group_a", "Integrale Evo A", VehicleConfig.DrivetrainType.AWD, 1220.0, 415.0, 1.45, 4.10),
		},
		{
			"id": &"rally_awd_wrc",
			"class_name": "Rally1 Pro",
			"cost": 65000,
			"config": _make_config(&"rally_awd_wrc", "Apex RS-4 Rally1", VehicleConfig.DrivetrainType.AWD, 1280.0, 490.0, 1.75, 4.20),
		},
	]


static func get_vehicle_by_id(vehicle_id: StringName) -> Dictionary:
	for entry: Dictionary in get_all_vehicles():
		if entry["id"] == vehicle_id:
			return entry
	return get_all_vehicles()[0]


static func _make_config(
	id: StringName,
	display: String,
	drivetrain: VehicleConfig.DrivetrainType,
	mass_kg: float,
	torque_nm: float,
	boost_bar: float,
	final_drive: float
) -> VehicleConfig:
	var c: VehicleConfig = VehicleConfig.new()
	c.vehicle_id = id
	c.display_name = display
	c.drivetrain = drivetrain
	c.mass_kg = mass_kg
	c.peak_torque_nm = torque_nm
	c.max_boost_bar = boost_bar
	c.final_drive_ratio = final_drive
	return c
