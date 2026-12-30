class_name CockpitInteriorBuilder
extends RefCounted

## S5.2.1: Shared class-matched cockpit interior builder for all 14 procedural
## + 9 CC0 GLB rally vehicles (dashboard, A-pillars, FIA roll-cage, bucket seats,
## animated steering wheel, live digital speed/gear/RPM display + 5 shift LEDs,
## animated sequential shifter & handbrake, and rearview mirror).


static func build_cockpit_extras(
	parent: Node3D,
	cage_drop: float = 0.0,
	include_full_shell: bool = false,
	cabin_scale: float = 1.0,
	z_offset: float = 0.0,
	y_offset: float = 0.0
) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "CockpitExtras"
	root.position = Vector3(0.0, y_offset, z_offset)
	root.scale = Vector3.ONE * clampf(cabin_scale, 0.72, 1.35)
	parent.add_child(root)

	var dash_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.08, 0.09, 0.11))
	var cage_mat: StandardMaterial3D = PbrMaterialFactory.create_brushed_metal_material(Color(0.76, 0.78, 0.82), 0.24)
	var mirror_mat: StandardMaterial3D = StandardMaterial3D.new()
	mirror_mat.albedo_color = Color(0.58, 0.68, 0.78)
	mirror_mat.metallic = 0.92
	mirror_mat.roughness = 0.06
	mirror_mat.clearcoat_enabled = true
	mirror_mat.clearcoat = 1.0

	var steering_wheel: Node3D = null
	var handbrake_lever: Node3D = null
	if include_full_shell:
		_add_box(root, "GlbDashboard", Vector3(1.38, 0.24, 0.36), Vector3(0.0, 0.56 - cage_drop, -0.52), dash_mat)
		_add_box(root, "GlbRollCageL", Vector3(0.048, 0.68 - cage_drop, 0.048), Vector3(-0.56, 0.60 - cage_drop * 0.5, 0.38), cage_mat)
		_add_box(root, "GlbRollCageR", Vector3(0.048, 0.68 - cage_drop, 0.048), Vector3( 0.56, 0.60 - cage_drop * 0.5, 0.38), cage_mat)
		_add_box(root, "GlbRollCageTop", Vector3(1.16, 0.048, 0.048), Vector3(0.0, 0.94 - cage_drop, 0.38), cage_mat)
		for side_x: float in [-0.34, 0.34]:
			var tag: String = "Driver" if side_x < 0.0 else "CoDriver"
			_add_box(root, "Glb%sSeatBase" % tag, Vector3(0.40, 0.12, 0.44), Vector3(side_x, 0.24, 0.08), dash_mat)
			_add_box(root, "Glb%sSeatBack" % tag, Vector3(0.40, 0.60, 0.10), Vector3(side_x, 0.54, 0.26), dash_mat)
		steering_wheel = Node3D.new()
		steering_wheel.name = "GlbSteeringWheel"
		steering_wheel.position = Vector3(-0.34, 0.66 - cage_drop, -0.28)
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.125
		torus.outer_radius = 0.158
		var sw_mi: MeshInstance3D = MeshInstance3D.new()
		sw_mi.mesh = torus
		sw_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		sw_mi.material_override = dash_mat
		sw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steering_wheel.add_child(sw_mi)
		root.add_child(steering_wheel)
		handbrake_lever = Node3D.new()
		handbrake_lever.name = "GlbHandbrakeLever"
		handbrake_lever.position = Vector3(0.06, 0.34 - cage_drop, -0.14)
		_add_box(handbrake_lever, "GlbHandbrakeShaft", Vector3(0.026, 0.30, 0.026), Vector3(0.0, 0.15, 0.0), cage_mat)
		root.add_child(handbrake_lever)

	# Structural A-pillars framing the transparent windshield (both procedural & GLB cockpits)
	var ap_l: MeshInstance3D = _add_box(root, "APillar_L", Vector3(0.052, 0.52 - cage_drop * 0.4, 0.052), Vector3(-0.62, 0.78 - cage_drop * 0.6, -0.44), dash_mat)
	ap_l.rotation_degrees = Vector3(38.0, 0.0, -14.0)
	var ap_r: MeshInstance3D = _add_box(root, "APillar_R", Vector3(0.052, 0.52 - cage_drop * 0.4, 0.052), Vector3( 0.62, 0.78 - cage_drop * 0.6, -0.44), dash_mat)
	ap_r.rotation_degrees = Vector3(38.0, 0.0, 14.0)

	# Center interior rearview mirror mounted below windshield header
	var rvm: Node3D = Node3D.new()
	rvm.name = "RearviewMirror"
	rvm.position = Vector3(0.0, 0.92 - cage_drop, -0.34)
	_add_box(rvm, "MirrorStem", Vector3(0.024, 0.08, 0.024), Vector3(0.0, 0.04, 0.0), dash_mat)
	_add_box(rvm, "MirrorHousing", Vector3(0.24, 0.072, 0.028), Vector3(0.0, 0.0, 0.01), dash_mat)
	_add_box(rvm, "MirrorGlass", Vector3(0.215, 0.052, 0.008), Vector3(0.0, 0.0, 0.026), mirror_mat)
	root.add_child(rvm)

	# Animated sequential shifter pivot (kicks on gear change)
	var shifter: Node3D = Node3D.new()
	shifter.name = "AnimatedShifter"
	shifter.position = Vector3(-0.06, 0.34 - cage_drop, -0.18)
	_add_box(shifter, "ShifterKnob", Vector3(0.048, 0.065, 0.048), Vector3(0.0, 0.28, 0.0), cage_mat)
	root.add_child(shifter)

	# Live digital cockpit dash readout (speed KM/H, gear & RPM)
	var disp_bg: MeshInstance3D = _add_box(root, "DigitalDashBezel", Vector3(0.26, 0.105, 0.026), Vector3(-0.34, 0.64 - cage_drop, -0.455), dash_mat)
	disp_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disp_lbl: Label3D = Label3D.new()
	disp_lbl.name = "CockpitDigitalDisplay"
	disp_lbl.position = Vector3(-0.34, 0.64 - cage_drop, -0.438)
	disp_lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0) # faces rear toward driver camera
	disp_lbl.text = "000  G1\n0900 RPM"
	disp_lbl.font_size = 24
	disp_lbl.pixel_size = 0.0014
	disp_lbl.modulate = Color(0.24, 0.94, 0.86)
	disp_lbl.outline_size = 2
	root.add_child(disp_lbl)

	# 5-LED progressive tachometer shift light strip above digital cluster
	var led_mats: Array[StandardMaterial3D] = []
	var led_cols: Array[Color] = [
		Color(0.14, 0.92, 0.28),
		Color(0.14, 0.92, 0.28),
		Color(0.98, 0.72, 0.10),
		Color(0.98, 0.42, 0.08),
		Color(0.98, 0.12, 0.08),
	]
	for li: int in range(5):
		var lmat: StandardMaterial3D = StandardMaterial3D.new()
		lmat.albedo_color = led_cols[li] * 0.25
		lmat.emission_enabled = true
		lmat.emission = led_cols[li]
		lmat.emission_energy_multiplier = 0.1
		led_mats.append(lmat)
		_add_box(root, "ShiftLED_%d" % li, Vector3(0.032, 0.018, 0.020), Vector3(-0.42 + float(li) * 0.040, 0.71 - cage_drop, -0.445), lmat)

	return {
		"root": root,
		"display_label": disp_lbl,
		"shift_leds": led_mats,
		"shifter_lever": shifter,
		"rearview_mirror": rvm,
		"steering_wheel": steering_wheel,
		"handbrake_lever": handbrake_lever,
	}


