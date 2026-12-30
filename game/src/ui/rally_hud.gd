class_name RallyHud
extends CanvasLayer

var speed_label: Label
var gear_label: Label
var rpm_bar: ProgressBar
var boost_label: Label
var damage_label: Label
var timer_label: Label
var distance_label: Label
var position_label: Label
var sector_label: Label
var camera_label: Label
var top_left_panel: PanelContainer
var pacenote_panel: PanelContainer
var pacenote_label: Label
var countdown_label: Label
var start_lights_panel: PanelContainer
var _start_light_dots: Array[Panel] = []
var drift_combo_label: Label
var finish_overlay: PanelContainer
var finish_title_label: Label
var finish_stats_label: Label

var tachometer: TachometerDial
var minimap: RallyMinimap
var pause_overlay: PauseSettingsOverlay

var high_contrast_mode: bool = false
var hud_scale: float = 1.0
var _last_pacenote_text: String = ""
var _pacenote_pulse_tween: Tween = null


func _init() -> void:
	layer = 10
	_build_layout()


func _build_layout() -> void:
	var root: Control = Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 1. Top-Left Motorsport Telemetry Card (Timer, Distance, Position, Camera)
	var tl_panel: PanelContainer = PanelContainer.new()
	top_left_panel = tl_panel
	tl_panel.position = Vector2(22.0, 18.0)
	tl_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.88, 0.16, 0.12, 0.95), 4, 0))
	var top_left: VBoxContainer = VBoxContainer.new()
	top_left.add_theme_constant_override("separation", 2)
	timer_label = _make_label("00:00.0", 28)
	var meta_row: HBoxContainer = HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 14)
	distance_label = _make_label("0.00 km", 16)
	distance_label.add_theme_color_override("font_color", Color(0.76, 0.82, 0.90))
	position_label = _make_label("POS 1/4", 16)
	position_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.22))
	meta_row.add_child(distance_label)
	meta_row.add_child(position_label)
	camera_label = _make_label("CAM: CHASE", 12)
	camera_label.add_theme_color_override("font_color", Color(0.62, 0.70, 0.78))
	sector_label = _make_label("", 12)
	sector_label.add_theme_color_override("font_color", Color(0.42, 0.92, 0.60))
	sector_label.visible = false
	top_left.add_child(timer_label)
	top_left.add_child(meta_row)
	top_left.add_child(sector_label)
	top_left.add_child(camera_label)
	tl_panel.add_child(top_left)
	root.add_child(tl_panel)

	# 2. Top-Center Co-Driver WRC Pace-Note Card
	pacenote_panel = PanelContainer.new()
	pacenote_panel.anchor_left = 0.5
	pacenote_panel.anchor_right = 0.5
	pacenote_panel.offset_left = -210.0
	pacenote_panel.offset_right = 210.0
	pacenote_panel.offset_top = 18.0
	pacenote_panel.offset_bottom = 78.0
	pacenote_panel.add_theme_stylebox_override("panel", _make_card_style(Color(1.0, 0.72, 0.15, 0.95), 0, 3))
	pacenote_panel.visible = false
	pacenote_label = _make_label("", 24)
	pacenote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pacenote_panel.add_child(pacenote_label)
	root.add_child(pacenote_panel)

	# 3. Center 5-Light FIA Start Gantry, Countdown, Drift Combo & Finish Podium Card (S7.3.1)
	start_lights_panel = PanelContainer.new()
	start_lights_panel.name = "StartLightsGantry"
	start_lights_panel.anchor_left = 0.5
	start_lights_panel.anchor_right = 0.5
	start_lights_panel.anchor_top = 0.16
	start_lights_panel.anchor_bottom = 0.16
	start_lights_panel.offset_left = -132.0
	start_lights_panel.offset_right = 132.0
	start_lights_panel.offset_top = 0.0
	start_lights_panel.offset_bottom = 52.0
	start_lights_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.24, 0.28, 0.34, 0.92), 2, 2))
	var lights_row: HBoxContainer = HBoxContainer.new()
	lights_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lights_row.add_theme_constant_override("separation", 12)
	_start_light_dots.clear()
	for li: int in range(5):
		var dot: Panel = Panel.new()
		dot.name = "StartLight_%d" % li
		dot.custom_minimum_size = Vector2(34.0, 34.0)
		var dot_sb: StyleBoxFlat = StyleBoxFlat.new()
		dot_sb.bg_color = Color(0.14, 0.15, 0.18, 0.95)
		dot_sb.set_corner_radius_all(17)
		dot_sb.border_color = Color(0.32, 0.36, 0.42)
		dot_sb.set_border_width_all(2)
		dot.add_theme_stylebox_override("panel", dot_sb)
		lights_row.add_child(dot)
		_start_light_dots.append(dot)
	start_lights_panel.add_child(lights_row)
	start_lights_panel.visible = false
	root.add_child(start_lights_panel)

	drift_combo_label = _make_label("", 20)
	drift_combo_label.name = "DriftComboBadge"
	drift_combo_label.anchor_left = 0.5
	drift_combo_label.anchor_right = 0.5
	drift_combo_label.anchor_top = 0.24
	drift_combo_label.anchor_bottom = 0.28
	drift_combo_label.offset_left = -160.0
	drift_combo_label.offset_right = 160.0
	drift_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drift_combo_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.18))
	drift_combo_label.visible = false
	root.add_child(drift_combo_label)

	finish_overlay = PanelContainer.new()
	finish_overlay.name = "FinishPodiumCard"
	finish_overlay.anchor_left = 0.5
	finish_overlay.anchor_right = 0.5
	finish_overlay.anchor_top = 0.5
	finish_overlay.anchor_bottom = 0.5
	finish_overlay.offset_left = -220.0
	finish_overlay.offset_right = 220.0
	finish_overlay.offset_top = -105.0
	finish_overlay.offset_bottom = 105.0
	finish_overlay.add_theme_stylebox_override("panel", _make_card_style(Color(1.0, 0.80, 0.22, 0.96), 4, 4))
	var fin_box: VBoxContainer = VBoxContainer.new()
	fin_box.add_theme_constant_override("separation", 10)
	finish_title_label = _make_label("CHECKERED FLAG", 28)
	finish_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_title_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	finish_stats_label = _make_label("", 15)
	finish_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fin_box.add_child(finish_title_label)
	fin_box.add_child(finish_stats_label)
	finish_overlay.add_child(fin_box)
	finish_overlay.visible = false
	root.add_child(finish_overlay)

	countdown_label = _make_label("", 68)
	countdown_label.anchor_left = 0.5
	countdown_label.anchor_right = 0.5
	countdown_label.anchor_top = 0.34
	countdown_label.anchor_bottom = 0.48
	countdown_label.offset_left = -200.0
	countdown_label.offset_right = 200.0
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	countdown_label.add_theme_constant_override("shadow_offset_x", 3)
	countdown_label.add_theme_constant_override("shadow_offset_y", 3)
	root.add_child(countdown_label)

	# 4. Bottom-Left Live Spline Minimap
	minimap = RallyMinimap.new()
	minimap.anchor_left = 0.0
	minimap.anchor_right = 0.0
	minimap.anchor_top = 1.0
	minimap.anchor_bottom = 1.0
	minimap.offset_left = 22.0
	minimap.offset_right = 190.0
	minimap.offset_top = -188.0
	minimap.offset_bottom = -20.0
	root.add_child(minimap)

	# 5. Bottom-Right Custom Arc Tachometer + Digital Cluster
	tachometer = TachometerDial.new()
	tachometer.anchor_left = 1.0
	tachometer.anchor_right = 1.0
	tachometer.anchor_top = 1.0
	tachometer.anchor_bottom = 1.0
	tachometer.offset_left = -238.0
	tachometer.offset_right = -22.0
	tachometer.offset_top = -236.0
	tachometer.offset_bottom = -20.0
	root.add_child(tachometer)

	# Keep hidden backing labels/bar for backward-compatible telemetry inspection & unit tests
	var compat_box: VBoxContainer = VBoxContainer.new()
	compat_box.visible = false
	speed_label = _make_label("0 km/h", 14)
	gear_label = _make_label("GEAR 1", 14)
	rpm_bar = ProgressBar.new()
	rpm_bar.min_value = 0.0
	rpm_bar.max_value = 8200.0
	boost_label = _make_label("BOOST 0.00 bar", 12)
	damage_label = _make_label("CAR 100%", 12)
	compat_box.add_child(speed_label)
	compat_box.add_child(gear_label)
	compat_box.add_child(rpm_bar)
	compat_box.add_child(boost_label)
	compat_box.add_child(damage_label)
	root.add_child(compat_box)

	# 6. Pause & Settings Overlay
	pause_overlay = PauseSettingsOverlay.new()
	root.add_child(pause_overlay)


