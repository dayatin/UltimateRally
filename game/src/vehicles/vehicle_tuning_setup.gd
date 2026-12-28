class_name VehicleTuningSetup
extends Resource

# Mechanical tuning sliders (bounded to physically valid rally setup ranges)
@export_range(0.75, 1.35, 0.05) var spring_stiffness_scale: float = 1.0
@export_range(0.75, 1.35, 0.05) var damper_stiffness_scale: float = 1.0
@export_range(-0.04, 0.06, 0.01) var ride_height_offset_m: float = 0.0
@export_range(0.82, 1.22, 0.02) var final_drive_scale: float = 1.0
@export_range(0.25, 0.65, 0.05) var awd_front_split: float = 0.42
@export_range(0.48, 0.76, 0.02) var brake_bias_front: float = 0.62
@export_range(0.20, 0.90, 0.05) var lsd_lock_ratio: float = 0.55
@export_range(0.80, 1.25, 0.05) var steer_angle_scale: float = 1.0
@export_range(0.50, 1.50, 0.05) var aero_wing_scale: float = 1.0
@export var tyre_compound: StringName = &"all_terrain"

# Visual livery & parts customization
@export var livery_name: String = "Factory Crimson"
@export var primary_color: Color = Color(0.82, 0.12, 0.10)
@export var secondary_color: Color = Color(0.12, 0.14, 0.18)
@export_range(0.0, 1.0, 0.05) var paint_metallic: float = 0.55
@export_range(0.08, 0.85, 0.05) var paint_roughness: float = 0.22
@export var wheel_rim_color: Color = Color(0.76, 0.78, 0.82)
@export var rear_wing_installed: bool = true
@export var mudflaps_installed: bool = true

# Mechanical upgrade levels (0 = stock, 1..3 = street/sport/works rally spec)
@export_range(0, 3, 1) var engine_upgrade_level: int = 0
@export_range(0, 3, 1) var turbo_upgrade_level: int = 0
@export_range(0, 3, 1) var suspension_upgrade_level: int = 0
@export_range(0, 3, 1) var brake_upgrade_level: int = 0


static func get_livery_presets() -> Array[Dictionary]:
	return [
		{"name": "Factory Crimson", "primary": Color(0.82, 0.12, 0.10), "secondary": Color(0.12, 0.14, 0.18), "metallic": 0.55, "roughness": 0.22, "rim": Color(0.76, 0.78, 0.82)},
		{"name": "Nordic Blue", "primary": Color(0.08, 0.28, 0.72), "secondary": Color(0.95, 0.82, 0.12), "metallic": 0.65, "roughness": 0.20, "rim": Color(0.88, 0.72, 0.18)},
		{"name": "Emerald Gravel", "primary": Color(0.10, 0.42, 0.22), "secondary": Color(0.90, 0.90, 0.88), "metallic": 0.45, "roughness": 0.26, "rim": Color(0.86, 0.86, 0.84)},
		{"name": "Desert Gold", "primary": Color(0.84, 0.62, 0.14), "secondary": Color(0.16, 0.14, 0.12), "metallic": 0.70, "roughness": 0.24, "rim": Color(0.22, 0.22, 0.24)},
	]


func apply_to_config(base_config: VehicleConfig) -> VehicleConfig:
	var tuned: VehicleConfig = base_config.duplicate(true) as VehicleConfig
	tuned.spring_stiffness_front = base_config.spring_stiffness_front * clampf(spring_stiffness_scale, 0.75, 1.35)
	tuned.spring_stiffness_rear = base_config.spring_stiffness_rear * clampf(spring_stiffness_scale, 0.75, 1.35)
	tuned.damper_bump_front = base_config.damper_bump_front * clampf(damper_stiffness_scale, 0.75, 1.35)
	tuned.damper_rebound_front = base_config.damper_rebound_front * clampf(damper_stiffness_scale, 0.75, 1.35)
	tuned.damper_bump_rear = base_config.damper_bump_rear * clampf(damper_stiffness_scale, 0.75, 1.35)
	tuned.damper_rebound_rear = base_config.damper_rebound_rear * clampf(damper_stiffness_scale, 0.75, 1.35)
	tuned.suspension_rest_length_m = clampf(base_config.suspension_rest_length_m + clampf(ride_height_offset_m, -0.04, 0.06), 0.26, 0.50)
	tuned.final_drive_ratio = base_config.final_drive_ratio * clampf(final_drive_scale, 0.82, 1.22)
	tuned.awd_front_torque_split = clampf(awd_front_split, 0.25, 0.65)
	tuned.brake_bias_front = clampf(brake_bias_front, 0.48, 0.76)
	tuned.lsd_lock_ratio = clampf(lsd_lock_ratio, 0.20, 0.90)
	tuned.max_steer_angle_deg = clampf(base_config.max_steer_angle_deg * clampf(steer_angle_scale, 0.80, 1.25), 24.0, 44.0)
	match tyre_compound:
		&"tarmac_soft":
			tuned.drag_coefficient *= 0.98
		&"gravel_chunk":
			tuned.drag_coefficient *= 1.02
		&"snow_stud":
			tuned.drag_coefficient *= 1.04
		_:
			pass
	var wing_factor: float = clampf(aero_wing_scale, 0.5, 1.5) if rear_wing_installed else 0.45
	tuned.downforce_coefficient = base_config.downforce_coefficient * wing_factor
	# Apply bounded Works Rally upgrade bonuses without mutating base blueprint
	var eng_lv: int = clampi(engine_upgrade_level, 0, 3)
	var trb_lv: int = clampi(turbo_upgrade_level, 0, 3)
	var sus_lv: int = clampi(suspension_upgrade_level, 0, 3)
	var brk_lv: int = clampi(brake_upgrade_level, 0, 3)
	tuned.peak_torque_nm = base_config.peak_torque_nm * (1.0 + 0.05 * float(eng_lv))
	tuned.max_boost_bar = base_config.max_boost_bar + 0.08 * float(trb_lv)
	var sus_mult: float = 1.0 + 0.06 * float(sus_lv)
	tuned.damper_bump_front *= sus_mult
	tuned.damper_rebound_front *= sus_mult
	tuned.damper_bump_rear *= sus_mult
	tuned.damper_rebound_rear *= sus_mult
	tuned.max_brake_torque_nm = base_config.max_brake_torque_nm * (1.0 + 0.06 * float(brk_lv))
	return tuned


