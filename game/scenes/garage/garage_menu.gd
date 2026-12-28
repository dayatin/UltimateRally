extends Node3D

var profile: SaveProfileData
var save_path: String = SaveManager.DEFAULT_SAVE_PATH
var selected_vehicle_id: StringName = &"rally_fwd_junior"
var current_tuning: VehicleTuningSetup = VehicleTuningSetup.new()

var turntable: Node3D
var preview_rig: RallyVehicleRig
var camera: Camera3D

var credits_label: Label
var car_specs_label: Label
var action_button: Button
var status_label: Label
var wing_toggle: CheckButton
var _sliders: Dictionary = {}
var _slider_values: Dictionary = {}
var _upgrade_buttons: Dictionary = {}


func _ready() -> void:
	var loaded: Dictionary = SaveManager.load_profile(save_path)
	profile = loaded["profile"] as SaveProfileData
	selected_vehicle_id = profile.active_vehicle_id

	_build_studio_3d()
	_build_garage_ui()
	select_vehicle_preview(selected_vehicle_id)


func _process(delta: float) -> void:
	if turntable != null:
		turntable.rotate_y(delta * 0.35)


func _build_studio_3d() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 35.0, 0.0)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)

	var env: Environment = Environment.new()
	LightingAndQualityManager.configure_environment(env, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = env
	add_child(w_env)

	turntable = Node3D.new()
	turntable.name = "Turntable"
	add_child(turntable)

	var pad_mi: MeshInstance3D = MeshInstance3D.new()
	var pad_mesh: CylinderMesh = CylinderMesh.new()
	pad_mesh.top_radius = 3.2
	pad_mesh.bottom_radius = 3.4
	pad_mesh.height = 0.16
	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.14, 0.15, 0.17)
	pad_mat.metallic = 0.35
	pad_mat.roughness = 0.35
	pad_mesh.material = pad_mat
	pad_mi.mesh = pad_mesh
	pad_mi.position = Vector3(0.0, -0.08, 0.0)
	turntable.add_child(pad_mi)

	var probe: ReflectionProbe = LightingAndQualityManager.create_vehicle_reflection_probe(Vector3(12.0, 6.0, 12.0), ReflectionProbe.UPDATE_ONCE)
	probe.name = "GarageReflectionProbe"
	probe.position = Vector3(0.0, 2.2, 0.0)
	add_child(probe)

	camera = Camera3D.new()
	camera.fov = 52.0
	camera.position = Vector3(4.2, 2.0, 4.8)
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.55, 0.0), Vector3.UP)