func apply_accessibility(scale_factor: float, high_contrast: bool) -> void:
	hud_scale = clampf(scale_factor, 0.85, 1.35)
	high_contrast_mode = high_contrast
	var text_col: Color = Color(1.0, 1.0, 0.2) if high_contrast_mode else Color(0.96, 0.97, 0.99)
	for lbl: Label in [speed_label, gear_label, timer_label, distance_label, position_label, sector_label, camera_label, boost_label, damage_label]:
		if lbl != null:
			lbl.add_theme_color_override("font_color", text_col)
	if tachometer != null:
		tachometer.high_contrast = high_contrast_mode
		tachometer.scale = Vector2(hud_scale, hud_scale)
		tachometer.queue_redraw()
	if minimap != null:
		minimap.scale = Vector2(hud_scale, hud_scale)


func apply_responsive_layout(viewport_size: Vector2) -> void:
	var w: float = maxf(viewport_size.x, 640.0)
	var h: float = maxf(viewport_size.y, 360.0)
	# Keep generous horizontal safe margin on ultra-wide phones (aspect > 2.0)
	var aspect: float = w / h
	var edge_x: float = 48.0 if aspect > 2.0 else 22.0
	var edge_y: float = 18.0
	var map_sz: float = clampf(h * 0.23, 128.0, 188.0)
	var tacho_sz: float = clampf(h * 0.30, 168.0, 236.0)

	if top_left_panel != null:
		top_left_panel.position = Vector2(edge_x, edge_y)
	var is_touch: bool = TouchControlsOverlay.is_mobile_or_touch()
	if minimap != null:
		if is_touch:
			# Place minimap cleanly under the top-left timer card (zero overlap with steering pads)
			var m_sz: float = clampf(h * 0.19, 118.0, 146.0)
			minimap.anchor_top = 0.0
			minimap.anchor_bottom = 0.0
			minimap.offset_left = edge_x
			minimap.offset_right = edge_x + m_sz
			minimap.offset_top = 114.0
			minimap.offset_bottom = 114.0 + m_sz
			minimap.pivot_offset = Vector2.ZERO
		else:
			minimap.anchor_top = 1.0
			minimap.anchor_bottom = 1.0
			minimap.offset_left = edge_x
			minimap.offset_right = edge_x + map_sz
			minimap.offset_top = -(edge_y + map_sz)
			minimap.offset_bottom = -edge_y
			minimap.pivot_offset = Vector2(0.0, map_sz)
	if tachometer != null:
		if is_touch:
			# Place tachometer cleanly under top-right utility pills (zero overlap with GAS/BRAKE/HB)
			var t_sz: float = clampf(h * 0.22, 134.0, 168.0)
			tachometer.anchor_top = 0.0
			tachometer.anchor_bottom = 0.0
			tachometer.offset_left = -(edge_x + t_sz)
			tachometer.offset_right = -edge_x
			tachometer.offset_top = 64.0
			tachometer.offset_bottom = 64.0 + t_sz
			tachometer.pivot_offset = Vector2(t_sz, 0.0)
		else:
			tachometer.anchor_top = 1.0
			tachometer.anchor_bottom = 1.0
			tachometer.offset_left = -(edge_x + tacho_sz)
			tachometer.offset_right = -edge_x
			tachometer.offset_top = -(edge_y + tacho_sz)
			tachometer.offset_bottom = -edge_y
			tachometer.pivot_offset = Vector2(tacho_sz, tacho_sz)
	if pacenote_panel != null:
		var half_pn: float = clampf(w * 0.17, 160.0, 240.0)
		pacenote_panel.offset_left = -half_pn
		pacenote_panel.offset_right = half_pn


