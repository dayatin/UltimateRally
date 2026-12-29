class_name AdaptiveResolutionController
extends RefCounted

var enabled: bool = true
var target_fps: float = 60.0
var min_scale: float = 0.55
var max_scale: float = 1.0
var step_down: float = 0.05
var step_up: float = 0.025
var downscale_threshold_ratio: float = 1.12
var upscale_threshold_ratio: float = 0.85
var cooldown_seconds: float = 0.85
var smoothing_alpha: float = 0.15
var sustained_bad_frames_required: int = 8
var sustained_good_frames_required: int = 24

var current_scale: float = 1.0
var smoothed_frame_ms: float = 16.667
var dropped_frames: int = 0
var total_frames: int = 0
var scale_adjustments: int = 0

var _cooldown_remaining: float = 0.0
var _bad_streak: int = 0
var _good_streak: int = 0


func configure_from_profile(profile: GraphicsQualityProfile) -> void:
	if profile == null:
		return
	target_fps = float(max(30, profile.target_fps))
	max_scale = clampf(profile.resolution_scale, 0.5, 1.0)
	min_scale = 0.50 if profile.is_mobile_preset else 0.65
	if min_scale > max_scale:
		min_scale = max_scale
	reset(max_scale)


func reset(initial_scale: float = -1.0) -> void:
	current_scale = clampf(max_scale if initial_scale < 0.0 else initial_scale, min_scale, max_scale)
	smoothed_frame_ms = get_target_frame_ms()
	dropped_frames = 0
	total_frames = 0
	scale_adjustments = 0
	_cooldown_remaining = 0.0
	_bad_streak = 0
	_good_streak = 0


func get_target_frame_ms() -> float:
	return 1000.0 / maxf(1.0, target_fps)


func record_frame(frame_time_sec: float) -> float:
	var dt: float = clampf(frame_time_sec, 0.0005, 0.25)
	var frame_ms: float = dt * 1000.0
	var target_ms: float = get_target_frame_ms()

	total_frames += 1
	smoothed_frame_ms = lerpf(smoothed_frame_ms, frame_ms, smoothing_alpha)
	if frame_ms > target_ms * downscale_threshold_ratio:
		dropped_frames += 1

	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - dt)

	if not enabled:
		return current_scale

	if smoothed_frame_ms > target_ms * downscale_threshold_ratio:
		_bad_streak += 1
		_good_streak = 0
	elif smoothed_frame_ms < target_ms * upscale_threshold_ratio:
		_good_streak += 1
		_bad_streak = 0
	else:
		_bad_streak = max(0, _bad_streak - 1)
		_good_streak = max(0, _good_streak - 1)

	if _cooldown_remaining <= 0.0:
		if _bad_streak >= sustained_bad_frames_required and current_scale > min_scale:
			current_scale = maxf(min_scale, current_scale - step_down)
			scale_adjustments += 1
			_bad_streak = 0
			_cooldown_remaining = cooldown_seconds
		elif _good_streak >= sustained_good_frames_required and current_scale < max_scale:
			current_scale = minf(max_scale, current_scale + step_up)
			scale_adjustments += 1
			_good_streak = 0
			_cooldown_remaining = cooldown_seconds

	return current_scale


func apply_to_viewport(viewport: Viewport) -> void:
	if viewport != null:
		viewport.scaling_3d_scale = current_scale


static func apply_frame_pacing(target_max_fps: int) -> void:
	Engine.max_fps = max(0, target_max_fps)


static func get_frame_budget_ms_for_fps(fps: int) -> float:
	return 1000.0 / float(maxi(fps, 30))


static func get_supported_refresh_modes(display_hz: float = -1.0) -> Array[int]:
	var hz: float = display_hz if display_hz > 0.0 else DisplayServer.screen_get_refresh_rate()
	var modes: Array[int] = [60]
	if hz >= 89.0:
		modes.append(90)
	if hz >= 119.0:
		modes.append(120)
	return modes


func get_status() -> Dictionary:
	return {
		"enabled": enabled,
		"current_scale": current_scale,
		"min_scale": min_scale,
		"max_scale": max_scale,
		"smoothed_frame_ms": smoothed_frame_ms,
		"target_frame_ms": get_target_frame_ms(),
		"target_fps": target_fps,
		"dropped_frames": dropped_frames,
		"total_frames": total_frames,
		"scale_adjustments": scale_adjustments,
		"cooldown_remaining": _cooldown_remaining,
	}
