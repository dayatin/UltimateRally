class_name TouchControlsOverlay
extends CanvasLayer

signal pause_requested()
signal camera_cycle_requested()
signal reset_requested()

var steer_left_pressed: bool = false
var steer_right_pressed: bool = false
var throttle_pressed: bool = false
var brake_pressed: bool = false
var handbrake_pressed: bool = false
var controls_opacity: float = 0.34

var _root: Control
var _buttons: Array[Button] = []
var _active_touches: Dictionary = {} # finger_index -> zone ("left", "right", "gas")


func _init() -> void:
	layer = 15
	_build_touch_zones()
	visible = is_mobile_or_touch()


static func is_mobile_or_touch() -> bool:
	return (
		OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
		or DisplayServer.is_touchscreen_available()
	)


func set_controls_opacity(alpha: float) -> void:
	controls_opacity = clampf(alpha, 0.15, 0.95)
	if _root != null:
		_root.modulate = Color(1.0, 1.0, 1.0, controls_opacity)


func _build_touch_zones() -> void:
	_root = Control.new()
	_root.name = "TouchRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate = Color(1.0, 1.0, 1.0, controls_opacity)
	add_child(_root)

	# Full-screen intuitive invisible multi-touch hints (zero road/car obstruction!):
	#   Left third  -> Steer Left
	#   Center      -> Accelerate (Throttle)
	#   Right third -> Steer Right
	_make_hint_zone("◀", 0.0, 0.30, 0.45, 1.0, Color(0.55, 0.80, 1.0, 0.20))
	_make_hint_zone("GAS", 0.30, 0.70, 0.68, 1.0, Color(0.32, 0.94, 0.56, 0.22))
	_make_hint_zone("▶", 0.70, 1.0, 0.45, 1.0, Color(0.55, 0.80, 1.0, 0.20))

	# Compact corner Brake & Handbrake pills (tucked out of sightlines)
	var btn_brk: Button = _make_touch_btn("BRK", Vector2(18.0, -76.0), Vector2(88.0, 56.0), false, false, Color(0.56, 0.12, 0.12, 0.82), Color(1.0, 0.42, 0.36, 0.90), 16)
	btn_brk.button_down.connect(func() -> void: brake_pressed = true; _push_to_input())
	btn_brk.button_up.connect(func() -> void: brake_pressed = false; _push_to_input())

	var btn_hb: Button = _make_touch_btn("HB", Vector2(-106.0, -76.0), Vector2(88.0, 56.0), true, false, Color(0.58, 0.36, 0.08, 0.82), Color(1.0, 0.76, 0.28, 0.90), 16)
	btn_hb.button_down.connect(func() -> void: handbrake_pressed = true; _push_to_input())
	btn_hb.button_up.connect(func() -> void: handbrake_pressed = false; _push_to_input())

	# Sleek Top-Right Utility Pills
	var btn_pause: Button = _make_touch_btn("II", Vector2(-68.0, 14.0), Vector2(50.0, 38.0), true, true, Color(0.06, 0.09, 0.14, 0.84), Color(0.62, 0.72, 0.84, 0.90), 16)
	btn_pause.pressed.connect(func() -> void: pause_requested.emit())

	var btn_cam: Button = _make_touch_btn("CAM", Vector2(-138.0, 14.0), Vector2(62.0, 38.0), true, true, Color(0.06, 0.09, 0.14, 0.80), Color(0.50, 0.74, 0.92, 0.88), 14)
	btn_cam.pressed.connect(func() -> void: camera_cycle_requested.emit())

	var btn_reset: Button = _make_touch_btn("RST", Vector2(-208.0, 14.0), Vector2(62.0, 38.0), true, true, Color(0.24, 0.12, 0.08, 0.80), Color(0.92, 0.56, 0.30, 0.88), 14)
	btn_reset.pressed.connect(func() -> void: reset_requested.emit())


func _make_hint_zone(label_txt: String, ax0: float, ax1: float, ay0: float, ay1: float, border_col: Color) -> void:
	var lbl: Label = Label.new()
	lbl.text = label_txt
	lbl.anchor_left = ax0
	lbl.anchor_right = ax1
	lbl.anchor_top = ay0
	lbl.anchor_bottom = ay1
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", border_col * Color(1.0, 1.0, 1.0, 2.4))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(lbl)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var touch_ev: InputEventScreenTouch = event as InputEventScreenTouch
	if touch_ev == null:
		return
	if touch_ev.pressed:
		var vp_sz: Vector2 = _root.get_viewport_rect().size
		if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
			return
		var rx: float = touch_ev.position.x / vp_sz.x
		var ry: float = touch_ev.position.y / vp_sz.y
		# Ignore top utility bar taps so buttons handle them cleanly
		if ry < 0.14:
			return
		if rx < 0.30:
			_active_touches[touch_ev.index] = "left"
		elif rx > 0.70:
			_active_touches[touch_ev.index] = "right"
		else:
			_active_touches[touch_ev.index] = "gas"
		_recompute_touch_flags()
	else:
		if _active_touches.has(touch_ev.index):
			_active_touches.erase(touch_ev.index)
			_recompute_touch_flags()


func _recompute_touch_flags() -> void:
	steer_left_pressed = false
	steer_right_pressed = false
	throttle_pressed = false
	for zone: Variant in _active_touches.values():
		var zs: String = str(zone)
		if zs == "left":
			steer_left_pressed = true
		elif zs == "right":
			steer_right_pressed = true
		elif zs == "gas":
			throttle_pressed = true
	_push_to_input()


func _make_touch_btn(
	caption: String,
	offset_pos: Vector2,
	sz: Vector2,
	anchor_right_side: bool,
	anchor_top_side: bool,
	bg_color: Color,
	border_color: Color,
	font_sz: int
) -> Button:
	var b: Button = Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.anchor_top = 0.0 if anchor_top_side else 1.0
	b.anchor_bottom = 0.0 if anchor_top_side else 1.0
	b.anchor_left = 1.0 if anchor_right_side else 0.0
	b.anchor_right = 1.0 if anchor_right_side else 0.0
	b.offset_left = offset_pos.x
	b.offset_top = offset_pos.y
	b.offset_right = offset_pos.x + sz.x
	b.offset_bottom = offset_pos.y + sz.y
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 0.95))
	b.add_theme_stylebox_override("normal", _make_pad_style(bg_color, border_color))
	b.add_theme_stylebox_override("hover", _make_pad_style(bg_color.lightened(0.08), border_color))
	b.add_theme_stylebox_override("pressed", _make_pad_style(bg_color.lightened(0.26), Color(1.0, 1.0, 1.0, 0.98)))
	_root.add_child(b)
	_buttons.append(b)
	return b


static func _make_pad_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	return sb


func set_virtual_state(left: bool, right: bool, gas: bool, brake: bool, handbrake: bool) -> void:
	steer_left_pressed = left
	steer_right_pressed = right
	throttle_pressed = gas
	brake_pressed = brake
	handbrake_pressed = handbrake
	_push_to_input()


func get_button_count() -> int:
	return _buttons.size()


func _push_to_input() -> void:
	if RallyInput == null:
		return
	var any_active: bool = steer_left_pressed or steer_right_pressed or throttle_pressed or brake_pressed or handbrake_pressed
	var steer_v: float = (1.0 if steer_right_pressed else 0.0) - (1.0 if steer_left_pressed else 0.0)
	RallyInput.set_touch_input(
		any_active,
		steer_v,
		1.0 if throttle_pressed else 0.0,
		1.0 if brake_pressed else 0.0,
		1.0 if handbrake_pressed else 0.0
	)
