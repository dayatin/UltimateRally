class_name PauseSettingsOverlay
extends Control

signal resume_requested
signal restart_requested
signal quit_to_menu_requested
signal quality_tier_selected(tier: RallyEnums.QualityTier)
signal master_volume_changed(linear_volume: float)
signal steer_sensitivity_changed(sensitivity: float)
signal camera_cycle_requested
signal high_contrast_toggled(enabled: bool)

var quality_option: OptionButton
var master_volume_slider: HSlider
var steer_sens_slider: HSlider
var contrast_check: CheckButton


func _init() -> void:
	name = "PauseSettingsOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.68)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(420.0, 380.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.12, 0.94)
	style.border_color = Color(0.86, 0.16, 0.12, 0.9)
	style.border_width_top = 3
	style.border_width_bottom = 1
	style.border_width_left = 1
	style.border_width_right = 1
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "STAGE PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	vb.add_child(title)

	var resume_btn: Button = Button.new()
	resume_btn.text = "RESUME STAGE"
	resume_btn.custom_minimum_size = Vector2(0.0, 42.0)
	resume_btn.pressed.connect(func() -> void: resume_requested.emit())
	vb.add_child(resume_btn)

	var restart_btn: Button = Button.new()
	restart_btn.text = "RESTART STAGE"
	restart_btn.custom_minimum_size = Vector2(0.0, 38.0)
	restart_btn.pressed.connect(func() -> void: restart_requested.emit())
	vb.add_child(restart_btn)

	# Graphics Tier Selector
	var q_row: HBoxContainer = HBoxContainer.new()
	var q_lbl: Label = Label.new()
	q_lbl.text = "Graphics Quality:"
	q_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quality_option = OptionButton.new()
	quality_option.add_item("LOW", int(RallyEnums.QualityTier.LOW))
	quality_option.add_item("MEDIUM", int(RallyEnums.QualityTier.MEDIUM))
	quality_option.add_item("HIGH", int(RallyEnums.QualityTier.HIGH))
	quality_option.add_item("ULTRA", int(RallyEnums.QualityTier.ULTRA))
	quality_option.selected = 2
	quality_option.item_selected.connect(func(idx: int) -> void:
		quality_tier_selected.emit(quality_option.get_item_id(idx) as RallyEnums.QualityTier)
	)
	q_row.add_child(q_lbl)
	q_row.add_child(quality_option)
	vb.add_child(q_row)

	# Master Audio Volume Slider
	var a_row: HBoxContainer = HBoxContainer.new()
	var a_lbl: Label = Label.new()
	a_lbl.text = "Master Volume:"
	a_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master_volume_slider = HSlider.new()
	master_volume_slider.min_value = 0.0
	master_volume_slider.max_value = 1.0
	master_volume_slider.step = 0.05
	master_volume_slider.value = 1.0
	master_volume_slider.custom_minimum_size = Vector2(140.0, 20.0)
	master_volume_slider.value_changed.connect(func(v: float) -> void:
		master_volume_changed.emit(clampf(v, 0.0, 1.0))
	)
	a_row.add_child(a_lbl)
	a_row.add_child(master_volume_slider)
	vb.add_child(a_row)

	# Steering Sensitivity Slider
	var s_row: HBoxContainer = HBoxContainer.new()
	var s_lbl: Label = Label.new()
	s_lbl.text = "Steer Sensitivity:"
	s_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	steer_sens_slider = HSlider.new()
	steer_sens_slider.min_value = 0.5
	steer_sens_slider.max_value = 1.6
	steer_sens_slider.step = 0.05
	steer_sens_slider.value = 1.0
	steer_sens_slider.custom_minimum_size = Vector2(140.0, 20.0)
	steer_sens_slider.value_changed.connect(func(v: float) -> void:
		steer_sensitivity_changed.emit(clampf(v, 0.5, 1.6))
	)
	s_row.add_child(s_lbl)
	s_row.add_child(steer_sens_slider)
	vb.add_child(s_row)

	var cam_btn: Button = Button.new()
	cam_btn.text = "CYCLE CAMERA VIEW (C)"
	cam_btn.pressed.connect(func() -> void: camera_cycle_requested.emit())
	vb.add_child(cam_btn)

	contrast_check = CheckButton.new()
	contrast_check.text = "High-Contrast HUD"
	contrast_check.toggled.connect(func(on: bool) -> void: high_contrast_toggled.emit(on))
	vb.add_child(contrast_check)

	var quit_btn: Button = Button.new()
	quit_btn.text = "QUIT TO MAIN MENU"
	quit_btn.custom_minimum_size = Vector2(0.0, 38.0)
	quit_btn.pressed.connect(func() -> void: quit_to_menu_requested.emit())
	vb.add_child(quit_btn)