func set_camera_mode_name(mode_name: String) -> void:
	if camera_label != null:
		camera_label.text = "CAM: %s  [C]" % mode_name


func update_minimap(
	spline: RoadSplineGenerator,
	current_dist_m: float,
	car_pos: Vector3,
	car_fwd: Vector3,
	opponent_positions: Array[Vector3] = []
) -> void:
	if minimap != null:
		minimap.update_track(spline, current_dist_m, car_pos, car_fwd, opponent_positions)


func update_telemetry(
	telemetry: VehicleTelemetry,
	race_ctrl: RaceModeController,
	damage_state: DamageState,
	position_rank: int = 1,
	total_racers: int = 1,
	gap_to_leader_s: float = 0.0
) -> void:
	var kmh: int = 0
	var gear: int = 1
	var rpm: float = 1000.0
	var boost: float = 0.0
	var hp_pct: int = 100

	if telemetry != null:
		kmh = int(round(telemetry.speed_mps * 3.6))
		gear = telemetry.gear
		rpm = telemetry.rpm
		boost = telemetry.boost_bar
		speed_label.text = "%d km/h" % kmh
		gear_label.text = "GEAR R" if gear < 0 else ("GEAR N" if gear == 0 else "GEAR %d" % gear)
		rpm_bar.value = rpm
		boost_label.text = "BOOST %.2f bar" % boost

	if damage_state != null:
		hp_pct = int(round(damage_state.overall_integrity() * 100.0))
		damage_label.text = "CAR %d%%" % hp_pct

	if tachometer != null:
		var abs_on: bool = telemetry != null and telemetry.speed_mps > 5.0 and telemetry.wheel_states[0].slip_ratio < -0.25
		var tc_on: bool = telemetry != null and telemetry.rpm > 3500.0 and telemetry.wheel_states[2].slip_ratio > 0.45
		tachometer.set_values(rpm, kmh, gear, boost, hp_pct, high_contrast_mode, abs_on, tc_on)

	if race_ctrl != null:
		var disp_t: float = race_ctrl.endless_timer_s if race_ctrl.mode == RaceModeController.RaceMode.ENDLESS_HORIZON else race_ctrl.get_effective_time_s()
		var mins: int = int(disp_t / 60.0)
		var secs: float = fmod(disp_t, 60.0)
		var pen_suffix: String = " (+%.1fs)" % race_ctrl.penalty_time_s if race_ctrl.penalty_time_s > 0.05 else ""
		timer_label.text = "%02d:%04.1f%s" % [mins, secs, pen_suffix]
		if race_ctrl.circuit_length_m > 0.0:
			var lap_str: String = "LAP %d/%d" % [race_ctrl.current_lap, race_ctrl.target_laps] if race_ctrl.target_laps > 0 else "LAP %d" % race_ctrl.current_lap
			distance_label.text = "%s • %.2f km" % [lap_str, race_ctrl.current_distance_m / 1000.0]
		else:
			distance_label.text = "%.2f km" % (race_ctrl.current_distance_m / 1000.0)

		if race_ctrl.mode == RaceModeController.RaceMode.FREE_ROAM:
			position_label.text = "FREE ROAM"
		elif race_ctrl.mode == RaceModeController.RaceMode.DRIFT_ATTACK:
			position_label.text = "DRIFT %d (x%.1f)" % [int(round(race_ctrl.drift_score)), race_ctrl.drift_combo_multiplier]
		elif race_ctrl.mode == RaceModeController.RaceMode.HILL_CLIMB:
			position_label.text = "CLIMB +%.0fm" % race_ctrl.elevation_gain_m
		else:
			var gap_txt: String = ("  +%.1fs" % gap_to_leader_s) if (position_rank > 1 and gap_to_leader_s > 0.05) else ""
			position_label.text = "POS %d/%d%s" % [position_rank, maxi(total_racers, 1), gap_txt]

		if sector_label != null:
			if race_ctrl.checkpoints_cleared > 0 and not race_ctrl.sector_splits_s.is_empty():
				var last_split: float = race_ctrl.sector_splits_s[race_ctrl.sector_splits_s.size() - 1]
				var delta_txt: String = ""
				var s_col: Color = Color(0.42, 0.92, 0.60)
				if race_ctrl.last_sector_delta_valid:
					delta_txt = " (%+.2fs)" % race_ctrl.last_sector_delta_s
					s_col = Color(0.32, 0.96, 0.56) if race_ctrl.last_sector_delta_s <= 0.0 else Color(1.0, 0.34, 0.28)
				sector_label.text = "CP %d · %02d:%04.1f%s" % [race_ctrl.checkpoints_cleared, int(last_split / 60.0), fmod(last_split, 60.0), delta_txt]
				sector_label.add_theme_color_override("font_color", s_col)
				sector_label.visible = true
			else:
				sector_label.visible = false

		if drift_combo_label != null:
			if race_ctrl.drift_combo_multiplier > 1.05 and race_ctrl.state == RallyEnums.RaceState.RACING:
				drift_combo_label.text = "DRIFT  ×%.1f  (%d)" % [race_ctrl.drift_combo_multiplier, int(round(race_ctrl.drift_score))]
				drift_combo_label.visible = true
			else:
				drift_combo_label.visible = false

		if start_lights_panel != null:
			var is_cd: bool = race_ctrl.state == RallyEnums.RaceState.COUNTDOWN
			start_lights_panel.visible = is_cd
			if is_cd:
				var lit_count: int = race_ctrl.get_start_lights_lit()
				for li: int in range(_start_light_dots.size()):
					var sb: StyleBoxFlat = _start_light_dots[li].get_theme_stylebox("panel") as StyleBoxFlat
					if sb != null:
						sb.bg_color = Color(0.96, 0.14, 0.12) if li < lit_count else Color(0.14, 0.15, 0.18, 0.95)

		if race_ctrl.state == RallyEnums.RaceState.COUNTDOWN:
			countdown_label.text = str(int(ceil(race_ctrl.countdown_remaining_s)))
		elif race_ctrl.state == RallyEnums.RaceState.FINISHED:
			countdown_label.text = "FINISH!"
		elif race_ctrl.state == RallyEnums.RaceState.PAUSED:
			countdown_label.text = ""
		else:
			countdown_label.text = ""


