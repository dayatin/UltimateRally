class_name UrbanAmbienceController
extends Node

## Lightweight procedural biome-specific environmental audio ambience for urban cities
## (New York City metropolitan rumble, Desert City warm wind, Russian City winter wind).
## Zero external audio dependencies; clean teardown in _exit_tree().

var _player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _biome: RallyEnums.BiomeType = RallyEnums.BiomeType.NEW_YORK_CITY
var _phase_a: float = 0.0
var _phase_b: float = 0.0
var _rng_state: int = 1234567
var _lp_state: float = 0.0
var _crowd_proximity: float = 0.0
var _active: bool = false


func set_crowd_proximity(factor: float) -> void:
	_crowd_proximity = clampf(factor, 0.0, 1.0)


func get_crowd_proximity() -> float:
	return _crowd_proximity


func setup_for_biome(biome: RallyEnums.BiomeType) -> void:
	_biome = biome
	var is_city: bool = (
		biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or biome == RallyEnums.BiomeType.DESERT_CITY
		or biome == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	if not is_city:
		return
	_player = AudioStreamPlayer.new()
	_player.name = "UrbanAmbiencePlayer"
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.12
	_player.stream = gen
	_player.volume_db = -18.0
	_player.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_active = true


func is_active() -> bool:
	return _active


func _process(_delta: float) -> void:
	if not _active or _playback == null:
		return
	var frames: int = mini(_playback.get_frames_available(), 512)
	if frames <= 0:
		return
	var inv_sr: float = 1.0 / 22050.0
	var lp_alpha: float = 0.04 if _biome == RallyEnums.BiomeType.NEW_YORK_CITY else (0.08 if _biome == RallyEnums.BiomeType.DESERT_CITY else 0.12)
	var tone_hz: float = 68.0 if _biome == RallyEnums.BiomeType.NEW_YORK_CITY else (185.0 if _biome == RallyEnums.BiomeType.DESERT_CITY else 310.0)
	var tone_gain: float = 0.18 if _biome == RallyEnums.BiomeType.NEW_YORK_CITY else 0.09
	for _i: int in range(frames):
		_rng_state = (_rng_state * 1103515245 + 12345) & 0x7FFFFFFF
		var white: float = (float(_rng_state) / 1073741824.0) - 1.0
		_lp_state = lerpf(_lp_state, white, lp_alpha)
		_phase_a = fmod(_phase_a + tone_hz * TAU * inv_sr, TAU)
		_phase_b = fmod(_phase_b + 0.35 * TAU * inv_sr, TAU)
		var gust: float = 0.65 + 0.35 * sin(_phase_b)
		var crowd_murmur: float = _crowd_proximity * 0.24 * (_lp_state * 0.6 + sin(_phase_a * 2.1) * 0.4) * (0.7 + 0.3 * sin(_phase_b * 3.0))
		var sample: float = clampf((_lp_state * 0.72 + sin(_phase_a) * tone_gain) * gust + crowd_murmur, -0.8, 0.8)
		_playback.push_frame(Vector2(sample, sample * 0.96))


func _exit_tree() -> void:
	_active = false
	_playback = null
	if _player != null and is_instance_valid(_player):
		_player.stream_paused = true
		_player.stop()
		_player.stream = null
	_player = null
