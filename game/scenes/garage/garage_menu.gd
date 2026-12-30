extends Node3D

var profile: SaveProfileData
var save_path: String = SaveManager.DEFAULT_SAVE_PATH
var selected_vehicle_id: StringName = &"rally_fwd_junior"
var current_tuning: VehicleTuningSetup = VehicleTuningSetup.new()
var current_build_spec: VehicleBuildSpec = VehicleBuildSpec.new()

var turntable: Node3D
var preview_rig: RallyVehicleRig
var preview_glb_adapter: GlbVehicleAdapter = null
var camera: Camera3D

var credits_label: Label
var car_title_label: Label
var car_desc_label: Label
var car_specs_label: Label
var action_button: Button
var race_button: Button
var status_label: Label
var wing_toggle: CheckButton
var mudflaps_toggle: CheckButton
var plate_input: LineEdit
var tint_slider: HSlider
var tint_value_label: Label

var _sliders: Dictionary = {}
var _slider_values: Dictionary = {}
var _upgrade_buttons: Dictionary = {}
var _roster_buttons: Dictionary = {}
var _stat_bars: Dictionary = {}
var _stat_values: Dictionary = {}
var _finish_buttons: Dictionary = {}
var _rim_style_buttons: Dictionary = {}
var _aero_buttons: Dictionary = {}
var _ui_root: Control
var _left_panel: PanelContainer
var _center_dock: PanelContainer
var _right_panel: PanelContainer

const ACCENT_ORANGE: Color = Color(0.96, 0.44, 0.12)
const ACCENT_CYAN: Color = Color(0.20, 0.78, 0.96)
const ACCENT_GREEN: Color = Color(0.24, 0.84, 0.46)


func _ready() -> void:
	var loaded: Dictionary = SaveManager.load_profile(save_path)
	profile = loaded["profile"] as SaveProfileData
	selected_vehicle_id = profile.active_vehicle_id

	_build_studio_3d()
	_build_garage_ui()
	select_vehicle_preview(selected_vehicle_id)


func _process(delta: float) -> void:
	if turntable != null:
		turntable.rotate_y(delta * 0.28)


func _build_studio_3d() -> void:
	turntable = ServiceBayShowroomBuilder.build_showroom(self, ACCENT_ORANGE, 152.0)

	camera = Camera3D.new()
	camera.fov = 44.0
	camera.position = Vector3(4.15, 1.58, 5.15)
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.56, -0.35), Vector3.UP)


func _make_glass_panel(bg_col: Color = Color(0.06, 0.08, 0.11, 0.86), border_col: Color = Color(0.24, 0.30, 0.38, 0.65), radius: int = 10) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(14)
	return sb


