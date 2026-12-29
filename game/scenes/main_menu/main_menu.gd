extends Control

var profile: SaveProfileData
var credits_label: Label
var status_label: Label
var _hero_turntable: Node3D
var _brand_label: Label
var _sub_pill: Label
var _launch_panel: PanelContainer
var _car_card: PanelContainer
var _btn_grid: GridContainer

const ACCENT_ORANGE: Color = Color(0.96, 0.44, 0.12)
const ACCENT_CYAN: Color = Color(0.20, 0.78, 0.96)
const ACCENT_GREEN: Color = Color(0.24, 0.84, 0.46)


func _ready() -> void:
	var loaded: Dictionary = SaveManager.load_profile()
	profile = loaded["profile"] as SaveProfileData
	_build_landscape_menu()
	resized.connect(_apply_responsive_layout)
	call_deferred("_apply_responsive_layout")


func _apply_responsive_layout() -> void:
	var vw: float = size.x if size.x > 0.0 else get_viewport_rect().size.x
	var compact: bool = vw < 980.0
	if _brand_label != null:
		_brand_label.add_theme_font_size_override("font_size", 22 if compact else 28)
	if _sub_pill != null:
		_sub_pill.visible = vw >= 900.0
	if credits_label != null:
		credits_label.add_theme_font_size_override("font_size", 12 if compact else 15)
		credits_label.clip_text = true
	if _launch_panel != null:
		var panel_w: float = clampf(vw * 0.36, 280.0, 428.0)
		_launch_panel.offset_left = 20.0 if compact else 28.0
		_launch_panel.offset_right = _launch_panel.offset_left + panel_w
	if _btn_grid != null:
		var panel_w2: float = clampf(vw * 0.36, 280.0, 428.0)
		_btn_grid.columns = 1 if panel_w2 < 340.0 else 2
	if _car_card != null:
		var card_w: float = clampf(vw * 0.28, 220.0, 352.0)
		_car_card.offset_right = -20.0 if compact else -28.0
		_car_card.offset_left = _car_card.offset_right - card_w


func _process(delta: float) -> void:
	if _hero_turntable != null:
		_hero_turntable.rotate_y(delta * 0.22)


func _make_glass_panel(bg_col: Color = Color(0.05, 0.07, 0.10, 0.84), border_col: Color = Color(0.24, 0.30, 0.38, 0.58), radius: int = 12) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(18)
	return sb


