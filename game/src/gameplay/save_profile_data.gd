class_name SaveProfileData
extends RefCounted

const CURRENT_SCHEMA_VERSION: int = 1

var schema_version: int = CURRENT_SCHEMA_VERSION
var player_name: String = "Driver"
var credits: int = 5000
var total_distance_km: float = 0.0
var best_endless_distance_m: float = 0.0
var active_vehicle_id: StringName = &"rally_fwd_junior"
var unlocked_vehicles: Array[StringName] = [&"rally_fwd_junior"]
var vehicle_tunings: Dictionary = {}
var vehicle_build_specs: Dictionary = {}
var career_events_completed: Dictionary = {}
var stage_best_times_s: Dictionary = {}
var unlocked_achievements: Array[String] = []
var graphics_tier: RallyEnums.QualityTier = RallyEnums.QualityTier.HIGH
var audio_volumes: Dictionary = {
	"Master": 1.0,
	"Engine": 0.85,
	"Surface": 0.80,
	"SFX": 0.85,
	"Ambience": 0.70,
	"CoDriver": 1.0,
	"UI": 0.80,
}
var input_profile: Dictionary = {}


func to_dict() -> Dictionary:
	var unlocked_str: Array[String] = []
	for v: StringName in unlocked_vehicles:
		unlocked_str.append(String(v))
	return {
		"schema_version": schema_version,
		"player_name": player_name,
		"credits": maxi(credits, 0),
		"total_distance_km": maxf(total_distance_km, 0.0),
		"best_endless_distance_m": maxf(best_endless_distance_m, 0.0),
		"active_vehicle_id": String(active_vehicle_id),
		"unlocked_vehicles": unlocked_str,
		"vehicle_tunings": vehicle_tunings.duplicate(true),
		"vehicle_build_specs": vehicle_build_specs.duplicate(true),
		"career_events_completed": career_events_completed.duplicate(true),
		"stage_best_times_s": stage_best_times_s.duplicate(true),
		"unlocked_achievements": unlocked_achievements.duplicate(),
		"graphics_tier": int(graphics_tier),
		"audio_volumes": audio_volumes.duplicate(true),
		"input_profile": input_profile.duplicate(true),
	}


static func from_dict(data: Dictionary) -> SaveProfileData:
	var p: SaveProfileData = SaveProfileData.new()
	p.schema_version = int(data.get("schema_version", CURRENT_SCHEMA_VERSION))
	p.player_name = str(data.get("player_name", "Driver")).substr(0, 32)
	p.credits = maxi(int(data.get("credits", 5000)), 0)
	p.total_distance_km = maxf(float(data.get("total_distance_km", 0.0)), 0.0)
	p.best_endless_distance_m = maxf(float(data.get("best_endless_distance_m", 0.0)), 0.0)
	p.active_vehicle_id = StringName(str(data.get("active_vehicle_id", "rally_fwd_junior")))

	p.unlocked_vehicles.clear()
	var uv: Variant = data.get("unlocked_vehicles", ["rally_fwd_junior"])
	if uv is Array:
		for item: Variant in (uv as Array):
			var sid: StringName = StringName(str(item))
			if not (sid in p.unlocked_vehicles):
				p.unlocked_vehicles.append(sid)
	if p.unlocked_vehicles.is_empty():
		p.unlocked_vehicles.append(&"rally_fwd_junior")

	if data.get("vehicle_tunings") is Dictionary:
		var vt: Dictionary = data["vehicle_tunings"] as Dictionary
		for vk: Variant in vt.keys():
			if vt[vk] is Dictionary:
				p.vehicle_tunings[str(vk)] = VehicleTuningSetup.from_dict(vt[vk] as Dictionary).to_dict()
	if data.get("vehicle_build_specs") is Dictionary:
		var vbs: Dictionary = data["vehicle_build_specs"] as Dictionary
		for bk: Variant in vbs.keys():
			if vbs[bk] is Dictionary:
				p.vehicle_build_specs[str(bk)] = VehicleBuildSpec.from_dict(vbs[bk] as Dictionary).to_dict()
	if data.get("career_events_completed") is Dictionary:
		var cec: Dictionary = data["career_events_completed"] as Dictionary
		for ek: Variant in cec.keys():
			p.career_events_completed[str(ek)] = clampi(int(cec[ek]), 1, 99)
	if data.get("stage_best_times_s") is Dictionary:
		p.stage_best_times_s = (data["stage_best_times_s"] as Dictionary).duplicate(true)
	if data.get("unlocked_achievements") is Array:
		for item: Variant in (data["unlocked_achievements"] as Array):
			var aid: String = str(item)
			if not aid.is_empty() and not (aid in p.unlocked_achievements):
				p.unlocked_achievements.append(aid)

	var tier_i: int = clampi(int(data.get("graphics_tier", int(RallyEnums.QualityTier.HIGH))), 0, 3)
	p.graphics_tier = tier_i as RallyEnums.QualityTier

	if data.get("audio_volumes") is Dictionary:
		for k: Variant in (data["audio_volumes"] as Dictionary).keys():
			p.audio_volumes[str(k)] = clampf(float(data["audio_volumes"][k]), 0.0, 1.0)
	if data.get("input_profile") is Dictionary:
		p.input_profile = (data["input_profile"] as Dictionary).duplicate(true)
	return p


func get_build_spec(vid: StringName) -> VehicleBuildSpec:
	var key: String = String(vid)
	if vehicle_build_specs.has(key) and vehicle_build_specs[key] is Dictionary:
		var spec: VehicleBuildSpec = VehicleBuildSpec.from_dict(vehicle_build_specs[key] as Dictionary)
		spec.vehicle_id = vid
		return spec
	if vehicle_tunings.has(key) and vehicle_tunings[key] is Dictionary:
		var setup: VehicleTuningSetup = VehicleTuningSetup.from_dict(vehicle_tunings[key] as Dictionary)
		return VehicleBuildSpec.from_tuning_setup(vid, setup)
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(vid)
	return VehicleBuildSpec.from_roster_entry(entry)


func set_build_spec(spec: VehicleBuildSpec) -> void:
	if spec == null:
		return
	var key: String = String(spec.vehicle_id)
	vehicle_build_specs[key] = spec.to_dict()