func _make_button_style(bg_col: Color, border_col: Color, radius: int = 7) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _build_garage_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "GarageUI"
	add_child(layer)

	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.clip_contents = true
	layer.add_child(root)
	_ui_root = root
	_ui_root.resized.connect(_apply_responsive_layout)
	call_deferred("_apply_responsive_layout")

	# --- TOP HEADER BAR ---
	var header: PanelContainer = PanelContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 20.0
	header.offset_right = -20.0
	header.offset_top = 14.0
	header.offset_bottom = 66.0
	header.add_theme_stylebox_override("panel", _make_glass_panel(Color(0.05, 0.07, 0.10, 0.90), Color(0.22, 0.28, 0.36, 0.6), 10))
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 20)
	header.add_child(top_bar)

	var title: Label = Label.new()
	title.text = "GARAGE & SHOWROOM"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
	top_bar.add_child(title)

	var count_badge: Label = Label.new()
	count_badge.text = "%d CARS" % VehicleRoster.get_all_vehicles().size()
	count_badge.add_theme_font_size_override("font_size", 14)
	count_badge.add_theme_color_override("font_color", ACCENT_CYAN)
	count_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(count_badge)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	credits_label = Label.new()
	credits_label.add_theme_font_size_override("font_size", 18)
	credits_label.add_theme_color_override("font_color", ACCENT_ORANGE)
	credits_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(credits_label)

	var back_btn: Button = Button.new()
	back_btn.text = "BACK TO MENU"
	back_btn.custom_minimum_size = Vector2(140.0, 32.0)
	back_btn.add_theme_stylebox_override("normal", _make_button_style(Color(0.14, 0.17, 0.22), Color(0.32, 0.38, 0.48), 6))
	back_btn.pressed.connect(func() -> void:
		save_current_setup()
		get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	)
	top_bar.add_child(back_btn)
	root.add_child(header)

	# --- LEFT PANEL: SCROLLABLE ROSTER ---
	_left_panel = PanelContainer.new()
	_left_panel.anchor_top = 0.0
	_left_panel.anchor_bottom = 1.0
	_left_panel.offset_left = 20.0
	_left_panel.offset_right = 330.0
	_left_panel.offset_top = 78.0
	_left_panel.offset_bottom = -20.0
	_left_panel.add_theme_stylebox_override("panel", _make_glass_panel())
	var left_box: VBoxContainer = VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 8)
	_left_panel.add_child(left_box)

	var roster_hdr: Label = Label.new()
	roster_hdr.text = "VEHICLE ROSTER (%d)" % VehicleRoster.get_all_vehicles().size()
	roster_hdr.add_theme_font_size_override("font_size", 14)
	roster_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	left_box.add_child(roster_hdr)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var roster_list: VBoxContainer = VBoxContainer.new()
	roster_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_list.add_theme_constant_override("separation", 6)
	scroll.add_child(roster_list)
	left_box.add_child(scroll)

	for entry: Dictionary in VehicleRoster.get_all_vehicles():
		var vid: StringName = entry["id"] as StringName
		var cfg: VehicleConfig = entry["config"] as VehicleConfig
		var dt_tag: String = "AWD" if cfg.drivetrain == VehicleConfig.DrivetrainType.AWD else ("RWD" if cfg.drivetrain == VehicleConfig.DrivetrainType.RWD else "FWD")
		var b: Button = Button.new()
		b.name = "Roster_" + String(vid)
		b.custom_minimum_size = Vector2(180.0, 46.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s\n%s  •  %s  •  %.0f Nm" % [cfg.display_name, str(entry["class_name"]), dt_tag, cfg.peak_torque_nm]
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: select_vehicle_preview(vid))
		roster_list.add_child(b)
		_roster_buttons[String(vid)] = b

	root.add_child(_left_panel)

	# --- BOTTOM CENTER: CAR SPECS & STAT BARS DOCK ---
	_center_dock = PanelContainer.new()
	_center_dock.anchor_left = 0.0
	_center_dock.anchor_right = 1.0
	_center_dock.anchor_top = 1.0
	_center_dock.anchor_bottom = 1.0
	_center_dock.offset_left = 346.0
	_center_dock.offset_right = -402.0
	_center_dock.offset_top = -194.0
	_center_dock.offset_bottom = -20.0
	_center_dock.add_theme_stylebox_override("panel", _make_glass_panel(Color(0.05, 0.07, 0.10, 0.88), Color(0.24, 0.30, 0.38, 0.65), 10))
	var dock_box: VBoxContainer = VBoxContainer.new()
	dock_box.add_theme_constant_override("separation", 6)
	_center_dock.add_child(dock_box)

	car_title_label = Label.new()
	car_title_label.add_theme_font_size_override("font_size", 20)
	car_title_label.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	dock_box.add_child(car_title_label)

	car_desc_label = Label.new()
	car_desc_label.add_theme_font_size_override("font_size", 12)
	car_desc_label.add_theme_color_override("font_color", Color(0.68, 0.75, 0.84))
	car_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock_box.add_child(car_desc_label)

	var stats_grid: GridContainer = GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 18)
	stats_grid.add_theme_constant_override("v_separation", 4)
	_add_stat_bar(stats_grid, "torque", "POWER", ACCENT_ORANGE, 750.0)
	_add_stat_bar(stats_grid, "boost", "BOOST", ACCENT_CYAN, 2.5)
	_add_stat_bar(stats_grid, "weight", "AGILITY", ACCENT_GREEN, 1.0)
	_add_stat_bar(stats_grid, "aero", "AERO", Color(0.76, 0.56, 0.98), 0.85)
	dock_box.add_child(stats_grid)

	car_specs_label = Label.new()
	car_specs_label.add_theme_font_size_override("font_size", 12)
	car_specs_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	dock_box.add_child(car_specs_label)

	var cta_row: HBoxContainer = HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 10)
	action_button = Button.new()
	action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_button.custom_minimum_size = Vector2(180.0, 36.0)
	action_button.pressed.connect(_on_select_or_buy_pressed)
	cta_row.add_child(action_button)

	race_button = Button.new()
	race_button.text = "RACE NOW"
	race_button.custom_minimum_size = Vector2(130.0, 36.0)
	race_button.add_theme_stylebox_override("normal", _make_button_style(Color(0.86, 0.36, 0.08), Color(1.0, 0.56, 0.24), 7))
	race_button.pressed.connect(func() -> void:
		save_current_setup()
		StageLaunchConfig.configure_endless()
		get_tree().change_scene_to_file("res://scenes/rally_stage/rally_stage.tscn")
	)
	cta_row.add_child(race_button)
	dock_box.add_child(cta_row)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", ACCENT_CYAN)
	dock_box.add_child(status_label)
	root.add_child(_center_dock)

	# --- RIGHT PANEL: LIVERY, UPGRADES & MECHANICAL TUNING ---
	_right_panel = PanelContainer.new()
	_right_panel.anchor_left = 1.0
	_right_panel.anchor_right = 1.0
	_right_panel.anchor_top = 0.0
	_right_panel.anchor_bottom = 1.0
	_right_panel.offset_left = -386.0
	_right_panel.offset_right = -20.0
	_right_panel.offset_top = 78.0
	_right_panel.offset_bottom = -20.0
	_right_panel.add_theme_stylebox_override("panel", _make_glass_panel())
	var right_scroll: ScrollContainer = ScrollContainer.new()
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var right_box: VBoxContainer = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 8)
	right_scroll.add_child(right_box)
	_right_panel.add_child(right_scroll)

	var liv_hdr: Label = Label.new()
	liv_hdr.text = "LIVERY, PAINT & PLATE"
	liv_hdr.add_theme_font_size_override("font_size", 14)
	liv_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(liv_hdr)

	var liv_grid: GridContainer = GridContainer.new()
	liv_grid.columns = 4
	liv_grid.add_theme_constant_override("h_separation", 5)
	liv_grid.add_theme_constant_override("v_separation", 5)
	for i: int in range(VehicleRoster.LIVERY_PRESETS.size()):
		var preset: Dictionary = VehicleRoster.LIVERY_PRESETS[i]
		var lb: Button = Button.new()
		lb.text = str(preset["name"]).split(" ")[0]
		lb.custom_minimum_size = Vector2(76.0, 28.0)
		lb.add_theme_font_size_override("font_size", 11)
		var p_col: Color = preset["primary"] as Color
		lb.add_theme_stylebox_override("normal", _make_button_style(p_col.darkened(0.28), p_col.lightened(0.25), 5))
		if p_col.get_luminance() > 0.60:
			lb.add_theme_color_override("font_color", Color(0.10, 0.12, 0.15))
		lb.pressed.connect(func() -> void: apply_livery_preset(i))
		liv_grid.add_child(lb)
	right_box.add_child(liv_grid)

	var paint_hdr: Label = Label.new()
	paint_hdr.text = "PRIMARY PAINT"
	paint_hdr.add_theme_font_size_override("font_size", 12)
	paint_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(paint_hdr)

	var paint_grid: GridContainer = GridContainer.new()
	paint_grid.columns = 4
	paint_grid.add_theme_constant_override("h_separation", 4)
	paint_grid.add_theme_constant_override("v_separation", 4)
	for sw: Array in [
		["Crimson", "c21714"],
		["Cobalt", "1a52c7"],
		["Emerald", "1a8f47"],
		["Solar", "e0ad14"],
		["Alpine", "d8dde6"],
		["Carbon", "242933"],
		["Titanium", "68707a"],
		["Papaya", "e86a17"],
	]:
		var sw_name: String = str(sw[0])
		var sw_hex: String = str(sw[1])
		var sw_col: Color = Color.html(sw_hex)
		var pb: Button = Button.new()
		pb.text = sw_name
		pb.custom_minimum_size = Vector2(74.0, 24.0)
		pb.add_theme_font_size_override("font_size", 10)
		pb.add_theme_stylebox_override("normal", _make_button_style(sw_col.darkened(0.20), sw_col.lightened(0.22), 5))
		if sw_col.get_luminance() > 0.58:
			pb.add_theme_color_override("font_color", Color(0.10, 0.12, 0.15))
		pb.pressed.connect(func() -> void: apply_paint_color(sw_name, sw_hex))
		paint_grid.add_child(pb)
	right_box.add_child(paint_grid)

	var fin_hdr: Label = Label.new()
	fin_hdr.text = "PAINT FINISH"
	fin_hdr.add_theme_font_size_override("font_size", 12)
	fin_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(fin_hdr)

	var fin_row: HBoxContainer = HBoxContainer.new()
	fin_row.add_theme_constant_override("separation", 4)
	for fin_id: StringName in VehicleBuildSpec.VALID_FINISHES:
		var fb: Button = Button.new()
		fb.name = "Finish_" + String(fin_id)
		fb.text = String(fin_id).capitalize()
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(56.0, 24.0)
		fb.add_theme_font_size_override("font_size", 10)
		fb.pressed.connect(func() -> void: apply_paint_finish(fin_id))
		fin_row.add_child(fb)
		_finish_buttons[String(fin_id)] = fb
	right_box.add_child(fin_row)

	var plate_row: HBoxContainer = HBoxContainer.new()
	plate_row.add_theme_constant_override("separation", 6)
	var plate_lbl: Label = Label.new()
	plate_lbl.text = "PLATE"
	plate_lbl.custom_minimum_size = Vector2(46.0, 26.0)
	plate_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate_lbl.add_theme_font_size_override("font_size", 11)
	plate_lbl.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	plate_input = LineEdit.new()
	plate_input.name = "PlateLineEdit"
	plate_input.max_length = 8
	plate_input.placeholder_text = "HRZ-101"
	plate_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate_input.text_submitted.connect(func(txt: String) -> void: apply_custom_plate(txt))
	var plate_btn: Button = Button.new()
	plate_btn.text = "Apply"
	plate_btn.custom_minimum_size = Vector2(64.0, 26.0)
	plate_btn.add_theme_font_size_override("font_size", 11)
	plate_btn.pressed.connect(func() -> void: apply_custom_plate(plate_input.text))
	plate_row.add_child(plate_lbl)
	plate_row.add_child(plate_input)
	plate_row.add_child(plate_btn)
	right_box.add_child(plate_row)

	var aero_hdr: Label = Label.new()
	aero_hdr.text = "AERO KIT & GLASS TINT"
	aero_hdr.add_theme_font_size_override("font_size", 12)
	aero_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(aero_hdr)

	var aero_grid: GridContainer = GridContainer.new()
	aero_grid.columns = 2
	aero_grid.add_theme_constant_override("h_separation", 4)
	aero_grid.add_theme_constant_override("v_separation", 4)
	for ak: Array in [
		[&"stock", "Stock"],
		[&"rally_wing", "Rally Wing"],
		[&"widebody_gp", "Widebody GP"],
		[&"clean_street", "Clean Street"],
	]:
		var ak_id: StringName = ak[0] as StringName
		var ab: Button = Button.new()
		ab.name = "Aero_" + String(ak_id)
		ab.text = str(ak[1])
		ab.custom_minimum_size = Vector2(148.0, 24.0)
		ab.add_theme_font_size_override("font_size", 10)
		ab.pressed.connect(func() -> void: apply_aero_kit(ak_id))
		aero_grid.add_child(ab)
		_aero_buttons[String(ak_id)] = ab
	right_box.add_child(aero_grid)

	wing_toggle = CheckButton.new()
	wing_toggle.text = "WRC Rear Aero Wing"
	wing_toggle.button_pressed = true
	wing_toggle.toggled.connect(func(on: bool) -> void:
		current_tuning.rear_wing_installed = on
		current_build_spec.aero_kit = (&"rally_wing" if on else &"clean_street")
		_refresh_rig_visuals()
		_refresh_selector_highlights()
	)
	right_box.add_child(wing_toggle)

	mudflaps_toggle = CheckButton.new()
	mudflaps_toggle.text = "Rally Mudflaps"
	mudflaps_toggle.button_pressed = true
	mudflaps_toggle.toggled.connect(func(on: bool) -> void:
		current_tuning.mudflaps_installed = on
		current_build_spec.mudflaps_installed = on
		_refresh_rig_visuals()
	)
	right_box.add_child(mudflaps_toggle)

	var tint_row: HBoxContainer = HBoxContainer.new()
	var tint_lbl: Label = Label.new()
	tint_lbl.text = "Window Tint"
	tint_lbl.custom_minimum_size = Vector2(114.0, 22.0)
	tint_lbl.add_theme_font_size_override("font_size", 12)
	tint_slider = HSlider.new()
	tint_slider.name = "WindowTintSlider"
	tint_slider.min_value = 0.08
	tint_slider.max_value = 0.65
	tint_slider.step = 0.02
	tint_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tint_value_label = Label.new()
	tint_value_label.custom_minimum_size = Vector2(44.0, 22.0)
	tint_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tint_value_label.add_theme_font_size_override("font_size", 12)
	tint_slider.value_changed.connect(func(val: float) -> void:
		apply_window_tint(val)
	)
	tint_row.add_child(tint_lbl)
	tint_row.add_child(tint_slider)
	tint_row.add_child(tint_value_label)
	right_box.add_child(tint_row)

	var rim_hdr: Label = Label.new()
	rim_hdr.text = "WHEEL RIM STYLE"
	rim_hdr.add_theme_font_size_override("font_size", 12)
	rim_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(rim_hdr)

	var rim_grid: GridContainer = GridContainer.new()
	rim_grid.columns = 2
	rim_grid.add_theme_constant_override("h_separation", 4)
	rim_grid.add_theme_constant_override("v_separation", 4)
	for rs: Array in [
		[&"rally_multi", "Rally Multi"],
		[&"turbines", "Turbines"],
		[&"mesh_gold", "Mesh Gold"],
		[&"steel_raid", "Steel Raid"],
	]:
		var rs_id: StringName = rs[0] as StringName
		var rb2: Button = Button.new()
		rb2.name = "RimStyle_" + String(rs_id)
		rb2.text = str(rs[1])
		rb2.custom_minimum_size = Vector2(148.0, 24.0)
		rb2.add_theme_font_size_override("font_size", 10)
		rb2.pressed.connect(func() -> void: apply_rim_style(rs_id))
		rim_grid.add_child(rb2)
		_rim_style_buttons[String(rs_id)] = rb2
	right_box.add_child(rim_grid)

	var whl_hdr: Label = Label.new()
	whl_hdr.text = "WHEEL FINISH"
	whl_hdr.add_theme_font_size_override("font_size", 12)
	whl_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(whl_hdr)

	var whl_row: GridContainer = GridContainer.new()
	whl_row.columns = 3
	whl_row.add_theme_constant_override("h_separation", 4)
	whl_row.add_theme_constant_override("v_separation", 4)
	for wf: Array in [
		["Silver", Color(0.84, 0.86, 0.88)],
		["Gold", Color(0.88, 0.70, 0.20)],
		["Bronze", Color(0.56, 0.40, 0.24)],
		["Gunmetal", Color(0.24, 0.26, 0.30)],
		["White", Color(0.90, 0.91, 0.92)],
		["Black", Color(0.10, 0.11, 0.13)],
	]:
		var w_name: String = str(wf[0])
		var w_col: Color = wf[1] as Color
		var wb: Button = Button.new()
		wb.text = w_name
		wb.custom_minimum_size = Vector2(96.0, 24.0)
		wb.add_theme_font_size_override("font_size", 10)
		wb.add_theme_stylebox_override("normal", _make_button_style(w_col.darkened(0.25), w_col.lightened(0.2), 5))
		if w_col.get_luminance() > 0.58:
			wb.add_theme_color_override("font_color", Color(0.10, 0.12, 0.15))
		wb.pressed.connect(func() -> void: apply_wheel_finish(w_name, w_col))
		whl_row.add_child(wb)
	right_box.add_child(whl_row)

	var cal_hdr: Label = Label.new()
	cal_hdr.text = "BRAKE CALIPERS"
	cal_hdr.add_theme_font_size_override("font_size", 12)
	cal_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(cal_hdr)

	var cal_row: GridContainer = GridContainer.new()
	cal_row.columns = 3
	cal_row.add_theme_constant_override("h_separation", 4)
	cal_row.add_theme_constant_override("v_separation", 4)
	for cf: Array in [
		["Red", "d9211a"],
		["Yellow", "f2b705"],
		["Cyan", "00a8e8"],
		["Green", "26b85a"],
		["Orange", "f54e1e"],
		["Silver", "c2c7d1"],
	]:
		var c_name: String = str(cf[0])
		var c_hex: String = str(cf[1])
		var c_col: Color = Color.html(c_hex)
		var cb: Button = Button.new()
		cb.text = c_name
		cb.custom_minimum_size = Vector2(96.0, 24.0)
		cb.add_theme_font_size_override("font_size", 10)
		cb.add_theme_stylebox_override("normal", _make_button_style(c_col.darkened(0.24), c_col.lightened(0.20), 5))
		if c_col.get_luminance() > 0.58:
			cb.add_theme_color_override("font_color", Color(0.10, 0.12, 0.15))
		cb.pressed.connect(func() -> void: apply_caliper_color(c_name, c_hex))
		cal_row.add_child(cb)
	right_box.add_child(cal_row)

	var tyre_hdr: Label = Label.new()
	tyre_hdr.text = "TYRE COMPOUND"
	tyre_hdr.add_theme_font_size_override("font_size", 12)
	tyre_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(tyre_hdr)

	var tyre_row: GridContainer = GridContainer.new()
	tyre_row.columns = 2
	tyre_row.add_theme_constant_override("h_separation", 4)
	tyre_row.add_theme_constant_override("v_separation", 4)
	for tc: Array in [
		[&"all_terrain", "All-Terrain"],
		[&"tarmac_soft", "Tarmac Soft"],
		[&"gravel_chunk", "Gravel Rally"],
		[&"snow_stud", "Snow Stud"],
	]:
		var tc_id: StringName = tc[0] as StringName
		var tc_lbl: String = str(tc[1])
		var tb: Button = Button.new()
		tb.text = tc_lbl
		tb.custom_minimum_size = Vector2(148.0, 24.0)
		tb.add_theme_font_size_override("font_size", 10)
		tb.pressed.connect(func() -> void: apply_tyre_compound(tc_id, tc_lbl))
		tyre_row.add_child(tb)
	right_box.add_child(tyre_row)

	var upg_hdr: Label = Label.new()
	upg_hdr.text = "PERFORMANCE UPGRADES"
	upg_hdr.add_theme_font_size_override("font_size", 14)
	upg_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(upg_hdr)

	var upg_grid: GridContainer = GridContainer.new()
	upg_grid.columns = 2
	upg_grid.add_theme_constant_override("h_separation", 6)
	upg_grid.add_theme_constant_override("v_separation", 6)
	for pair: Array in [
		["engine_upgrade_level", "ENG"],
		["turbo_upgrade_level", "TURBO"],
		["nitrous_level", "NITROUS"],
		["suspension_upgrade_level", "SUSP"],
		["brake_upgrade_level", "BRAKE"],
		["diff_level", "DIFF"],
	]:
		var u_key: String = str(pair[0])
		var u_lbl: String = str(pair[1])
		var ub: Button = Button.new()
		ub.name = "Upgrade_" + u_lbl
		ub.custom_minimum_size = Vector2(156.0, 32.0)
		ub.add_theme_font_size_override("font_size", 11)
		ub.add_theme_color_override("font_disabled_color", Color(0.62, 0.68, 0.76))
		ub.pressed.connect(func() -> void: buy_upgrade_for_selected(u_key))
		upg_grid.add_child(ub)
		_upgrade_buttons[u_key] = {"btn": ub, "label": u_lbl}
	right_box.add_child(upg_grid)

	var tune_hdr: Label = Label.new()
	tune_hdr.text = "MECHANICAL TUNING"
	tune_hdr.add_theme_font_size_override("font_size", 14)
	tune_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
	right_box.add_child(tune_hdr)

	_add_tuning_slider(right_box, "spring_stiffness_scale", "Springs", 0.75, 1.35, 0.05)
	_add_tuning_slider(right_box, "damper_stiffness_scale", "Dampers", 0.75, 1.35, 0.05)
	_add_tuning_slider(right_box, "ride_height_offset_m", "Ride Height", -0.04, 0.06, 0.01)
	_add_tuning_slider(right_box, "final_drive_scale", "Final Drive", 0.82, 1.22, 0.02)
	_add_tuning_slider(right_box, "awd_front_split", "AWD Front Split", 0.25, 0.65, 0.05)
	_add_tuning_slider(right_box, "lsd_lock_ratio", "Diff LSD Lock", 0.20, 0.90, 0.05)
	_add_tuning_slider(right_box, "steer_angle_scale", "Steering Lock", 0.80, 1.25, 0.05)
	_add_tuning_slider(right_box, "brake_bias_front", "Brake Bias", 0.48, 0.76, 0.02)
	_add_tuning_slider(right_box, "aero_wing_scale", "Aero Angle", 0.50, 1.50, 0.05)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	var reset_btn: Button = Button.new()
	reset_btn.text = "Reset Stock"
	reset_btn.custom_minimum_size = Vector2(110.0, 38.0)
	reset_btn.add_theme_stylebox_override("normal", _make_button_style(Color(0.16, 0.19, 0.25), Color(0.32, 0.38, 0.46), 6))
	reset_btn.pressed.connect(reset_tuning_to_stock)
	btn_row.add_child(reset_btn)

	var save_btn: Button = Button.new()
	save_btn.text = "Save Setup"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.custom_minimum_size = Vector2(160.0, 38.0)
	save_btn.add_theme_stylebox_override("normal", _make_button_style(Color(0.10, 0.42, 0.58), ACCENT_CYAN, 6))
	save_btn.pressed.connect(func() -> void:
		save_current_setup()
		status_label.text = "Setup saved."
	)
	btn_row.add_child(save_btn)
	right_box.add_child(btn_row)
	root.add_child(_right_panel)


