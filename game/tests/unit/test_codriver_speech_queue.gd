extends RefCounted


func test_codriver_queue_priority_non_overlapping_and_ducking() -> String:
	var q: CoDriverSpeechQueue = CoDriverSpeechQueue.new()
	q.use_system_tts = false

	var spoken_order: Array[String] = []
	q.callout_started.connect(func(txt: String, _ev: PaceNoteEvent) -> void: spoken_order.append(txt))

	var ev1: PaceNoteEvent = PaceNoteEvent.new()
	ev1.priority = 1
	var ev2: PaceNoteEvent = PaceNoteEvent.new()
	ev2.priority = 1
	var ev_urgent: PaceNoteEvent = PaceNoteEvent.new()
	ev_urgent.priority = 3

	q.enqueue_callout(ev1, "Left 5, 80m")
	q.enqueue_callout(ev2, "Right 6, 100m")
	q.enqueue_callout(ev_urgent, "Left 1, Hairpin, 60m")

	# Step 0.5s -> still speaking first callout, ducking must be active
	q.step_queue(0.5)
	var duck_while_speaking: float = q.current_duck_db
	var speaking_mid: bool = q.is_speaking

	# Step through remaining callouts
	for _i: int in range(60):
		q.step_queue(0.1)
	var duck_after_done: float = q.current_duck_db
	var speaking_end: bool = q.is_speaking
	q.free()

	if not speaking_mid or duck_while_speaking >= -1.0:
		return "Expected active speech & audio bus ducking (speaking=%s, duck=%.2f)" % [str(speaking_mid), duck_while_speaking]
	if speaking_end or not is_zero_approx(duck_after_done):
		return "Expected speech & ducking to finish cleanly (speaking=%s, duck=%.2f)" % [str(speaking_end), duck_after_done]
	if spoken_order.size() != 3 or spoken_order[1] != "Left 1, Hairpin, 60m":
		return "Priority ordering failed: %s" % str(spoken_order)
	return ""


func test_codriver_deduplication_and_spatial_panning() -> String:
	var q: CoDriverSpeechQueue = CoDriverSpeechQueue.new()
	q.use_system_tts = false
	var ev_urg: PaceNoteEvent = PaceNoteEvent.new()
	ev_urg.priority = 3

	q.enqueue_callout(ev_urg, "Hairpin Right, Caution")
	q.enqueue_callout(ev_urg, "Hairpin Right, Caution")
	q.enqueue_callout(ev_urg, "Hairpin Right, Caution")
	var info: Dictionary = q.get_spatial_callout_info()
	var ok_dup: bool = int(info["duplicates_suppressed"]) == 2 and q.get_pending_count() == 0
	var ok_spatial: bool = float(info["seat_pan"]) > 0.0 and float(info["tts_rate"]) >= 1.25
	q.free()
	if not ok_dup or not ok_spatial:
		return "Co-driver dedup/spatial check failed: %s" % str(info)
	return ""
