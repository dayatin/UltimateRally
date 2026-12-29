extends Control

var profile: SaveProfileData
var header_label: Label
var vehicle_picker: OptionButton
var event_buttons: Array[Button] = []
var _margin: MarginContainer
var _title_label: Label
var _grid: GridContainer
var _back_btn: Button
var _banner_slots: Array[PanelContainer] = []


func _ready() -> void:
	var loaded: Dictionary = SaveManager.load_profile()
	profile = loaded["profile"] as SaveProfileData
	_build_career_ui()
	resized.connect(_apply_responsive_layout)
	call_deferred("_apply_responsive_layout")


func _apply_responsive_layout() -> void:
	if _grid == null or _margin == null:
		return
	var vw: float = size.x if size.x > 0.0 else get_viewport_rect().size.x
	var compact: bool = vw < 1100.0
	var pad_x: int = 18 if compact else 32
	var pad_y: int = 16 if compact else 24
	_margin.add_theme_constant_override("margin_left", pad_x)
	_margin.add_theme_constant_override("margin_right", pad_x)
	_margin.add_theme_constant_override("margin_top", pad_y)
	_margin.add_theme_constant_override("margin_bottom", pad_y)

	_grid.columns = 2 if vw >= 1020.0 else 1
	var avail_w: float = maxf(320.0, vw - float(pad_x * 2))
	var card_w: float = (avail_w - 16.0) * 0.5 if _grid.columns == 2 else avail_w
	var banner_w: float = clampf(card_w * 0.34, 120.0, 210.0)
	var card_h: float = 176.0 if vw >= 1020.0 else 160.0
	for slot: PanelContainer in _banner_slots:
		slot.custom_minimum_size = Vector2(banner_w, card_h)

	if _title_label != null:
		_title_label.add_theme_font_size_override("font_size", 22 if compact else 28)
	if vehicle_picker != null:
		vehicle_picker.custom_minimum_size = Vector2(150.0 if compact else 210.0, 38.0)
	if _back_btn != null:
		_back_btn.custom_minimum_size = Vector2(116.0 if compact else 148.0, 38.0)