func _apply_responsive_layout() -> void:
	if _ui_root == null or _left_panel == null or _right_panel == null or _center_dock == null:
		return
	var vw: float = _ui_root.size.x if _ui_root.size.x > 0.0 else get_viewport().get_visible_rect().size.x
	var margin_x: float = 12.0 if vw < 1000.0 else 20.0
	var gap: float = 10.0 if vw < 1000.0 else 16.0
	var left_w: float = clampf(vw * 0.23, 190.0, 310.0)
	var right_w: float = clampf(vw * 0.27, 240.0, 366.0)
	_left_panel.offset_left = margin_x
	_left_panel.offset_right = margin_x + left_w
	_right_panel.offset_right = -margin_x
	_right_panel.offset_left = -(margin_x + right_w)
	_center_dock.offset_left = margin_x + left_w + gap
	_center_dock.offset_right = -(margin_x + right_w + gap)


func _add_stat_bar(parent: GridContainer, key: String, title_txt: String, col: Color, max_v: float) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	var lbl: Label = Label.new()
	lbl.text = title_txt
	lbl.custom_minimum_size = Vector2(54.0, 14.0)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.82))
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = max_v
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(80.0, 10.0)
	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.14, 0.17, 0.22)
	bg_sb.set_corner_radius_all(4)
	var fg_sb: StyleBoxFlat = StyleBoxFlat.new()
	fg_sb.bg_color = col
	fg_sb.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg_sb)
	bar.add_theme_stylebox_override("fill", fg_sb)
	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(46.0, 14.0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 10)
	row.add_child(lbl)
	row.add_child(bar)
	row.add_child(val_lbl)
	parent.add_child(row)
	_stat_bars[key] = bar
	_stat_values[key] = val_lbl