func show_podium_breakdown(breakdown: Dictionary) -> void:
	if finish_overlay == null:
		return
	finish_title_label.text = str(breakdown.get("title", "CHECKERED FLAG"))
	var t_s: float = float(breakdown.get("total_time_s", 0.0))
	var pen_s: float = float(breakdown.get("penalty_time_s", 0.0))
	var best_l: float = float(breakdown.get("best_lap_time_s", 0.0))
	var best_str: String = ("%02d:%04.1f" % [int(best_l / 60.0), fmod(best_l, 60.0)]) if best_l > 0.0 else "--:--.-"
	finish_stats_label.text = "POS %d/%d  •  %s\nTIME %02d:%04.1f  (PEN +%.1fs)  •  BEST LAP %s\nDRIFT %d (×%.1f)  •  CLEAN +%d Cr  •  TOTAL +%d Cr" % [
		int(breakdown.get("position_rank", 1)),
		int(breakdown.get("total_racers", 1)),
		str(breakdown.get("medal", "")),
		int(t_s / 60.0), fmod(t_s, 60.0), pen_s, best_str,
		int(breakdown.get("drift_score", 0)),
		float(breakdown.get("best_drift_combo", 1.0)),
		int(breakdown.get("clean_bonus_cr", 0)),
		int(breakdown.get("credits_earned", 0)),
	]
	finish_overlay.visible = true


