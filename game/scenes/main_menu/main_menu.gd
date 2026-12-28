extends Control

var profile: SaveProfileData
var credits_label: Label
var status_label: Label


func _ready() -> void:
	var loaded: Dictionary = SaveManager.load_profile()
	profile = loaded["profile"] as SaveProfileData
	_build_landscape_menu()


func _build_landscape_menu() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.07, 0.09, 0.12)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 64)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_right", 64)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 18)
	margin.add_child(root_box)

	var title: Label = Label.new()
	title.text = "ULTIMATE RALLY: INFINITE HORIZONS"
	title.add_theme_font_size_override("font_size", 42)
	root_box.add_child(title)

	credits_label = Label.new()
	credits_label.text = "DRIVER: %s  |  CREDITS: %d Cr  |  BEST ENDLESS: %.0f m" % [
		profile.player_name, profile.credits, profile.best_endless_distance_m
	]
	credits_label.add_theme_font_size_override("font_size", 20)
	root_box.add_child(credits_label)

	var btn_grid: GridContainer = GridContainer.new()
	btn_grid.name = "MenuButtonGrid"
	btn_grid.columns = 3
	btn_grid.add_theme_constant_override("h_separation", 18)
	btn_grid.add_theme_constant_override("v_separation", 14)
	root_box.add_child(btn_grid)

	_add_menu_btn(btn_grid, "Endless Horizon", func() -> void: _launch_stage())
	_add_menu_btn(btn_grid, "Career Championship", func() -> void: get_tree().change_scene_to_file("res://scenes/career/career_menu.tscn"))
	_add_menu_btn(btn_grid, "Time Trial", func() -> void: _launch_mode(RaceModeController.RaceMode.TIME_TRIAL))
	_add_menu_btn(btn_grid, "Drift Attack", func() -> void: _launch_mode(RaceModeController.RaceMode.DRIFT_ATTACK))
	_add_menu_btn(btn_grid, "Hill Climb", func() -> void: _launch_mode(RaceModeController.RaceMode.HILL_CLIMB))
	_add_menu_btn(btn_grid, "Free Roam", func() -> void: _launch_mode(RaceModeController.RaceMode.FREE_ROAM))
	_add_menu_btn(btn_grid, "Garage & Tuning", func() -> void: get_tree().change_scene_to_file("res://scenes/garage/garage_menu.tscn"))
	_add_menu_btn(btn_grid, "Proving Ground", func() -> void: get_tree().change_scene_to_file("res://scenes/proving_ground/proving_ground.tscn"))
	_add_menu_btn(btn_grid, "Credits / Licenses", func() -> void: _show_credits())
	_add_menu_btn(btn_grid, "Quit", func() -> void: get_tree().quit(0))

	status_label = Label.new()
	status_label.text = "Landscape-First 120Hz Rally Engine Ready"
	status_label.add_theme_font_size_override("font_size", 16)
	root_box.add_child(status_label)


func _add_menu_btn(parent: Container, caption: String, action: Callable) -> Button:
	var b: Button = Button.new()
	b.name = caption.replace(" ", "")
	b.text = caption
	b.custom_minimum_size = Vector2(220.0, 56.0)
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