func _add_tuning_slider(parent: VBoxContainer, prop: String, label_txt: String, min_v: float, max_v: float, step_v: float) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var lbl: Label = Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(114.0, 22.0)
	lbl.add_theme_font_size_override("font_size", 12)
	var sl: HSlider = HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(120.0, 22.0)
	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(44.0, 22.0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 12)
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
	current_tuning.lsd_lock_ratio = stock.lsd_lock_ratio
	current_tuning.steer_angle_scale = stock.steer_angle_scale
	current_tuning.tyre_compound = stock.tyre_compound
	current_tuning.brake_bias_front = stock.brake_bias_front
	current_tuning.aero_wing_scale = stock.aero_wing_scale
	current_tuning.rear_wing_installed = stock.rear_wing_installed
	current_tuning.mudflaps_installed = stock.mudflaps_installed
	current_tuning.wheel_rim_color = stock.wheel_rim_color
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(selected_vehicle_id)
	_sync_ui_from_state(entry, entry["config"] as VehicleConfig)
	_refresh_rig_visuals()
	status_label.text = "Mechanical tuning reset to stock."


func select_vehicle_preview(vehicle_id: StringName) -> void:
	selected_vehicle_id = vehicle_id
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(vehicle_id)
	var cfg: VehicleConfig = entry["config"] as VehicleConfig

	var key: String = String(vehicle_id)
	current_build_spec = profile.get_build_spec(vehicle_id)
	if profile.vehicle_tunings.has(key) and profile.vehicle_tunings[key] is Dictionary:
		current_tuning = VehicleTuningSetup.from_dict(profile.vehicle_tunings[key] as Dictionary)
	else:
		current_tuning = current_build_spec.to_tuning_setup()
		if entry.has("primary_color") and not profile.vehicle_build_specs.has(key):
			current_tuning.primary_color = entry["primary_color"] as Color
		if entry.has("secondary_color") and not profile.vehicle_build_specs.has(key):
			current_tuning.secondary_color = entry["secondary_color"] as Color
			current_build_spec.paint_hex = current_tuning.primary_color.to_html(false)
			current_build_spec.secondary_hex = current_tuning.secondary_color.to_html(false)

	if preview_rig != null:
		turntable.remove_child(preview_rig)
		preview_rig.free()
	if preview_glb_adapter != null:
		turntable.remove_child(preview_glb_adapter)
		preview_glb_adapter.free()
		preview_glb_adapter = null
	var tuned_cfg: VehicleConfig = current_tuning.apply_to_config(cfg)
	preview_rig = RallyVehicleRig.new(tuned_cfg)
	# Realistic showroom stance (tight wheel-arch fitment instead of fully drooped suspension)
	var preview_comp: float = 0.50 if tuned_cfg.body_style == &"raid_pickup" else 0.72
	var preview_tel: VehicleTelemetry = VehicleTelemetry.new()
	for wi: int in range(4):
		preview_tel.wheel_states[wi].compression = preview_comp
	preview_rig.update_from_telemetry(preview_tel, InputState.new(), null, null, true, 0.016)
	var static_drop: float = tuned_cfg.suspension_rest_length_m - preview_comp * tuned_cfg.suspension_travel_m
	preview_rig.position = Vector3(0.0, tuned_cfg.wheel_radius_m + static_drop, 0.0)
	turntable.add_child(preview_rig)
	if entry.has("external_glb_path"):
		preview_glb_adapter = GlbVehicleAdapter.new()
		preview_glb_adapter.position = Vector3(0.0, 0.06, 0.0)
		var g_ok: bool = preview_glb_adapter.load_glb_vehicle(
			str(entry["external_glb_path"]),
			float(entry.get("glb_scale", 1.0)),
			float(entry.get("glb_yaw_offset_deg", 180.0))
		)
		if g_ok:
			turntable.add_child(preview_glb_adapter)
			preview_rig.visible = false
		else:
			preview_glb_adapter.free()
			preview_glb_adapter = null

	status_label.text = ""
	SaveManager.ensure_free_vehicles_unlocked(profile)
	if selected_vehicle_id in profile.unlocked_vehicles:
		profile.active_vehicle_id = selected_vehicle_id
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
	current_build_spec.livery_id = StringName(current_tuning.livery_name.to_lower().replace(" ", "_"))
	current_build_spec.paint_hex = current_tuning.primary_color.to_html(false)
	current_build_spec.secondary_hex = current_tuning.secondary_color.to_html(false)
	current_build_spec.paint_finish = &"matte" if current_tuning.paint_roughness >= 0.45 else (&"metallic" if current_tuning.paint_metallic >= 0.45 else &"gloss")
	_refresh_rig_visuals()
	_refresh_selector_highlights()
	status_label.text = "Applied livery: %s" % current_tuning.livery_name


