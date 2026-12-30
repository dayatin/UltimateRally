class_name StageLaunchConfig
extends Object

static var event_id: StringName = &"endless_default"
static var track_id: StringName = &"endless_horizon"
static var race_mode: RaceModeController.RaceMode = RaceModeController.RaceMode.ENDLESS_HORIZON
static var world_seed: int = 2026
static var stage_length_m: float = 3000.0
static var target_laps: int = 1
static var biome: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL
static var lock_single_biome: bool = false
static var time_of_day_hour: float = 10.5
static var weather_type: WeatherState.WeatherType = WeatherState.WeatherType.CLEAR
static var ai_skill: AiDifficultyProfile.SkillTier = AiDifficultyProfile.SkillTier.CLUBMAN
static var ai_opponent_count: int = 3
static var active_track: TrackConfig = null
static var player_build_spec: VehicleBuildSpec = null
static var traffic_enabled: bool = false


static func set_player_build_spec(spec: VehicleBuildSpec) -> void:
	player_build_spec = spec


static func configure_endless(seed_val: int = 2026) -> void:
	event_id = &"endless_default"
	track_id = &"endless_horizon"
	race_mode = RaceModeController.RaceMode.ENDLESS_HORIZON
	world_seed = seed_val
	stage_length_m = 3000.0
	target_laps = 1
	biome = RallyEnums.BiomeType.FOREST_GRAVEL
	lock_single_biome = false
	time_of_day_hour = 10.5
	weather_type = WeatherState.WeatherType.CLEAR
	ai_skill = AiDifficultyProfile.SkillTier.CLUBMAN
	ai_opponent_count = 3
	active_track = null
	traffic_enabled = false


static func configure_track(tc: TrackConfig) -> void:
	if tc == null:
		configure_endless()
		return
	active_track = tc
	event_id = tc.event_id
	track_id = tc.track_id
	race_mode = RaceModeController.RaceMode.STAGE_RALLY
	world_seed = tc.world_seed
	stage_length_m = tc.length_m
	target_laps = maxi(tc.default_laps, 1)
	biome = tc.biome
	lock_single_biome = tc.lock_single_biome
	time_of_day_hour = tc.time_of_day_hour
	weather_type = tc.weather
	ai_skill = tc.ai_skill
	var is_gp_circuit: bool = (
		tc.biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or tc.biome == RallyEnums.BiomeType.DESERT_CITY
		or tc.biome == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	ai_opponent_count = (AiRaceCoordinator.MAX_GRID_CARS_DESKTOP - 1) if is_gp_circuit else 3


static func configure_career_event(ev: Dictionary) -> void:
	configure_track(TrackConfig.from_event_dict(ev))


static func configure_mode(mode: RaceModeController.RaceMode, length_m: float = 3500.0, seed_val: int = 2026) -> void:
	configure_endless(seed_val)
	race_mode = mode
	stage_length_m = maxf(length_m, 1000.0)
	match mode:
		RaceModeController.RaceMode.TIME_TRIAL:
			event_id = &"time_trial_default"
			track_id = &"time_trial_alpine"
			biome = RallyEnums.BiomeType.ALPINE_PASS
			lock_single_biome = true
			ai_opponent_count = 0
		RaceModeController.RaceMode.DRIFT_ATTACK:
			event_id = &"drift_attack_default"
			track_id = &"drift_attack_forest"
			biome = RallyEnums.BiomeType.FOREST_GRAVEL
			lock_single_biome = true
			ai_opponent_count = 0
		RaceModeController.RaceMode.HILL_CLIMB:
			event_id = &"hill_climb_default"
			track_id = &"hill_climb_alpine"
			biome = RallyEnums.BiomeType.ALPINE_PASS
			lock_single_biome = true
			ai_opponent_count = 0
		RaceModeController.RaceMode.FREE_ROAM:
			event_id = &"free_roam_default"
			track_id = &"free_roam_endless"
			lock_single_biome = false
			ai_opponent_count = 0
			traffic_enabled = true