static func update_cockpit_telemetry(
	handles: Dictionary,
	telemetry: VehicleTelemetry,
	config: VehicleConfig,
	prev_gear: int,
	shifter_kick_s: float,
	delta: float
) -> Dictionary:
	var out_gear: int = telemetry.gear if telemetry != null else prev_gear
	var out_kick: float = maxf(shifter_kick_s - delta, 0.0)
	if handles.is_empty() or telemetry == null:
		return {"gear": out_gear, "kick_s": out_kick}

	if telemetry.gear != prev_gear:
		out_kick = 0.18

	var disp: Label3D = handles.get("display_label") as Label3D
	if disp != null:
		var kmh: int = int(round(absf(telemetry.speed_mps) * 3.6))
		var g_str: String = "R" if telemetry.gear < 0 else ("N" if telemetry.gear == 0 else ("G%d" % telemetry.gear))
		disp.text = "%03d  %s\n%04d RPM" % [kmh, g_str, int(round(telemetry.rpm))]

	var redline: float = config.redline_rpm if config != null else 7500.0
	var idle: float = config.idle_rpm if config != null else 900.0
	var rpm_n: float = clampf((telemetry.rpm - idle) / maxf(redline - idle, 1.0), 0.0, 1.0)
	var leds: Array = handles.get("shift_leds", []) as Array
	for i: int in range(leds.size()):
		var lm: StandardMaterial3D = leds[i] as StandardMaterial3D
		if lm == null:
			continue
		var thresh: float = 0.45 + float(i) * 0.11
		var lit: bool = rpm_n >= thresh
		lm.emission_energy_multiplier = 3.2 if lit else 0.08

	var shifter: Node3D = handles.get("shifter_lever") as Node3D
	if shifter != null:
		var kick_ang: float = (out_kick / 0.18) * 0.28 * (1.0 if out_gear >= prev_gear else -1.0)
		shifter.rotation.x = lerpf(shifter.rotation.x, kick_ang, clampf(delta * 24.0, 0.0, 1.0))

	return {"gear": out_gear, "kick_s": out_kick}


static func _add_box(parent: Node3D, node_name: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
