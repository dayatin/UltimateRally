class_name AudioBusBootstrap
extends Object

const REQUIRED_BUSES: Array[StringName] = [
	&"Master",
	&"Engine",
	&"Surface",
	&"SFX",
	&"Ambience",
	&"CoDriver",
	&"UI",
]


static func ensure_buses() -> void:
	for bus_name: StringName in REQUIRED_BUSES:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")

	# Ensure Master bus has a Limiter effect to prevent digital clipping
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	if master_idx >= 0:
		var has_limiter: bool = false
		for e_idx: int in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, e_idx) is AudioEffectLimiter:
				has_limiter = true
				break
		if not has_limiter:
			var lim: AudioEffectLimiter = AudioEffectLimiter.new()
			lim.ceiling_db = -0.5
			AudioServer.add_bus_effect(master_idx, lim)

	# Ensure CoDriver bus has a Panner effect for real stereo seat/direction panning
	var cd_idx: int = AudioServer.get_bus_index(&"CoDriver")
	if cd_idx >= 0:
		var has_panner: bool = false
		for e_idx: int in range(AudioServer.get_bus_effect_count(cd_idx)):
			if AudioServer.get_bus_effect(cd_idx, e_idx) is AudioEffectPanner:
				has_panner = true
				break
		if not has_panner:
			var panner: AudioEffectPanner = AudioEffectPanner.new()
			panner.pan = 0.25
			AudioServer.add_bus_effect(cd_idx, panner)


static func set_bus_volume_linear(bus_name: StringName, linear_vol: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped: float = clampf(linear_vol, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	if clamped > 0.001:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))