func _make_btn_style(bg_col: Color, border_col: Color, radius: int = 8) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_landscape_menu() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# 1. Full-bleed live 3D showroom hero viewport
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.045, 0.058, 0.082)
	add_child(bg)

	var sv_container: SubViewportContainer = SubViewportContainer.new()
	sv_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	sv_container.stretch = true
	sv_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sv_container)

	var sv: SubViewport = SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.msaa_3d = Viewport.MSAA_2X
	sv_container.add_child(sv)
	_populate_hero_showroom(sv)

	# Remove hard-edged scrim (glassmorphic launch panel already provides crisp contrast)

	# 2. Top Header Bar
	var top_bar: PanelContainer = PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 28.0
	top_bar.offset_right = -28.0
	top_bar.offset_top = 18.0
	top_bar.offset_bottom = 78.0
	top_bar.add_theme_stylebox_override("panel", _make_glass_panel(Color(0.05, 0.07, 0.10, 0.86), Color(0.24, 0.30, 0.38, 0.55), 10))
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 18)
	top_bar.add_child(top_row)

	_brand_label = Label.new()
	_brand_label.text = "ULTIMATE RALLY"
	_brand_label.add_theme_font_size_override("font_size", 28)
	_brand_label.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	top_row.add_child(_brand_label)

	_sub_pill = Label.new()
	_sub_pill.text = "INFINITE HORIZONS"
	_sub_pill.add_theme_font_size_override("font_size", 12)
	_sub_pill.add_theme_color_override("font_color", ACCENT_ORANGE)
	_sub_pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(_sub_pill)

	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_spacer)

	var total_cars: int = VehicleRoster.get_all_vehicles().size()
	credits_label = Label.new()
	credits_label.text = "DRIVER: %s   •   %d Cr   •   BEST: %.0f m   •   GARAGE: %d/%d" % [
		profile.player_name, profile.credits, profile.best_endless_distance_m,
		profile.unlocked_vehicles.size(), total_cars
	]
	credits_label.add_theme_font_size_override("font_size", 15)
	credits_label.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
	credits_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(credits_label)
	add_child(top_bar)

	# 3. Left Hero Launch Dashboard Panel
	_launch_panel = PanelContainer.new()
	_launch_panel.anchor_top = 0.0
	_launch_panel.anchor_bottom = 1.0
	_launch_panel.offset_left = 28.0
	_launch_panel.offset_right = 456.0
	_launch_panel.offset_top = 98.0
	_launch_panel.offset_bottom = -28.0
	_launch_panel.add_theme_stylebox_override("panel", _make_glass_panel())
	var launch_scroll: ScrollContainer = ScrollContainer.new()
	launch_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	launch_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	launch_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var launch_box: VBoxContainer = VBoxContainer.new()
	launch_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	launch_box.add_theme_constant_override("separation", 10)
	launch_scroll.add_child(launch_box)
	_launch_panel.add_child(launch_scroll)

	var hero_hdr: Label = Label.new()
	hero_hdr.text = "LAUNCH DASHBOARD"
	hero_hdr.add_theme_font_size_override("font_size", 13)
	hero_hdr.add_theme_color_override("font_color", Color(0.62, 0.72, 0.84))
	launch_box.add_child(hero_hdr)

	_btn_grid = GridContainer.new()
	_btn_grid.name = "MenuButtonGrid"
	_btn_grid.columns = 2
	_btn_grid.add_theme_constant_override("h_separation", 10)
	_btn_grid.add_theme_constant_override("v_separation", 10)
	launch_box.add_child(_btn_grid)

	_add_menu_btn(_btn_grid, "Endless Horizon", func() -> void: _launch_stage(), Color(0.86, 0.34, 0.08), Color(1.0, 0.56, 0.24), 52.0)
	_add_menu_btn(_btn_grid, "Career Championship", func() -> void: get_tree().change_scene_to_file("res://scenes/career/career_menu.tscn"), Color(0.10, 0.34, 0.52), ACCENT_CYAN, 52.0)
	_add_menu_btn(_btn_grid, "Time Trial", func() -> void: _launch_mode(RaceModeController.RaceMode.TIME_TRIAL), Color(0.11, 0.15, 0.21), Color(0.28, 0.36, 0.48), 44.0)
	_add_menu_btn(_btn_grid, "Drift Attack", func() -> void: _launch_mode(RaceModeController.RaceMode.DRIFT_ATTACK), Color(0.11, 0.15, 0.21), Color(0.28, 0.36, 0.48), 44.0)
	_add_menu_btn(_btn_grid, "Hill Climb", func() -> void: _launch_mode(RaceModeController.RaceMode.HILL_CLIMB), Color(0.11, 0.15, 0.21), Color(0.28, 0.36, 0.48), 44.0)
	_add_menu_btn(_btn_grid, "Free Roam", func() -> void: _launch_mode(RaceModeController.RaceMode.FREE_ROAM), Color(0.11, 0.15, 0.21), Color(0.28, 0.36, 0.48), 44.0)
	_add_menu_btn(_btn_grid, "Garage & Tuning", func() -> void: get_tree().change_scene_to_file("res://scenes/garage/garage_menu.tscn"), Color(0.10, 0.32, 0.20), ACCENT_GREEN, 46.0)
	_add_menu_btn(_btn_grid, "Proving Ground", func() -> void: get_tree().change_scene_to_file("res://scenes/proving_ground/proving_ground.tscn"), Color(0.14, 0.17, 0.23), Color(0.32, 0.40, 0.52), 46.0)
	_add_menu_btn(_btn_grid, "Credits / Licenses", func() -> void: _show_credits(), Color(0.10, 0.13, 0.18), Color(0.24, 0.30, 0.40), 40.0)
	_add_menu_btn(_btn_grid, "Quit", func() -> void: get_tree().quit(0), Color(0.24, 0.10, 0.11), Color(0.58, 0.22, 0.24), 40.0)

	var p_spacer: Control = Control.new()
	p_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	launch_box.add_child(p_spacer)

	status_label = Label.new()
	var total_tracks: int = TrackConfig.get_all_tracks().size()
	status_label.text = "%d Global Tracks  •  %d Rally Cars  •  120Hz Physics Ready" % [total_tracks, total_cars]
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", ACCENT_CYAN)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	launch_box.add_child(status_label)
	add_child(_launch_panel)

	# 4. Bottom-Right Active Vehicle Telemetry Card
	var active_entry: Dictionary = VehicleRoster.get_vehicle_by_id(profile.active_vehicle_id)
	var active_cfg: VehicleConfig = active_entry["config"] as VehicleConfig
	var dt_str: String = "AWD" if active_cfg.drivetrain == VehicleConfig.DrivetrainType.AWD else ("RWD" if active_cfg.drivetrain == VehicleConfig.DrivetrainType.RWD else "FWD")

	_car_card = PanelContainer.new()
	_car_card.anchor_left = 1.0
	_car_card.anchor_right = 1.0
	_car_card.anchor_top = 1.0
	_car_card.anchor_bottom = 1.0
	_car_card.offset_left = -380.0
	_car_card.offset_right = -28.0
	_car_card.offset_top = -126.0
	_car_card.offset_bottom = -28.0
	_car_card.add_theme_stylebox_override("panel", _make_glass_panel(Color(0.05, 0.07, 0.10, 0.82), Color(0.24, 0.30, 0.38, 0.55), 10))
	var card_box: VBoxContainer = VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 4)
	_car_card.add_child(card_box)

	var c_eyebrow: Label = Label.new()
	c_eyebrow.text = "ACTIVE RALLY VEHICLE"
	c_eyebrow.add_theme_font_size_override("font_size", 10)
	c_eyebrow.add_theme_color_override("font_color", ACCENT_ORANGE)
	card_box.add_child(c_eyebrow)

	var c_name: Label = Label.new()
	c_name.text = VehicleRoster.format_vehicle_title(active_entry)
	c_name.add_theme_font_size_override("font_size", 18)
	c_name.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	card_box.add_child(c_name)

	var c_stats: Label = Label.new()
	c_stats.text = "%s  •  %.0f kg  •  %.0f Nm  •  %.2f bar" % [dt_str, active_cfg.mass_kg, active_cfg.peak_torque_nm, active_cfg.max_boost_bar]
	c_stats.add_theme_font_size_override("font_size", 13)
	c_stats.add_theme_color_override("font_color", Color(0.76, 0.83, 0.92))
	card_box.add_child(c_stats)
	add_child(_car_card)


