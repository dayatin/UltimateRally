class_name TachometerDial
extends Control

var rpm: float = 1000.0
var max_rpm: float = 8200.0
var redline_rpm: float = 6800.0
var speed_kmh: int = 0
var gear: int = 1
var boost_bar: float = 0.0
var integrity_pct: int = 100
var high_contrast: bool = false
var shift_light_on: bool = false
var abs_active: bool = false
var tc_active: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(216.0, 216.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(
	p_rpm: float,
	p_speed_kmh: int,
	p_gear: int,
	p_boost_bar: float,
	p_integrity_pct: int,
	p_high_contrast: bool = false,
	p_abs_active: bool = false,
	p_tc_active: bool = false
) -> void:
	rpm = clampf(p_rpm, 0.0, max_rpm)
	speed_kmh = maxi(p_speed_kmh, 0)
	gear = p_gear
	boost_bar = clampf(p_boost_bar, 0.0, 2.0)
	integrity_pct = clampi(p_integrity_pct, 0, 100)
	high_contrast = p_high_contrast
	shift_light_on = rpm >= redline_rpm and gear > 0
	abs_active = p_abs_active
	tc_active = p_tc_active
	queue_redraw()


func get_digital_hub_radius() -> float:
	var r: float = minf(size.x, size.y) * 0.46
	if r <= 1.0:
		r = minf(custom_minimum_size.x, custom_minimum_size.y) * 0.46
	return maxf(r - 32.0, 24.0)


func get_needle_inner_radius() -> float:
	var r: float = minf(size.x, size.y) * 0.46
	if r <= 1.0:
		r = minf(custom_minimum_size.x, custom_minimum_size.y) * 0.46
	return maxf(r - 24.0, get_digital_hub_radius() + 4.0)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.46
	var hub_r: float = get_digital_hub_radius()
	var needle_r_in: float = get_needle_inner_radius()

	# Dark-glass motorsport dial backing & outer metallic bezel
	draw_circle(c, r + 6.0, Color(0.04, 0.05, 0.08, 0.86))
	draw_arc(c, r + 5.0, 0.0, TAU, 56, Color(0.32, 0.36, 0.44, 0.80), 2.2, true)
	draw_arc(c, r + 2.0, 0.0, TAU, 56, Color(0.14, 0.17, 0.22, 0.55), 1.0, true)

	# 240-degree RPM arc (135 deg -> 375 deg)
	var a_start: float = deg_to_rad(135.0)
	var a_span: float = deg_to_rad(240.0)
	var a_end: float = a_start + a_span

	# Track background arc
	draw_arc(c, r - 10.0, a_start, a_end, 44, Color(0.16, 0.19, 0.24, 0.90), 11.0, true)

	# Redline warning zone
	var red_t: float = redline_rpm / maxf(max_rpm, 1.0)
	draw_arc(c, r - 10.0, a_start + a_span * red_t, a_end, 16, Color(0.88, 0.14, 0.12, 0.55), 11.0, true)

	# Active RPM sweep
	var rpm_t: float = clampf(rpm / maxf(max_rpm, 1.0), 0.0, 1.0)
	var active_col: Color = Color(0.95, 0.18, 0.14) if rpm >= redline_rpm else (Color(1.0, 0.74, 0.12) if rpm_t > 0.68 else Color(0.22, 0.82, 0.98))
	if high_contrast:
		active_col = Color(1.0, 0.95, 0.15)
	if rpm_t > 0.01:
		draw_arc(c, r - 10.0, a_start, a_start + a_span * rpm_t, 40, active_col, 11.0, true)

	# RPM tick marks (0..8 x1000) & subtle major scale numbers
	var font: Font = ThemeDB.fallback_font
	for tick: int in range(9):
		var t: float = float(tick) / 8.0
		var ang: float = a_start + a_span * t
		var p_in: Vector2 = c + Vector2(cos(ang), sin(ang)) * (r - 19.0)
		var p_out: Vector2 = c + Vector2(cos(ang), sin(ang)) * (r - 4.0)
		var tick_col: Color = Color(0.95, 0.22, 0.18) if tick >= 7 else Color(0.88, 0.91, 0.96, 0.85)
		draw_line(p_in, p_out, tick_col, 2.2, true)
		if font != null and tick % 2 == 0:
			var np: Vector2 = c + Vector2(cos(ang), sin(ang)) * (r - 27.0)
			draw_string(font, np + Vector2(-6.0, 4.0), str(tick), HORIZONTAL_ALIGNMENT_CENTER, 12.0, 10, tick_col * Color(1.0, 1.0, 1.0, 0.78))

	# Outer-annulus motorsport pointer needle: strictly outside digital hub (zero overlap with KM/H or gear!)
	var needle_ang: float = a_start + a_span * rpm_t
	var n_dir: Vector2 = Vector2(cos(needle_ang), sin(needle_ang))
	var n_tail: Vector2 = c + n_dir * needle_r_in
	var n_tip: Vector2 = c + n_dir * (r - 3.0)
	if rpm >= redline_rpm * 0.92:
		draw_line(n_tail, n_tip, Color(1.0, 0.22, 0.12, 0.40), 7.0, true)
	draw_line(n_tail, n_tip, Color(1.0, 0.28, 0.16, 0.98), 3.2, true)

	# Boost sub-arc along bottom-right outer rim (42 deg -> 98 deg)
	var b_start: float = deg_to_rad(42.0)
	var b_span: float = deg_to_rad(56.0)
	var b_t: float = clampf(boost_bar / 1.8, 0.0, 1.0)
	draw_arc(c, r - 22.0, b_start, b_start + b_span, 16, Color(0.14, 0.18, 0.24, 0.85), 4.5, true)
	if b_t > 0.01:
		draw_arc(c, r - 22.0, b_start, b_start + b_span * b_t, 16, Color(0.18, 0.90, 1.0, 0.95), 4.5, true)

	# Protected inner digital hub bezel (drawn on top, cleanly isolated from RPM needle)
	draw_circle(c, hub_r, Color(0.05, 0.06, 0.09, 0.94))
	draw_arc(c, hub_r, 0.0, TAU, 48, Color(0.24, 0.28, 0.36, 0.65), 1.4, true)

	# Digital readout inside dial
	if font != null:
		var gear_txt: String = "R" if gear < 0 else ("N" if gear == 0 else str(gear))
		var gear_col: Color = Color(1.0, 0.80, 0.15) if gear > 0 else Color(0.95, 0.30, 0.22)
		var pill: Rect2 = Rect2(c.x - 19.0, c.y - 44.0, 38.0, 30.0)
		draw_rect(pill, Color(0.12, 0.15, 0.20, 0.92), true)
		draw_rect(pill, gear_col, false, 1.8)
		draw_string(font, Vector2(c.x - 14.0, c.y - 21.0), gear_txt, HORIZONTAL_ALIGNMENT_CENTER, 28.0, 22, gear_col)

		var spd_col: Color = Color(1.0, 1.0, 0.2) if high_contrast else Color(0.97, 0.98, 1.0)
		draw_string(font, Vector2(c.x - 52.0, c.y + 26.0), str(speed_kmh), HORIZONTAL_ALIGNMENT_CENTER, 104.0, 34, spd_col)
		draw_string(font, Vector2(c.x - 36.0, c.y + 44.0), "KM/H", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 12, Color(0.68, 0.74, 0.82))

		# 3-LED progressive shift-light bar above gear indicator
		var led_y: float = c.y - 58.0
		var led_g_on: bool = rpm >= redline_rpm * 0.78 and gear > 0
		var led_a_on: bool = rpm >= redline_rpm * 0.90 and gear > 0
		draw_circle(Vector2(c.x - 14.0, led_y), 3.6, Color(0.20, 0.92, 0.42, 1.0) if led_g_on else Color(0.16, 0.20, 0.22, 0.85))
		draw_circle(Vector2(c.x, led_y), 4.2, Color(1.0, 0.16, 0.12, 1.0) if shift_light_on else Color(0.18, 0.20, 0.24, 0.85))
		draw_circle(Vector2(c.x + 14.0, led_y), 3.6, Color(1.0, 0.74, 0.14, 1.0) if led_a_on else Color(0.16, 0.20, 0.22, 0.85))

		# Numeric turbo boost readout centered cleanly beneath integrity bar
		var boost_txt: String = "%.1f BAR" % boost_bar
		draw_string(font, Vector2(c.x - 30.0, c.y + 78.0), boost_txt, HORIZONTAL_ALIGNMENT_CENTER, 60.0, 10, Color(0.24, 0.90, 1.0, 0.95))
		if abs_active:
			draw_rect(Rect2(c.x - 76.0, c.y - 26.0, 32.0, 14.0), Color(0.12, 0.10, 0.04, 0.85), true)
			draw_string(font, Vector2(c.x - 74.0, c.y - 16.0), "ABS", HORIZONTAL_ALIGNMENT_LEFT, 36.0, 10, Color(1.0, 0.78, 0.16))
		if tc_active:
			draw_rect(Rect2(c.x + 40.0, c.y - 26.0, 26.0, 14.0), Color(0.04, 0.12, 0.08, 0.85), true)
			draw_string(font, Vector2(c.x + 43.0, c.y - 16.0), "TC", HORIZONTAL_ALIGNMENT_LEFT, 28.0, 10, Color(0.25, 0.92, 0.55))

		# Car integrity bar along bottom center
		var bar_w: float = 68.0
		var bar_rect: Rect2 = Rect2(c.x - bar_w * 0.5, c.y + 58.0, bar_w, 6.0)
		draw_rect(bar_rect, Color(0.15, 0.18, 0.22, 0.9), true)
		var hp_t: float = float(integrity_pct) / 100.0
		var hp_col: Color = Color(0.24, 0.86, 0.42) if hp_t > 0.6 else (Color(0.98, 0.72, 0.14) if hp_t > 0.3 else Color(0.96, 0.20, 0.18))
		draw_rect(Rect2(bar_rect.position, Vector2(bar_w * hp_t, 6.0)), hp_col, true)
