class_name TouchControlsOverlay
extends CanvasLayer

var steer_left_pressed: bool = false
var steer_right_pressed: bool = false
var throttle_pressed: bool = false
var brake_pressed: bool = false
var handbrake_pressed: bool = false

var _root: Control


func _init() -> void:
	layer = 15
	_build_touch_buttons()
	visible = OS.has_feature("mobile")


func _build_touch_buttons() -> void:
	_root = Control.new()
	_root.name = "TouchRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Bottom-Left: Left / Right steering buttons
	var btn_l: Button = _make_touch_btn("LEFT", Vector2(28.0, -140.0), Vector2(120.0, 110.0), false)
	btn_l.button_down.connect(func() -> void: steer_left_pressed = true; _push_to_input())
	btn_l.button_up.connect(func() -> void: steer_left_pressed = false; _push_to_input())

	var btn_r: Button = _make_touch_btn("RIGHT", Vector2(164.0, -140.0), Vector2(120.0, 110.0), false)
	btn_r.button_down.connect(func() -> void: steer_right_pressed = true; _push_to_input())
	btn_r.button_up.connect(func() -> void: steer_right_pressed = false; _push_to_input())

	# Bottom-Right: Brake, Handbrake, Throttle
	var btn_gas: Button = _make_touch_btn("GAS", Vector2(-148.0, -140.0), Vector2(120.0, 110.0), true)
	btn_gas.button_down.connect(func() -> void: throttle_pressed = true; _push_to_input())
	btn_gas.button_up.connect(func() -> void: throttle_pressed = false; _push_to_input())

	var btn_brk: Button = _make_touch_btn("BRAKE", Vector2(-284.0, -140.0), Vector2(120.0, 110.0), true)
	btn_brk.button_down.connect(func() -> void: brake_pressed = true; _push_to_input())
	btn_brk.button_up.connect(func() -> void: brake_pressed = false; _push_to_input())

	var btn_hb: Button = _make_touch_btn("HB", Vector2(-148.0, -252.0), Vector2(120.0, 92.0), true)
	btn_hb.button_down.connect(func() -> void: handbrake_pressed = true; _push_to_input())
	btn_hb.button_up.connect(func() -> void: handbrake_pressed = false; _push_to_input())


func _make_touch_btn(caption: String, offset_pos: Vector2, sz: Vector2, anchor_right_side: bool) -> Button:
	var b: Button = Button.new()
	b.text = caption
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.anchor_left = 1.0 if anchor_right_side else 0.0
	b.anchor_right = 1.0 if anchor_right_side else 0.0
	b.offset_left = offset_pos.x
	b.offset_top = offset_pos.y
	b.offset_right = offset_pos.x + sz.x
	b.offset_bottom = offset_pos.y + sz.y
	b.modulate = Color(1.0, 1.0, 1.0, 0.72)
	_root.add_child(b)
	return b


func set_virtual_state(left: bool, right: bool, gas: bool, brake: bool, handbrake: bool) -> void:
	steer_left_pressed = left
	steer_right_pressed = right
	throttle_pressed = gas
	brake_pressed = brake
	handbrake_pressed = handbrake
	_push_to_input()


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