func _build_career_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.08, 0.11)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.add_theme_constant_override("margin_left", 32)
	_margin.add_theme_constant_override("margin_top", 24)
	_margin.add_theme_constant_override("margin_right", 32)
	_margin.add_theme_constant_override("margin_bottom", 24)
	add_child(_margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	_margin.add_child(vb)

	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_theme_constant_override("separation", 10)
	_title_label = Label.new()
	_title_label.text = "CAREER CHAMPIONSHIP"
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.clip_text = true
	top_bar.add_child(_title_label)

	var car_lbl: Label = Label.new()
	car_lbl.text = "CAR:"
	car_lbl.add_theme_font_size_override("font_size", 14)
	car_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
	car_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(car_lbl)

	vehicle_picker = OptionButton.new()
	vehicle_picker.name = "CareerVehiclePicker"
	vehicle_picker.custom_minimum_size = Vector2(210.0, 38.0)
	vehicle_picker.clip_text = true
	vehicle_picker.fit_to_longest_item = false
	var roster: Array[Dictionary] = VehicleRoster.get_all_vehicles()
	var active_idx: int = 0
	for i: int in range(roster.size()):
		var entry: Dictionary = roster[i]
		var vid: StringName = entry["id"] as StringName
		var cfg: VehicleConfig = entry["config"] as VehicleConfig
		var owned: bool = vid in profile.unlocked_vehicles
		var tag: String = "OWNED" if owned else "LOCKED"
		vehicle_picker.add_item("%s (%s)" % [cfg.display_name, tag], i)
		vehicle_picker.set_item_metadata(i, vid)
		vehicle_picker.set_item_disabled(i, not owned)
		if vid == profile.active_vehicle_id:
			active_idx = i
	vehicle_picker.select(active_idx)
	vehicle_picker.item_selected.connect(func(idx: int) -> void:
		var chosen_id: StringName = vehicle_picker.get_item_metadata(idx) as StringName
		if chosen_id in profile.unlocked_vehicles:
			profile.active_vehicle_id = chosen_id
			SaveManager.save_profile(profile)
	)
	top_bar.add_child(vehicle_picker)

	_back_btn = Button.new()
	_back_btn.text = "BACK TO MENU"
	_back_btn.custom_minimum_size = Vector2(148.0, 38.0)
	_back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn"))
	top_bar.add_child(_back_btn)
	vb.add_child(top_bar)

	var events: Array[Dictionary] = CareerManager.get_championship_events()
	var summary: Dictionary = CareerManager.get_championship_summary(profile)
	header_label = Label.new()
	header_label.text = "DRIVER: %s  |  CREDITS: %d Cr  |  POINTS: %d/%d  |  G:%d S:%d B:%d  |  EVENTS: %d/%d (%.0f%%)" % [
		profile.player_name,
		profile.credits,
		int(summary["championship_points"]),
		int(summary["max_points"]),
		int(summary["gold_medals"]),
		int(summary["silver_medals"]),
		int(summary["bronze_medals"]),
		int(summary["completed_events"]),
		int(summary["total_events"]),
		float(summary["completion_pct"]),
	]
	header_label.add_theme_font_size_override("font_size", 14)
	header_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	header_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(header_label)

	var season_bar: ProgressBar = ProgressBar.new()
	season_bar.name = "SeasonProgressBar"
	season_bar.min_value = 0.0
	season_bar.max_value = 100.0
	season_bar.value = float(summary["completion_pct"])
	season_bar.show_percentage = false
	season_bar.custom_minimum_size = Vector2(0.0, 8.0)
	var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.14, 0.17, 0.22, 1.0)
	bar_bg.corner_radius_top_left = 4
	bar_bg.corner_radius_top_right = 4
	bar_bg.corner_radius_bottom_left = 4
	bar_bg.corner_radius_bottom_right = 4
	var bar_fill: StyleBoxFlat = StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.88, 0.20, 0.14, 1.0)
	bar_fill.corner_radius_top_left = 4
	bar_fill.corner_radius_top_right = 4
	bar_fill.corner_radius_bottom_left = 4
	bar_fill.corner_radius_bottom_right = 4
	season_bar.add_theme_stylebox_override("background", bar_bg)
	season_bar.add_theme_stylebox_override("fill", bar_fill)
	vb.add_child(season_bar)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)

	event_buttons.clear()
	_banner_slots.clear()
	for ev: Dictionary in events:
		_grid.add_child(_build_event_card(ev))


