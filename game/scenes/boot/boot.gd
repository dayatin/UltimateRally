extends Node

const SMOKE_FLAG: String = "--smoke-test"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var full_args: PackedStringArray = OS.get_cmdline_args()
	var is_smoke: bool = SMOKE_FLAG in args or SMOKE_FLAG in full_args

	var prewarmed: int = PbrMaterialFactory.prewarm_shaders()
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	var ticks: int = int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60))
	print("BOOT_OK | Ultimate Rally: Infinite Horizons v%s | Physics: %dHz | OriginController: %s | ShadersPrewarmed: %d" % [
		version,
		ticks,
		str(WorldOrigin != null),
		prewarmed,
	])

	if is_smoke:
		get_tree().quit(0)
	else:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/main_menu/main_menu.tscn")