func _build_garage_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "GarageUI"
	add_child(layer)

	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	# Top bar
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.position = Vector2(28.0, 18.0)
	top_bar.add_theme_constant_override("separation", 24)
	var title: Label = Label.new()
	title.text = "GARAGE & TUNING"
	title.add_theme_font_size_override("font_size", 32)
	credits_label = Label.new()
	credits_label.add_theme_font_size_override("font_size", 22)
	top_bar.add_child(title)
	top_bar.add_child(credits_label)
	root.add_child(top_bar)

	# Left Panel: Vehicle Roster
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.position = Vector2(28.0, 74.0)
	left_panel.custom_minimum_size = Vector2(320.0, 460.0)
	var left_box: VBoxContainer = VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 10)
	left_panel.add_child(left_box)

	var roster_hdr: Label = Label.new()
	roster_hdr.text = "RALLY ROSTER"
	roster_hdr.add_theme_font_size_override("font_size", 20)
	left_box.add_child(roster_hdr)

	for entry: Dictionary in VehicleRoster.get_all_vehicles():
		var vid: StringName = entry["id"] as StringName
		var cfg: VehicleConfig = entry["config"] as VehicleConfig
		var b: Button = Button.new()
		b.text = "%s (%s)" % [cfg.display_name, str(entry["class_name"])]
		b.custom_minimum_size = Vector2(290.0, 42.0)
		b.pressed.connect(func() -> void: select_vehicle_preview(vid))
		left_box.add_child(b)

	car_specs_label = Label.new()
	car_specs_label.add_theme_font_size_override("font_size", 15)
	left_box.add_child(car_specs_label)

	var upg_grid: GridContainer = GridContainer.new()
	upg_grid.columns = 2
	upg_grid.add_theme_constant_override("h_separation", 6)
	upg_grid.add_theme_constant_override("v_separation", 6)
	for pair: Array in [
		["engine_upgrade_level", "ENG"],
		["turbo_upgrade_level", "TURBO"],
		["suspension_upgrade_level", "SUSP"],
		["brake_upgrade_level", "BRAKE"],
	]:
		var u_key: String = str(pair[0])
		var u_lbl: String = str(pair[1])
		var ub: Button = Button.new()
		ub.name = "Upgrade_" + u_lbl
		ub.custom_minimum_size = Vector2(142.0, 34.0)
		ub.pressed.connect(func() -> void: buy_upgrade_for_selected(u_key))
		upg_grid.add_child(ub)
		_upgrade_buttons[u_key] = {"btn": ub, "label": u_lbl}
	left_box.add_child(upg_grid)

	action_button = Button.new()
	action_button.custom_minimum_size = Vector2(290.0, 46.0)
	action_button.pressed.connect(_on_select_or_buy_pressed)
	left_box.add_child(action_button)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 14)
	left_box.add_child(status_label)
	root.add_child(left_panel)

	# Right Panel: Livery & Mechanical Tuning
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.offset_left = -390.0
	right_panel.offset_right = -28.0
	right_panel.offset_top = 74.0
	right_panel.offset_bottom = 620.0
	var right_box: VBoxContainer = VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_box)

	var liv_hdr: Label = Label.new()
	liv_hdr.text = "LIVERY & AERO"
	liv_hdr.add_theme_font_size_override("font_size", 18)
	right_box.add_child(liv_hdr)

	var liv_row: HBoxContainer = HBoxContainer.new()
	for i: int in range(VehicleRoster.LIVERY_PRESETS.size()):
		var preset: Dictionary = VehicleRoster.LIVERY_PRESETS[i]
		var lb: Button = Button.new()
		lb.text = str(preset["name"]).split(" ")[0]
		lb.pressed.connect(func() -> void: apply_livery_preset(i))
		liv_row.add_child(lb)
	right_box.add_child(liv_row)

	wing_toggle = CheckButton.new()
	wing_toggle.text = "WRC Rear Aero Wing"
	wing_toggle.button_pressed = true
	wing_toggle.toggled.connect(func(on: bool) -> void:
		current_tuning.rear_wing_installed = on
		_refresh_rig_visuals()
	)
	right_box.add_child(wing_toggle)

	var tune_hdr: Label = Label.new()
	tune_hdr.text = "MECHANICAL TUNING"
	tune_hdr.add_theme_font_size_override("font_size", 18)
	right_box.add_child(tune_hdr)

	_add_tuning_slider(right_box, "spring_stiffness_scale", "Springs", 0.75, 1.35, 0.05)
	_add_tuning_slider(right_box, "damper_stiffness_scale", "Dampers", 0.75, 1.35, 0.05)
	_add_tuning_slider(right_box, "ride_height_offset_m", "Ride Height (m)", -0.04, 0.06, 0.01)
	_add_tuning_slider(right_box, "final_drive_scale", "Final Drive", 0.82, 1.22, 0.02)
	_add_tuning_slider(right_box, "awd_front_split", "AWD Front Split", 0.25, 0.65, 0.05)
	_add_tuning_slider(right_box, "brake_bias_front", "Brake Bias Front", 0.48, 0.76, 0.02)
	_add_tuning_slider(right_box, "aero_wing_scale", "Aero Wing Angle", 0.50, 1.50, 0.05)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	var reset_btn: Button = Button.new()
	reset_btn.text = "Reset Stock"
	reset_btn.custom_minimum_size = Vector2(120.0, 44.0)
	reset_btn.pressed.connect(reset_tuning_to_stock)
	btn_row.add_child(reset_btn)

	var save_btn: Button = Button.new()
	save_btn.text = "Save Setup & Back to Menu"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.custom_minimum_size = Vector2(200.0, 44.0)
	save_btn.pressed.connect(func() -> void:
		save_current_setup()
		get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	)
	btn_row.add_child(save_btn)
	right_box.add_child(btn_row)
	root.add_child(right_panel)