func apply_to_rig(rig: RallyVehicleRig) -> void:
	if rig == null:
		return
	rig.apply_livery_colors(primary_color, secondary_color, paint_metallic, paint_roughness)
	if rig.rear_wing != null:
		rig.rear_wing.visible = rear_wing_installed
	rig.apply_wheel_rim_color(wheel_rim_color)
	rig.set_mudflaps_visible(mudflaps_installed)


func to_dict() -> Dictionary:
	return {
		"spring_stiffness_scale": spring_stiffness_scale,
		"damper_stiffness_scale": damper_stiffness_scale,
		"ride_height_offset_m": ride_height_offset_m,
		"final_drive_scale": final_drive_scale,
		"awd_front_split": awd_front_split,
		"brake_bias_front": brake_bias_front,
		"lsd_lock_ratio": lsd_lock_ratio,
		"steer_angle_scale": steer_angle_scale,
		"tyre_compound": String(tyre_compound),
		"aero_wing_scale": aero_wing_scale,
		"livery_name": livery_name,
		"primary_color": primary_color.to_html(false),
		"secondary_color": secondary_color.to_html(false),
		"paint_metallic": paint_metallic,
		"paint_roughness": paint_roughness,
		"wheel_rim_color": wheel_rim_color.to_html(false),
		"rear_wing_installed": rear_wing_installed,
		"mudflaps_installed": mudflaps_installed,
		"engine_upgrade_level": clampi(engine_upgrade_level, 0, 3),
		"turbo_upgrade_level": clampi(turbo_upgrade_level, 0, 3),
		"suspension_upgrade_level": clampi(suspension_upgrade_level, 0, 3),
		"brake_upgrade_level": clampi(brake_upgrade_level, 0, 3),
	}


static func from_dict(data: Dictionary) -> VehicleTuningSetup:
	var s: VehicleTuningSetup = VehicleTuningSetup.new()
	if data.has("spring_stiffness_scale"):
		s.spring_stiffness_scale = clampf(float(data["spring_stiffness_scale"]), 0.75, 1.35)
	if data.has("damper_stiffness_scale"):
		s.damper_stiffness_scale = clampf(float(data["damper_stiffness_scale"]), 0.75, 1.35)
	if data.has("ride_height_offset_m"):
		s.ride_height_offset_m = clampf(float(data["ride_height_offset_m"]), -0.04, 0.06)
	if data.has("final_drive_scale"):
		s.final_drive_scale = clampf(float(data["final_drive_scale"]), 0.82, 1.22)
	if data.has("awd_front_split"):
		s.awd_front_split = clampf(float(data["awd_front_split"]), 0.25, 0.65)
	if data.has("brake_bias_front"):
		s.brake_bias_front = clampf(float(data["brake_bias_front"]), 0.48, 0.76)
	if data.has("lsd_lock_ratio"):
		s.lsd_lock_ratio = clampf(float(data["lsd_lock_ratio"]), 0.20, 0.90)
	if data.has("steer_angle_scale"):
		s.steer_angle_scale = clampf(float(data["steer_angle_scale"]), 0.80, 1.25)
	if data.has("tyre_compound"):
		s.tyre_compound = StringName(str(data["tyre_compound"]))
	if data.has("aero_wing_scale"):
		s.aero_wing_scale = clampf(float(data["aero_wing_scale"]), 0.50, 1.50)
	if data.has("livery_name"):
		s.livery_name = str(data["livery_name"])
	if data.has("primary_color"):
		var pc: String = str(data["primary_color"])
		if Color.html_is_valid(pc):
			s.primary_color = Color.html(pc)
	if data.has("secondary_color"):
		var sc: String = str(data["secondary_color"])
		if Color.html_is_valid(sc):
			s.secondary_color = Color.html(sc)
	if data.has("wheel_rim_color"):
		var rc: String = str(data["wheel_rim_color"])
		if Color.html_is_valid(rc):
			s.wheel_rim_color = Color.html(rc)
	if data.has("paint_metallic"):
		s.paint_metallic = clampf(float(data["paint_metallic"]), 0.0, 1.0)
	if data.has("paint_roughness"):
		s.paint_roughness = clampf(float(data["paint_roughness"]), 0.08, 0.85)
	if data.has("rear_wing_installed"):
		s.rear_wing_installed = bool(data["rear_wing_installed"])
	if data.has("mudflaps_installed"):
		s.mudflaps_installed = bool(data["mudflaps_installed"])
	if data.has("engine_upgrade_level"):
		s.engine_upgrade_level = clampi(int(data["engine_upgrade_level"]), 0, 3)
	if data.has("turbo_upgrade_level"):
		s.turbo_upgrade_level = clampi(int(data["turbo_upgrade_level"]), 0, 3)
	if data.has("suspension_upgrade_level"):
		s.suspension_upgrade_level = clampi(int(data["suspension_upgrade_level"]), 0, 3)
	if data.has("brake_upgrade_level"):
		s.brake_upgrade_level = clampi(int(data["brake_upgrade_level"]), 0, 3)
	return s