func apply_paint_color(label_txt: String, hex_str: String) -> void:
	var clean_hex: String = VehicleBuildSpec.sanitize_hex(hex_str, "c21714")
	current_build_spec.paint_hex = clean_hex
	current_tuning.primary_color = current_build_spec.get_paint_color()
	_refresh_rig_visuals()
	status_label.text = "Paint color: %s" % label_txt


func apply_paint_finish(finish_id: StringName) -> void:
	if not (finish_id in VehicleBuildSpec.VALID_FINISHES):
		return
	current_build_spec.paint_finish = finish_id
	current_tuning.paint_metallic = current_build_spec.get_paint_metallic()
	current_tuning.paint_roughness = current_build_spec.get_paint_roughness()
	_refresh_rig_visuals()
	_refresh_selector_highlights()
	status_label.text = "Paint finish: %s" % String(finish_id).capitalize()


func apply_custom_plate(raw_plate: String) -> void:
	var clean: String = VehicleBuildSpec.sanitize_plate(raw_plate, selected_vehicle_id)
	current_build_spec.plate_text = clean
	var latest: VehicleBuildSpec = profile.get_build_spec(selected_vehicle_id)
	latest.plate_text = clean
	profile.set_build_spec(latest)
	if plate_input != null:
		plate_input.text = clean
	_refresh_rig_visuals()
	status_label.text = "License plate: %s" % clean