func _populate_hero_showroom(sv: SubViewport) -> void:
	var studio: Node3D = Node3D.new()
	sv.add_child(studio)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.048, 0.062, 0.088)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.40, 0.52)
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.35
	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = env
	studio.add_child(w_env)

	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-34.0, 42.0, 0.0)
	key_light.light_color = Color(1.0, 0.96, 0.90)
	key_light.light_energy = 2.0
	key_light.shadow_enabled = true
	studio.add_child(key_light)

	var rim: SpotLight3D = SpotLight3D.new()
	rim.position = Vector3(-3.8, 3.4, -4.4)
	rim.look_at_from_position(rim.position, Vector3(0.0, 0.6, 0.0), Vector3.UP)
	rim.light_color = Color(0.98, 0.58, 0.28)
	rim.light_energy = 5.0
	rim.spot_range = 16.0
	studio.add_child(rim)

	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2(36.0, 36.0)
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.04, 0.05, 0.068)
	floor_mat.metallic = 0.14
	floor_mat.roughness = 0.80
	floor_mesh.material = floor_mat
	floor_mi.mesh = floor_mesh
	floor_mi.position = Vector3(0.0, -0.17, 0.0)
	studio.add_child(floor_mi)

	_hero_turntable = Node3D.new()
	_hero_turntable.name = "HeroTurntable"
	_hero_turntable.rotation_degrees = Vector3(0.0, 148.0, 0.0)
	studio.add_child(_hero_turntable)

	var pad_mi: MeshInstance3D = MeshInstance3D.new()
	var pad_mesh: CylinderMesh = CylinderMesh.new()
	pad_mesh.top_radius = 3.25
	pad_mesh.bottom_radius = 3.45
	pad_mesh.height = 0.16
	pad_mesh.radial_segments = 64
	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.085, 0.10, 0.13)
	pad_mat.metallic = 0.18
	pad_mat.roughness = 0.72
	pad_mesh.material = pad_mat
	pad_mi.mesh = pad_mesh
	pad_mi.position = Vector3(0.0, -0.08, 0.0)
	_hero_turntable.add_child(pad_mi)

	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	var ring_mesh: TorusMesh = TorusMesh.new()
	ring_mesh.inner_radius = 3.22
	ring_mesh.outer_radius = 3.27
	ring_mesh.rings = 64
	ring_mesh.ring_segments = 10
	var ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	ring_mat.albedo_color = ACCENT_CYAN
	ring_mat.emission_enabled = true
	ring_mat.emission = ACCENT_CYAN
	ring_mat.emission_energy_multiplier = 1.8
	ring_mesh.material = ring_mat
	ring_mi.mesh = ring_mesh
	_hero_turntable.add_child(ring_mi)

	# Build player's active rally car on turntable (with full VehicleBuildSpec + CC0 GLB parity)
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(profile.active_vehicle_id)
	var base_cfg: VehicleConfig = entry["config"] as VehicleConfig
	var build_spec: VehicleBuildSpec = profile.get_build_spec(profile.active_vehicle_id)
	var key: String = String(profile.active_vehicle_id)
	var tuning: VehicleTuningSetup = VehicleTuningSetup.from_dict(profile.vehicle_tunings[key] as Dictionary) if (profile.vehicle_tunings.has(key) and profile.vehicle_tunings[key] is Dictionary) else build_spec.to_tuning_setup()
	var eff_cfg: VehicleConfig = tuning.apply_to_config(base_cfg)
	var rig: RallyVehicleRig = RallyVehicleRig.new(eff_cfg)
	var preview_comp: float = 0.50 if eff_cfg.body_style == &"raid_pickup" else 0.72
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	for wi: int in range(4):
		tel.wheel_states[wi].compression = preview_comp
	rig.update_from_telemetry(tel, InputState.new(), null, null, true, 0.016)
	var static_drop: float = eff_cfg.suspension_rest_length_m - preview_comp * eff_cfg.suspension_travel_m
	rig.position = Vector3(0.0, eff_cfg.wheel_radius_m + static_drop + tuning.ride_height_offset_m, 0.0)
	tuning.apply_to_rig(rig)
	rig.apply_build_spec(build_spec)
	_hero_turntable.add_child(rig)
	if entry.has("external_glb_path"):
		var glb_ad: GlbVehicleAdapter = GlbVehicleAdapter.new()
		glb_ad.position = Vector3(0.0, 0.06, 0.0)
		var g_ok: bool = glb_ad.load_glb_vehicle(
			str(entry["external_glb_path"]),
			float(entry.get("glb_scale", 1.0)),
			float(entry.get("glb_yaw_offset_deg", 180.0))
		)
		if g_ok:
			glb_ad.apply_build_spec(build_spec)
			_hero_turntable.add_child(glb_ad)
			rig.visible = false
		else:
			glb_ad.free()

	# Offset camera so car sits beautifully in the right 60% of the frame
	var cam: Camera3D = Camera3D.new()
	cam.fov = 42.0
	cam.position = Vector3(2.9, 1.55, 5.45)
	studio.add_child(cam)
	cam.look_at(Vector3(-1.35, 0.52, 0.0), Vector3.UP)


