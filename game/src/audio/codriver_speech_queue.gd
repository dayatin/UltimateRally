class_name CoDriverSpeechQueue
extends Node

signal callout_started(text: String, event: PaceNoteEvent)
signal callout_finished()

const MAX_QUEUE_SIZE: int = 4
const DUCK_ATTENUATION_DB: float = -4.5
const DUCK_ATTACK_RATE_DB_S: float = 24.0
const DUCK_RELEASE_RATE_DB_S: float = 10.0
const DUCKED_BUSES: Array[StringName] = [&"Engine", &"Surface", &"Ambience"]

@export var use_system_tts: bool = false
@export var subtitles_enabled: bool = true
@export_range(-1.0, 1.0, 0.05) var seat_pan_right: float = 0.25

var is_speaking: bool = false
var current_subtitle: String = ""
var current_duck_db: float = 0.0
var last_tts_rate: float = 1.12
var last_effective_pan: float = 0.25
var duplicates_suppressed: int = 0

var _queue: Array[Dictionary] = [] # [{event, text, duration_s}]
var _remaining_s: float = 0.0
var _base_bus_db: Dictionary = {}


func _init() -> void:
	AudioBusBootstrap.ensure_buses()
	for b: StringName in DUCKED_BUSES:
		var idx: int = AudioServer.get_bus_index(b)
		_base_bus_db[b] = AudioServer.get_bus_volume_db(idx) if idx >= 0 else 0.0


func enqueue_callout(event: PaceNoteEvent, callout_text: String) -> void:
	var cleaned: String = callout_text.strip_edges()
	if cleaned.is_empty():
		return
	# Suppress duplicate callouts already speaking or pending in queue
	if is_speaking and current_subtitle == cleaned:
		duplicates_suppressed += 1
		return
	for existing: Dictionary in _queue:
		if str(existing["text"]) == cleaned:
			duplicates_suppressed += 1
			return
	# Estimate spoken duration cleanly from word count (~0.32s per word, min 0.9s)
	var words: int = cleaned.split(" ", false).size()
	var dur_s: float = clampf(float(words) * 0.32, 0.9, 3.2)
	var item: Dictionary = {"event": event, "text": cleaned, "duration_s": dur_s}

	# Insert sorted by priority descending so urgent hairpins/jumps play first
	var inserted: bool = false
	for i: int in range(_queue.size()):
		var existing_ev: PaceNoteEvent = _queue[i]["event"] as PaceNoteEvent
		if event.priority > existing_ev.priority:
			_queue.insert(i, item)
			inserted = true
			break
	if not inserted:
		_queue.append(item)

	while _queue.size() > MAX_QUEUE_SIZE:
		_queue.pop_back()

	if not is_speaking:
		_start_next()


func step_queue(delta: float) -> void:
	var dt: float = maxf(delta, 0.0)
	if is_speaking:
		_remaining_s -= dt
		if _remaining_s <= 0.0:
			is_speaking = false
			current_subtitle = ""
			callout_finished.emit()
			if not _queue.is_empty():
				_start_next()

	# Asymmetric bus ducking: fast attack when speaking, smooth swell back on release
	var target_duck: float = DUCK_ATTENUATION_DB if is_speaking else 0.0
	var duck_rate: float = DUCK_ATTACK_RATE_DB_S if target_duck < current_duck_db else DUCK_RELEASE_RATE_DB_S
	current_duck_db = move_toward(current_duck_db, target_duck, duck_rate * dt)
	_apply_bus_ducking()


func clear_queue() -> void:
	_queue.clear()
	is_speaking = false
	_remaining_s = 0.0
	current_subtitle = ""
	current_duck_db = 0.0
	_apply_bus_ducking()


func get_pending_count() -> int:
	return _queue.size()


func get_spatial_callout_info() -> Dictionary:
	return {
		"speaking": is_speaking,
		"subtitle": current_subtitle,
		"duck_db": current_duck_db,
		"seat_pan": clampf(seat_pan_right, -1.0, 1.0),
		"effective_pan": last_effective_pan,
		"tts_rate": last_tts_rate,
		"duplicates_suppressed": duplicates_suppressed,
	}


func _start_next() -> void:
	if _queue.is_empty():
		return
	var next_item: Dictionary = _queue.pop_front() as Dictionary
	var ev: PaceNoteEvent = next_item["event"] as PaceNoteEvent
	var txt: String = str(next_item["text"])
	_remaining_s = float(next_item["duration_s"])
	is_speaking = true
	current_subtitle = txt if subtitles_enabled else ""
	last_tts_rate = 1.30 if (ev != null and ev.priority >= 3) else 1.12
	var dir_bias: float = 0.0
	var lower_txt: String = txt.to_lower()
	if "left" in lower_txt:
		dir_bias = -0.18
	elif "right" in lower_txt:
		dir_bias = 0.18
	last_effective_pan = clampf(seat_pan_right + dir_bias, -1.0, 1.0)
	_apply_codriver_pan(last_effective_pan)
	callout_started.emit(txt, ev)

	if use_system_tts and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("en")
		if not voices.is_empty():
			DisplayServer.tts_speak(txt, voices[0], 85, 1.0, last_tts_rate)


func _apply_codriver_pan(pan_value: float) -> void:
	var cd_idx: int = AudioServer.get_bus_index(&"CoDriver")
	if cd_idx < 0:
		return
	for e_idx: int in range(AudioServer.get_bus_effect_count(cd_idx)):
		var fx: AudioEffect = AudioServer.get_bus_effect(cd_idx, e_idx)
		if fx is AudioEffectPanner:
			(fx as AudioEffectPanner).pan = clampf(pan_value, -1.0, 1.0)
			return


func _apply_bus_ducking() -> void:
	for b: StringName in DUCKED_BUSES:
		var idx: int = AudioServer.get_bus_index(b)
		if idx >= 0:
			var base_db: float = float(_base_bus_db.get(b, 0.0))
			AudioServer.set_bus_volume_db(idx, base_db + current_duck_db)