func apply_rim_style(style_id: StringName) -> void:
	if not (style_id in VehicleBuildSpec.VALID_RIMS):
		return
	current_build_spec.rim_style = style_id
	if style_id == &"mesh_gold":
		current_build_spec.rim_color_hex = "e0b333"
		current_tuning.wheel_rim_color = current_build_spec.get_rim_color()
	_refresh_rig_visuals()
	_refresh_selector_highlights()
	status_label.text = "Rim style: %s" % String(style_id).replace("_", " ").capitalize()


func apply_caliper_color(label_txt: String, hex_str: String) -> void:
	current_build_spec.caliper_color_hex = VehicleBuildSpec.sanitize_hex(hex_str, "d9211a")
	_refresh_rig_visuals()
	status_label.text = "Caliper finish: %s" % label_txt


func apply_aero_kit(aero_id: StringName) -> void:
	if not (aero_id in VehicleBuildSpec.VALID_AERO):
		return
	current_build_spec.aero_kit = aero_id
	current_tuning.rear_wing_installed = (aero_id != &"clean_street")
	if wing_toggle != null:
		wing_toggle.set_pressed_no_signal(current_tuning.rear_wing_installed)
	_refresh_rig_visuals()
	_refresh_selector_highlights()
	status_label.text = "Aero kit: %s" % String(aero_id).replace("_", " ").capitalize()