func _build_event_card(ev: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0.0, 176.0)
	card.clip_contents = true
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.11, 0.15, 0.96)
	st.border_color = Color(0.86, 0.18, 0.14, 0.88)
	st.border_width_left = 4
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_left = 8
	st.corner_radius_bottom_right = 8
	st.content_margin_left = 0.0
	st.content_margin_right = 0.0
	st.content_margin_top = 0.0
	st.content_margin_bottom = 0.0
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
	st.shadow_size = 6
	card.add_theme_stylebox_override("panel", st)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 0)
	card.add_child(hbox)

	# Left preview banner displaying real captured track preview PNG
	var banner_slot: PanelContainer = PanelContainer.new()
	banner_slot.name = "PreviewBanner"
	banner_slot.custom_minimum_size = Vector2(180.0, 176.0)
	banner_slot.clip_contents = true
	_banner_slots.append(banner_slot)
	var bst: StyleBoxFlat = StyleBoxFlat.new()
	bst.bg_color = Color(0.05, 0.07, 0.10, 1.0)
	bst.corner_radius_top_left = 6
	bst.corner_radius_bottom_left = 6
	bst.content_margin_left = 0.0
	bst.content_margin_right = 0.0
	bst.content_margin_top = 0.0
	bst.content_margin_bottom = 0.0
	banner_slot.add_theme_stylebox_override("panel", bst)
	var preview_path: String = str(ev.get("preview_path", ""))
	if not preview_path.is_empty() and ResourceLoader.exists(preview_path):
		var preview_tex: Texture2D = load(preview_path) as Texture2D
		if preview_tex != null:
			var tex_rect: TextureRect = TextureRect.new()
			tex_rect.name = "PreviewTexture"
			tex_rect.texture = preview_tex
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
			banner_slot.add_child(tex_rect)
	hbox.add_child(banner_slot)

	# Right structured content column
	var content_margin: MarginContainer = MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 14)
	content_margin.add_theme_constant_override("margin_right", 14)
	content_margin.add_theme_constant_override("margin_top", 12)
	content_margin.add_theme_constant_override("margin_bottom", 12)
	hbox.add_child(content_margin)

	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	content_margin.add_child(box)

	var ev_id: String = String(ev["id"])
	var tier_row: HBoxContainer = HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 8)
	var tier_lbl: Label = Label.new()
	tier_lbl.text = "ROUND %d  •  %.1f KM" % [int(ev["tier"]), float(ev["length_m"]) / 1000.0]
	tier_lbl.add_theme_font_size_override("font_size", 12)
	tier_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.22))
	tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_row.add_child(tier_lbl)

	var diff_badge: Label = Label.new()
	diff_badge.text = str(ev.get("difficulty_label", "Clubman")).to_upper()
	diff_badge.add_theme_font_size_override("font_size", 11)
	diff_badge.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	tier_row.add_child(diff_badge)
	box.add_child(tier_row)

	var name_lbl: Label = Label.new()
	name_lbl.text = str(ev["name"])
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name_lbl)

	var rec_vid: StringName = ev.get("recommended_vehicle_id", &"rally_fwd_junior") as StringName
	var rec_entry: Dictionary = VehicleRoster.get_vehicle_by_id(rec_vid)
	var rec_name: String = (rec_entry["config"] as VehicleConfig).display_name if rec_entry.has("config") else "Rally Car"
	var meta_lbl: Label = Label.new()
	meta_lbl.text = "%s  •  %s  •  Rec: %s" % [str(ev.get("surface_label", "Gravel")), str(ev.get("weather_label", "Clear")), rec_name]
	meta_lbl.add_theme_font_size_override("font_size", 12)
	meta_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(meta_lbl)

	var best_t: float = float(profile.stage_best_times_s.get(ev_id, 0.0))
	var best_time_txt: String = "--:--.--"
	if best_t > 0.0:
		var mins: int = int(best_t / 60.0)
		var secs: float = best_t - float(mins) * 60.0
		best_time_txt = "%02d:%05.2f" % [mins, secs]
	var time_lbl: Label = Label.new()
	time_lbl.text = "Best Time: %s" % best_time_txt
	time_lbl.add_theme_font_size_override("font_size", 12)
	time_lbl.add_theme_color_override("font_color", Color(0.60, 0.70, 0.80))
	box.add_child(time_lbl)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var rewards: Dictionary = ev["rewards"] as Dictionary
	var best_pos: int = int(profile.career_events_completed.get(ev_id, 0))
	var medal_txt: String = "OPEN"
	var medal_col: Color = Color(0.80, 0.86, 0.92)
	if best_pos == 1:
		medal_txt = "GOLD (P1)"
		medal_col = Color(1.0, 0.84, 0.20)
	elif best_pos == 2:
		medal_txt = "SILVER (P2)"
		medal_col = Color(0.82, 0.86, 0.92)
	elif best_pos == 3:
		medal_txt = "BRONZE (P3)"
		medal_col = Color(0.86, 0.56, 0.32)
	elif best_pos > 3:
		medal_txt = "BEST: P%d" % best_pos
	var foot_row: HBoxContainer = HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 8)
	var info_lbl: Label = Label.new()
	info_lbl.text = "1st: %d Cr  |  %s" % [int(rewards.get(1, 5000)), medal_txt]
	info_lbl.add_theme_font_size_override("font_size", 12)
	info_lbl.add_theme_color_override("font_color", medal_col)
	info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot_row.add_child(info_lbl)

	var launch_btn: Button = Button.new()
	launch_btn.name = "Launch_" + ev_id
	launch_btn.text = "START STAGE"
	launch_btn.custom_minimum_size = Vector2(126.0, 36.0)
	launch_btn.pressed.connect(func() -> void:
		StageLaunchConfig.configure_career_event(ev)
		get_tree().change_scene_to_file("res://scenes/rally_stage/rally_stage.tscn")
	)
	foot_row.add_child(launch_btn)
	box.add_child(foot_row)
	event_buttons.append(launch_btn)
	return card