func show_pace_note(text: String, event: PaceNoteEvent = null) -> void:
	if text.is_empty():
		pacenote_panel.visible = false
		_last_pacenote_text = ""
		return
	pacenote_panel.visible = true
	pacenote_label.text = text
	var sev: int = event.severity if event != null else 6
	var col: Color = Color(1.0, 0.25, 0.20) if sev <= 2 else (Color(1.0, 0.74, 0.15) if sev <= 4 else Color(0.42, 0.94, 0.52))
	pacenote_label.add_theme_color_override("font_color", col)
	pacenote_panel.add_theme_stylebox_override("panel", _make_card_style(col, 0, 4))
	# S7.3.2: Animated co-driver pace-note pop when a new call arrives
	if text != _last_pacenote_text:
		_last_pacenote_text = text
		if pacenote_panel.is_inside_tree():
			pacenote_panel.pivot_offset = pacenote_panel.size * 0.5
			pacenote_panel.scale = Vector2(1.12, 1.12) if sev <= 3 else Vector2(1.06, 1.06)
			if _pacenote_pulse_tween != null and _pacenote_pulse_tween.is_valid():
				_pacenote_pulse_tween.kill()
			_pacenote_pulse_tween = pacenote_panel.create_tween()
			_pacenote_pulse_tween.tween_property(pacenote_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _make_card_style(accent: Color, left_w: int, top_w: int) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.06, 0.09, 0.78)
	s.border_color = accent
	s.border_width_left = left_w
	s.border_width_top = top_w
	s.corner_radius_top_left = 6
	s.corner_radius_top_right = 6
	s.corner_radius_bottom_left = 6
	s.corner_radius_bottom_right = 6
	s.content_margin_left = 14.0
	s.content_margin_right = 14.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	return s


static func _make_label(txt: String, font_size: int) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", font_size)
	return l