func _add_tuning_slider(parent: VBoxContainer, prop: String, label_txt: String, min_v: float, max_v: float, step_v: float) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var lbl: Label = Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(130.0, 24.0)
	var sl: HSlider = HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.custom_minimum_size = Vector2(140.0, 24.0)
	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(46.0, 24.0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sl.value_changed.connect(func(val: float) -> void:
		current_tuning.set(prop, val)
		val_lbl.text = "%.2f" % val
		_refresh_rig_visuals()
	)
	row.add_child(lbl)
	row.add_child(sl)
	row.add_child(val_lbl)
	parent.add_child(row)
	_sliders[prop] = sl
	_slider_values[prop] = val_lbl


func reset_tuning_to_stock() -> void:
	var stock: VehicleTuningSetup = VehicleTuningSetup.new()
	current_tuning.spring_stiffness_scale = stock.spring_stiffness_scale
	current_tuning.damper_stiffness_scale = stock.damper_stiffness_scale
	current_tuning.ride_height_offset_m = stock.ride_height_offset_m
	current_tuning.final_drive_scale = stock.final_drive_scale
	current_tuning.awd_front_split = stock.awd_front_split
	current_tuning.brake_bias_front = stock.brake_bias_front
	current_tuning.aero_wing_scale = stock.aero_wing_scale
	current_tuning.rear_wing_installed = stock.rear_wing_installed
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(selected_vehicle_id)
	_sync_ui_from_state(entry, entry["config"] as VehicleConfig)
	_refresh_rig_visuals()
	status_label.text = "Mechanical tuning reset to stock."


func select_vehicle_preview(vehicle_id: StringName) -> void:
	selected_vehicle_id = vehicle_id
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(vehicle_id)
	var cfg: VehicleConfig = entry["config"] as VehicleConfig

	var key: String = String(vehicle_id)
	if profile.vehicle_tunings.has(key) and profile.vehicle_tunings[key] is Dictionary:
		current_tuning = VehicleTuningSetup.from_dict(profile.vehicle_tunings[key] as Dictionary)
	else:
		current_tuning = VehicleTuningSetup.new()

	if preview_rig != null:
		turntable.remove_child(preview_rig)
		preview_rig.free()
	var tuned_cfg: VehicleConfig = current_tuning.apply_to_config(cfg)
	preview_rig = RallyVehicleRig.new(tuned_cfg)
	var preview_tel: VehicleTelemetry = VehicleTelemetry.new()
	for wi: int in range(4):
		preview_tel.wheel_states[wi].compression = 0.35
	preview_rig.update_from_telemetry(preview_tel, InputState.new(), null, null, false, 0.016)
	var static_drop: float = tuned_cfg.suspension_rest_length_m - 0.35 * tuned_cfg.suspension_travel_m
	preview_rig.position = Vector3(0.0, tuned_cfg.wheel_radius_m + static_drop, 0.0)
	turntable.add_child(preview_rig)

	_sync_ui_from_state(entry, cfg)
	_refresh_rig_visuals()


func apply_livery_preset(index: int) -> void:
	if index < 0 or index >= VehicleRoster.LIVERY_PRESETS.size():
		return
	var p: Dictionary = VehicleRoster.LIVERY_PRESETS[index]
	current_tuning.livery_name = str(p["name"])
	current_tuning.primary_color = p["primary"] as Color
	current_tuning.secondary_color = p["secondary"] as Color
	current_tuning.paint_metallic = float(p["metallic"])
	current_tuning.paint_roughness = float(p["roughness"])
	_refresh_rig_visuals()
	status_label.text = "Applied livery: %s" % current_tuning.livery_name


func save_current_setup() -> bool:
	profile.vehicle_tunings[String(selected_vehicle_id)] = current_tuning.to_dict()
	if selected_vehicle_id in profile.unlocked_vehicles:
		profile.active_vehicle_id = selected_vehicle_id
	return SaveManager.save_profile(profile, save_path)


func buy_upgrade_for_selected(upgrade_key: String) -> Dictionary:
	profile.vehicle_tunings[String(selected_vehicle_id)] = current_tuning.to_dict()
	var res: Dictionary = CareerManager.purchase_upgrade(profile, selected_vehicle_id, upgrade_key)
	if bool(res["ok"]):
		current_tuning = VehicleTuningSetup.from_dict(profile.vehicle_tunings[String(selected_vehicle_id)] as Dictionary)
		save_current_setup()
		var entry: Dictionary = VehicleRoster.get_vehicle_by_id(selected_vehicle_id)
		_sync_ui_from_state(entry, entry["config"] as VehicleConfig)
		_refresh_rig_visuals()
		status_label.text = "Upgrade installed (Lv %d)!" % int(res["level"])
	else:
		status_label.text = "Upgrade unavailable: %s" % str(res.get("reason", "ERROR"))
	return res


func _on_select_or_buy_pressed() -> void:
	if selected_vehicle_id in profile.unlocked_vehicles:
		profile.active_vehicle_id = selected_vehicle_id
		save_current_setup()
		status_label.text = "Selected active rally car."
	else:
		var res: Dictionary = CareerManager.purchase_vehicle(profile, selected_vehicle_id)
		if bool(res["ok"]):
			save_current_setup()
			status_label.text = "Purchased and selected!"
		else:
			status_label.text = "Need %d more Cr to unlock." % int(res.get("missing", 0))
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(selected_vehicle_id)
	_sync_ui_from_state(entry, entry["config"] as VehicleConfig)


func _sync_ui_from_state(entry: Dictionary, cfg: VehicleConfig) -> void:
	credits_label.text = "CREDITS: %d Cr" % profile.credits
	var eff: VehicleConfig = current_tuning.apply_to_config(cfg)
	var dt_name: String = "AWD" if eff.drivetrain == VehicleConfig.DrivetrainType.AWD else ("RWD" if eff.drivetrain == VehicleConfig.DrivetrainType.RWD else "FWD")
	car_specs_label.text = "%s | %s | %.0f kg | %.0f Nm | %.2f bar | ENG:%d TRB:%d SUS:%d BRK:%d" % [
		eff.display_name, dt_name, eff.mass_kg, eff.peak_torque_nm, eff.max_boost_bar,
		current_tuning.engine_upgrade_level, current_tuning.turbo_upgrade_level,
		current_tuning.suspension_upgrade_level, current_tuning.brake_upgrade_level
	]
	var owned: bool = selected_vehicle_id in profile.unlocked_vehicles
	if owned:
		action_button.text = "ACTIVE VEHICLE" if profile.active_vehicle_id == selected_vehicle_id else "SELECT VEHICLE"
	else:
		action_button.text = "BUY FOR %d Cr" % int(entry["cost"])

	for u_key_var: Variant in _upgrade_buttons.keys():
		var u_key: String = str(u_key_var)
		var meta: Dictionary = _upgrade_buttons[u_key] as Dictionary
		var ub: Button = meta["btn"] as Button
		var u_lbl: String = str(meta["label"])
		var cur_lv: int = int(current_tuning.get(u_key))
		var cost: int = CareerManager.get_upgrade_cost(cur_lv)
		if not owned:
			ub.text = "%s: LOCKED" % u_lbl
			ub.disabled = true
		elif cost < 0:
			ub.text = "%s Lv%d MAX" % [u_lbl, cur_lv]
			ub.disabled = true
		else:
			ub.text = "%s Lv%d (%d)" % [u_lbl, cur_lv, cost]
			ub.disabled = profile.credits < cost

	wing_toggle.set_pressed_no_signal(current_tuning.rear_wing_installed)
	for prop: Variant in _sliders.keys():
		var prop_key: String = str(prop)
		var val: float = float(current_tuning.get(prop_key))
		var sl: HSlider = _sliders[prop] as HSlider
		sl.set_value_no_signal(val)
		if _slider_values.has(prop_key):
			(_slider_values[prop_key] as Label).text = "%.2f" % val


func _refresh_rig_visuals() -> void:
	if preview_rig != null:
		current_tuning.apply_to_rig(preview_rig)
		var cfg: VehicleConfig = preview_rig.config
		var static_drop: float = cfg.suspension_rest_length_m - 0.35 * cfg.suspension_travel_m
		preview_rig.position.y = cfg.wheel_radius_m + static_drop + current_tuning.ride_height_offset_m