func apply_window_tint(val: float) -> void:
	current_build_spec.window_tint = clampf(val, 0.08, 0.65)
	if tint_slider != null:
		tint_slider.set_value_no_signal(current_build_spec.window_tint)
	if tint_value_label != null:
		tint_value_label.text = "%.0f%%" % (current_build_spec.window_tint * 100.0)
	_refresh_rig_visuals()


func apply_wheel_finish(finish_name: String, col: Color) -> void:
	current_tuning.wheel_rim_color = col
	current_build_spec.rim_color_hex = col.to_html(false)
	_refresh_rig_visuals()
	status_label.text = "Wheel finish: %s" % finish_name


func apply_tyre_compound(compound_id: StringName, label_txt: String) -> void:
	current_tuning.tyre_compound = compound_id
	if compound_id in VehicleBuildSpec.VALID_TYRES:
		current_build_spec.tyre_compound = compound_id
	status_label.text = "Tyre compound: %s" % label_txt


func save_current_setup() -> bool:
	SaveManager.ensure_free_vehicles_unlocked(profile)
	var existing_spec: VehicleBuildSpec = profile.get_build_spec(selected_vehicle_id)
	var spec: VehicleBuildSpec = VehicleBuildSpec.from_tuning_setup(selected_vehicle_id, current_tuning)
	spec.paint_finish = current_build_spec.paint_finish
	spec.paint_hex = current_tuning.primary_color.to_html(false)
	spec.secondary_hex = current_tuning.secondary_color.to_html(false)
	spec.rim_color_hex = current_tuning.wheel_rim_color.to_html(false)
	spec.plate_text = existing_spec.plate_text if (existing_spec.plate_text != current_build_spec.plate_text and existing_spec.plate_text != VehicleBuildSpec.generate_plate_for_id(selected_vehicle_id)) else current_build_spec.plate_text
	spec.caliper_color_hex = current_build_spec.caliper_color_hex
	spec.rim_style = current_build_spec.rim_style
	spec.window_tint = current_build_spec.window_tint
	if current_tuning.rear_wing_installed and current_build_spec.aero_kit != &"clean_street":
		spec.aero_kit = current_build_spec.aero_kit
	elif not current_tuning.rear_wing_installed:
		spec.aero_kit = &"clean_street"
	spec.nitrous_level = clampi(current_build_spec.nitrous_level, 0, 3)
	spec.diff_level = clampi(current_build_spec.diff_level, 0, 3)
	current_build_spec = spec
	profile.vehicle_tunings[String(selected_vehicle_id)] = current_tuning.to_dict()
	profile.set_build_spec(spec)
	if selected_vehicle_id in profile.unlocked_vehicles:
		profile.active_vehicle_id = selected_vehicle_id
		StageLaunchConfig.set_player_build_spec(spec)
	return SaveManager.save_profile(profile, save_path)


