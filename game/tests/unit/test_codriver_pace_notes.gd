extends RefCounted


func test_pace_note_severity_and_lead_distance() -> String:
	if CoDriverPaceNoteGenerator.classify_severity(0.026) != 1:
		return "Expected severity 1 for hairpin curvature"
	if CoDriverPaceNoteGenerator.classify_severity(0.012) != 4:
		return "Expected severity 4 for medium curvature"
	if CoDriverPaceNoteGenerator.classify_severity(0.001) != 0:
		return "Expected severity 0 on straight"

	var lead_slow: float = CoDriverPaceNoteGenerator.compute_lead_distance(10.0)
	var lead_fast: float = CoDriverPaceNoteGenerator.compute_lead_distance(45.0)
	if lead_fast <= lead_slow:
		return "Fast speed must increase co-driver lead distance (%.1f vs %.1f)" % [lead_fast, lead_slow]
	return ""


func test_codriver_generates_deduplicated_notes_along_stage() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var codriver: CoDriverPaceNoteGenerator = CoDriverPaceNoteGenerator.new()
	codriver.reset(0.0, spline.sample_at_distance(0.0).surface_type)

	var texts: Array[String] = []
	codriver.pace_note_called.connect(func(_ev: PaceNoteEvent, txt: String) -> void: texts.append(txt))

	var d: float = 0.0
	while d <= 1600.0:
		codriver.update_for_vehicle(d, 28.0, spline)
		d += 15.0

	var count: int = codriver.emitted_history.size()
	codriver.free()

	if count < 8:
		return "Expected at least 8 pace notes across 1600m rally stage, got %d" % count
	if count > 45:
		return "Pace notes spammed too frequently across 1600m (%d notes)" % count
	if texts.is_empty() or texts[0].is_empty():
		return "Callout text formatter returned empty string"
	return ""