func _add_menu_btn(
	parent: Container,
	caption: String,
	action: Callable,
	bg_col: Color = Color(0.11, 0.15, 0.21),
	border_col: Color = Color(0.28, 0.36, 0.48),
	min_h: float = 48.0
) -> Button:
	var b: Button = Button.new()
	b.name = caption.replace(" ", "")
	b.text = caption
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(180.0, min_h)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", _make_btn_style(bg_col, border_col, 8))
	b.add_theme_stylebox_override("hover", _make_btn_style(bg_col.lightened(0.14), border_col.lightened(0.22), 8))
	b.add_theme_stylebox_override("pressed", _make_btn_style(bg_col.darkened(0.12), border_col, 8))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _launch_stage() -> void:
	StageLaunchConfig.configure_endless()
	get_tree().change_scene_to_file("res://scenes/rally_stage/rally_stage.tscn")


func _launch_mode(mode: RaceModeController.RaceMode) -> void:
	StageLaunchConfig.configure_mode(mode)
	get_tree().change_scene_to_file("res://scenes/rally_stage/rally_stage.tscn")


func _show_credits() -> void:
	var manifest: Dictionary = AssetManifestLoader.load_manifest()
	var credits_txt: String = AssetManifestLoader.build_attribution_credits(manifest)
	status_label.text = "Licenses verified. %s" % ("All assets procedural/owned." if credits_txt.is_empty() else credits_txt)