func buy_upgrade_for_selected(upgrade_key: String) -> Dictionary:
	profile.vehicle_tunings[String(selected_vehicle_id)] = current_tuning.to_dict()
	profile.set_build_spec(current_build_spec)
	var res: Dictionary = CareerManager.purchase_upgrade(profile, selected_vehicle_id, upgrade_key)
	if bool(res["ok"]):
		current_tuning = VehicleTuningSetup.from_dict(profile.vehicle_tunings.get(String(selected_vehicle_id), current_tuning.to_dict()) as Dictionary)
		current_build_spec = profile.get_build_spec(selected_vehicle_id)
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
	car_title_label.text = VehicleRoster.format_vehicle_title(entry)
	car_desc_label.text = str(entry.get("description", ""))
	car_specs_label.text = "%s | %.0f kg | %.0f Nm | %.2f b | ENG:%d TRB:%d N2O:%d SUS:%d BRK:%d DIF:%d" % [
		dt_name, eff.mass_kg, eff.peak_torque_nm, eff.max_boost_bar,
		current_tuning.engine_upgrade_level, current_tuning.turbo_upgrade_level,
		current_build_spec.nitrous_level, current_tuning.suspension_upgrade_level,
		current_tuning.brake_upgrade_level, current_build_spec.diff_level
	]

	if _stat_bars.has("torque"):
		(_stat_bars["torque"] as ProgressBar).value = eff.peak_torque_nm
		(_stat_values["torque"] as Label).text = "%.0f Nm" % eff.peak_torque_nm
	if _stat_bars.has("boost"):
		(_stat_bars["boost"] as ProgressBar).value = eff.max_boost_bar
		(_stat_values["boost"] as Label).text = "%.2f b" % eff.max_boost_bar
	if _stat_bars.has("weight"):
		var agility: float = clampf((1800.0 - eff.mass_kg) / 900.0, 0.1, 1.0)
		(_stat_bars["weight"] as ProgressBar).value = agility
		(_stat_values["weight"] as Label).text = "%.0f kg" % eff.mass_kg
	if _stat_bars.has("aero"):
		(_stat_bars["aero"] as ProgressBar).value = eff.downforce_coefficient
		(_stat_values["aero"] as Label).text = "%.2f" % eff.downforce_coefficient

	var owned: bool = selected_vehicle_id in profile.unlocked_vehicles
	if owned:
		var is_active: bool = (profile.active_vehicle_id == selected_vehicle_id)
		action_button.text = "ACTIVE VEHICLE" if is_active else "SELECT VEHICLE"
		action_button.add_theme_stylebox_override("normal", _make_button_style(
			Color(0.10, 0.42, 0.24) if is_active else Color(0.14, 0.34, 0.52),
			ACCENT_GREEN if is_active else ACCENT_CYAN, 7
		))
	else:
		action_button.text = "BUY FOR %d Cr" % int(entry["cost"])
		action_button.add_theme_stylebox_override("normal", _make_button_style(Color(0.36, 0.24, 0.08), ACCENT_ORANGE, 7))

	for v_key_var: Variant in _roster_buttons.keys():
		var v_key: String = str(v_key_var)
		var rb: Button = _roster_buttons[v_key] as Button
		var v_entry: Dictionary = VehicleRoster.get_vehicle_by_id(StringName(v_key))
		var v_cfg: VehicleConfig = v_entry["config"] as VehicleConfig
		var v_owned: bool = (StringName(v_key) in profile.unlocked_vehicles)
		var v_sel: bool = (v_key == String(selected_vehicle_id))
		var dt_tag: String = "AWD" if v_cfg.drivetrain == VehicleConfig.DrivetrainType.AWD else ("RWD" if v_cfg.drivetrain == VehicleConfig.DrivetrainType.RWD else "FWD")
		var status_tag: String = "OWNED" if v_owned else "%d Cr" % int(v_entry["cost"])
		if v_key == String(profile.active_vehicle_id):
			status_tag = "ACTIVE"
		rb.text = "%s  [%s]\n%s  •  %.0f Nm  •  %s" % [v_cfg.display_name, dt_tag, str(v_entry["class_name"]), v_cfg.peak_torque_nm, status_tag]
		rb.add_theme_stylebox_override("normal", _make_button_style(
			Color(0.16, 0.23, 0.34) if v_sel else Color(0.09, 0.12, 0.16),
			ACCENT_ORANGE if v_sel else (Color(0.24, 0.42, 0.30) if v_owned else Color(0.20, 0.24, 0.30)), 7
		))

	for u_key_var: Variant in _upgrade_buttons.keys():
		var u_key: String = str(u_key_var)
		var meta: Dictionary = _upgrade_buttons[u_key] as Dictionary
		var ub: Button = meta["btn"] as Button
		var u_lbl: String = str(meta["label"])
		var is_spec_only: bool = (u_key == "nitrous_level" or u_key == "diff_level")
		var cur_lv: int = int(current_build_spec.get(u_key)) if is_spec_only else int(current_tuning.get(u_key))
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

	if plate_input != null:
		plate_input.text = current_build_spec.plate_text
	if tint_slider != null:
		tint_slider.set_value_no_signal(current_build_spec.window_tint)
	if tint_value_label != null:
		tint_value_label.text = "%.0f%%" % (current_build_spec.window_tint * 100.0)
	_refresh_selector_highlights()

	wing_toggle.set_pressed_no_signal(current_tuning.rear_wing_installed)
	if mudflaps_toggle != null:
		mudflaps_toggle.set_pressed_no_signal(current_tuning.mudflaps_installed)
	for prop: Variant in _sliders.keys():
		var prop_key: String = str(prop)
		var val: float = float(current_tuning.get(prop_key))
		var sl: HSlider = _sliders[prop] as HSlider
		sl.set_value_no_signal(val)
		if _slider_values.has(prop_key):
			(_slider_values[prop_key] as Label).text = "%.2f" % val


func _refresh_selector_highlights() -> void:
	for k_var: Variant in _finish_buttons.keys():
		var k: String = str(k_var)
		var b: Button = _finish_buttons[k] as Button
		var active: bool = (k == String(current_build_spec.paint_finish))
		b.add_theme_stylebox_override("normal", _make_button_style(
			Color(0.16, 0.34, 0.48) if active else Color(0.10, 0.13, 0.18),
			ACCENT_CYAN if active else Color(0.24, 0.30, 0.38), 5
		))
	for k_var: Variant in _rim_style_buttons.keys():
		var k: String = str(k_var)
		var b: Button = _rim_style_buttons[k] as Button
		var active: bool = (k == String(current_build_spec.rim_style))
		b.add_theme_stylebox_override("normal", _make_button_style(
			Color(0.16, 0.34, 0.48) if active else Color(0.10, 0.13, 0.18),
			ACCENT_CYAN if active else Color(0.24, 0.30, 0.38), 5
		))
	for k_var: Variant in _aero_buttons.keys():
		var k: String = str(k_var)
		var b: Button = _aero_buttons[k] as Button
		var active: bool = (k == String(current_build_spec.aero_kit))
		b.add_theme_stylebox_override("normal", _make_button_style(
			Color(0.32, 0.20, 0.08) if active else Color(0.10, 0.13, 0.18),
			ACCENT_ORANGE if active else Color(0.24, 0.30, 0.38), 5
		))


func _refresh_rig_visuals() -> void:
	var live_spec: VehicleBuildSpec = VehicleBuildSpec.from_tuning_setup(selected_vehicle_id, current_tuning)
	live_spec.paint_finish = current_build_spec.paint_finish
	live_spec.plate_text = current_build_spec.plate_text
	live_spec.rim_style = current_build_spec.rim_style
	live_spec.caliper_color_hex = current_build_spec.caliper_color_hex
	live_spec.window_tint = current_build_spec.window_tint
	live_spec.aero_kit = current_build_spec.aero_kit if current_tuning.rear_wing_installed else &"clean_street"
	live_spec.nitrous_level = current_build_spec.nitrous_level
	live_spec.diff_level = current_build_spec.diff_level
	if preview_rig != null:
		current_tuning.apply_to_rig(preview_rig)
		preview_rig.apply_build_spec(live_spec)
		var cfg: VehicleConfig = preview_rig.config
		var preview_comp: float = 0.50 if cfg.body_style == &"raid_pickup" else 0.72
		var static_drop: float = cfg.suspension_rest_length_m - preview_comp * cfg.suspension_travel_m
		preview_rig.position.y = cfg.wheel_radius_m + static_drop + current_tuning.ride_height_offset_m
	if preview_glb_adapter != null and preview_glb_adapter.is_loaded():
		preview_glb_adapter.apply_build_spec(live_spec)
