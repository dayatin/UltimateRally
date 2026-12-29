class_name TrackConfig
extends Resource

@export var event_id: StringName = &"club_forest_rally"
@export var track_id: StringName = &"track_forest_gravel_open"
@export var display_name: String = "Forest Gravel Open"
@export var tier: int = 1
@export var biome: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL
@export var lock_single_biome: bool = true
@export var world_seed: int = 10101
@export var length_m: float = 2500.0
@export var default_laps: int = 1
@export var weather: WeatherState.WeatherType = WeatherState.WeatherType.CLEAR
@export var time_of_day_hour: float = 11.5
@export var ai_skill: AiDifficultyProfile.SkillTier = AiDifficultyProfile.SkillTier.NOVICE
@export var primary_surface_label: String = "Gravel / Mud"
@export var difficulty_label: String = "Novice"
@export var weather_label: String = "Clear"
@export var recommended_vehicle_id: StringName = &"rally_fwd_junior"
@export var preview_path: String = "res://assets/previews/track_forest_gravel.png"
@export var rewards: Dictionary = {1: 8000, 2: 5000, 3: 3000, 4: 1500}


static func get_championship_tracks() -> Array[TrackConfig]:
	var t1: TrackConfig = TrackConfig.new()
	t1.event_id = &"club_forest_rally"
	t1.track_id = &"track_forest_gravel_open"
	t1.display_name = "Forest Gravel Open"
	t1.tier = 1
	t1.biome = RallyEnums.BiomeType.FOREST_GRAVEL
	t1.lock_single_biome = true
	t1.world_seed = 10101
	t1.length_m = 2500.0
	t1.weather = WeatherState.WeatherType.CLEAR
	t1.time_of_day_hour = 11.0
	t1.ai_skill = AiDifficultyProfile.SkillTier.NOVICE
	t1.primary_surface_label = "Gravel / Mud"
	t1.difficulty_label = "Novice"
	t1.weather_label = "Clear Morning"
	t1.recommended_vehicle_id = &"rally_fwd_junior"
	t1.preview_path = "res://assets/previews/track_forest_gravel.png"
	t1.rewards = {1: 8000, 2: 5000, 3: 3000, 4: 1500}

	var t2: TrackConfig = TrackConfig.new()
	t2.event_id = &"alpine_tarmac_cup"
	t2.track_id = &"track_alpine_tarmac_cup"
	t2.display_name = "Alpine Tarmac Cup"
	t2.tier = 2
	t2.biome = RallyEnums.BiomeType.ALPINE_PASS
	t2.lock_single_biome = true
	t2.world_seed = 20202
	t2.length_m = 3500.0
	t2.weather = WeatherState.WeatherType.LIGHT_RAIN
	t2.time_of_day_hour = 16.5
	t2.ai_skill = AiDifficultyProfile.SkillTier.CLUBMAN
	t2.primary_surface_label = "Tarmac / Wet Asphalt"
	t2.difficulty_label = "Clubman"
	t2.weather_label = "Light Rain"
	t2.recommended_vehicle_id = &"rally_rwd_classic"
	t2.preview_path = "res://assets/previews/track_alpine_tarmac.png"
	t2.rewards = {1: 15000, 2: 9500, 3: 6000, 4: 2500}

	var t3: TrackConfig = TrackConfig.new()
	t3.event_id = &"desert_canyon_raid"
	t3.track_id = &"track_desert_canyon_raid"
	t3.display_name = "Desert Canyon Raid"
	t3.tier = 3
	t3.biome = RallyEnums.BiomeType.DESERT_CANYON
	t3.lock_single_biome = true
	t3.world_seed = 30303
	t3.length_m = 4500.0
	t3.weather = WeatherState.WeatherType.CLEAR
	t3.time_of_day_hour = 15.2
	t3.ai_skill = AiDifficultyProfile.SkillTier.PRO
	t3.primary_surface_label = "Sand / Hardpack"
	t3.difficulty_label = "Pro"
	t3.weather_label = "Hot & Dusty"
	t3.recommended_vehicle_id = &"rally_awd_group_a"
	t3.preview_path = "res://assets/previews/track_desert_canyon.png"
	t3.rewards = {1: 25000, 2: 16000, 3: 10000, 4: 4000}

	var t4: TrackConfig = TrackConfig.new()
	t4.event_id = &"nordic_ice_masters"
	t4.track_id = &"track_nordic_snow_masters"
	t4.display_name = "Nordic Snow Masters"
	t4.tier = 4
	t4.biome = RallyEnums.BiomeType.NORDIC_SNOW
	t4.lock_single_biome = true
	t4.world_seed = 40404
	t4.length_m = 5500.0
	t4.weather = WeatherState.WeatherType.SNOWFALL
	t4.time_of_day_hour = 10.2
	t4.ai_skill = AiDifficultyProfile.SkillTier.LEGEND
	t4.primary_surface_label = "Snow / Black Ice"
	t4.difficulty_label = "Legend"
	t4.weather_label = "Snowfall"
	t4.recommended_vehicle_id = &"rally_awd_wrc"
	t4.preview_path = "res://assets/previews/track_nordic_snow.png"
	t4.rewards = {1: 45000, 2: 28000, 3: 18000, 4: 7500}

	return [t1, t2, t3, t4]


static func get_additional_tracks() -> Array[TrackConfig]:
	var t5: TrackConfig = TrackConfig.new()
	t5.event_id = &"volcanic_ash_rally"
	t5.track_id = &"track_volcanic_ash_rally"
	t5.display_name = "Volcanic Ash Rally"
	t5.tier = 5
	t5.biome = RallyEnums.BiomeType.VOLCANIC_ASH
	t5.lock_single_biome = true
	t5.world_seed = 50505
	t5.length_m = 4800.0
	t5.weather = WeatherState.WeatherType.OVERCAST
	t5.time_of_day_hour = 17.6
	t5.ai_skill = AiDifficultyProfile.SkillTier.PRO
	t5.primary_surface_label = "Volcanic Ash / Basalt"
	t5.difficulty_label = "Pro"
	t5.weather_label = "Ash Haze"
	t5.recommended_vehicle_id = &"rally_awd_group_a"
	t5.preview_path = "res://assets/previews/track_volcanic_ash.png"
	t5.rewards = {1: 32000, 2: 20000, 3: 12000, 4: 5000}

	var t6: TrackConfig = TrackConfig.new()
	t6.event_id = &"tropical_rainforest_rally"
	t6.track_id = &"track_tropical_rainforest_rally"
	t6.display_name = "Tropical Rainforest Rally"
	t6.tier = 6
	t6.biome = RallyEnums.BiomeType.TROPICAL_RAINFOREST
	t6.lock_single_biome = true
	t6.world_seed = 60606
	t6.length_m = 4200.0
	t6.weather = WeatherState.WeatherType.HEAVY_RAIN
	t6.time_of_day_hour = 13.8
	t6.ai_skill = AiDifficultyProfile.SkillTier.PRO
	t6.primary_surface_label = "Deep Mud / Wet Earth"
	t6.difficulty_label = "Pro"
	t6.weather_label = "Heavy Rain"
	t6.recommended_vehicle_id = &"rally_awd_group_a"
	t6.preview_path = "res://assets/previews/track_tropical_rainforest.png"
	t6.rewards = {1: 34000, 2: 21000, 3: 13000, 4: 5500}

	var t7: TrackConfig = TrackConfig.new()
	t7.event_id = &"coastal_cliff_rally"
	t7.track_id = &"track_coastal_cliff_rally"
	t7.display_name = "Coastal Cliff Rally"
	t7.tier = 7
	t7.biome = RallyEnums.BiomeType.COASTAL_CLIFF
	t7.lock_single_biome = true
	t7.world_seed = 70707
	t7.length_m = 4600.0
	t7.weather = WeatherState.WeatherType.OVERCAST
	t7.time_of_day_hour = 15.8
	t7.ai_skill = AiDifficultyProfile.SkillTier.PRO
	t7.primary_surface_label = "Coastal Tarmac / Grit"
	t7.difficulty_label = "Pro"
	t7.weather_label = "Sea Mist"
	t7.recommended_vehicle_id = &"rally_rwd_classic"
	t7.preview_path = "res://assets/previews/track_coastal_cliff.png"
	t7.rewards = {1: 36000, 2: 22000, 3: 14000, 4: 6000}

	var t8: TrackConfig = TrackConfig.new()
	t8.event_id = &"autumn_highland_rally"
	t8.track_id = &"track_autumn_highland_rally"
	t8.display_name = "Autumn Highland Rally"
	t8.tier = 8
	t8.biome = RallyEnums.BiomeType.AUTUMN_HIGHLAND
	t8.lock_single_biome = true
	t8.world_seed = 80808
	t8.length_m = 4400.0
	t8.weather = WeatherState.WeatherType.OVERCAST
	t8.time_of_day_hour = 16.0
	t8.ai_skill = AiDifficultyProfile.SkillTier.PRO
	t8.primary_surface_label = "Gravel / Fallen Leaves"
	t8.difficulty_label = "Pro"
	t8.weather_label = "Highland Mist"
	t8.recommended_vehicle_id = &"rally_awd_group_a"
	t8.preview_path = "res://assets/previews/track_autumn_highland.png"
	t8.rewards = {1: 38000, 2: 24000, 3: 15000, 4: 6500}

	var t9: TrackConfig = TrackConfig.new()
	t9.event_id = &"night_mountain_rally"
	t9.track_id = &"track_night_mountain_rally"
	t9.display_name = "Night Mountain Rally"
	t9.tier = 9
	t9.biome = RallyEnums.BiomeType.NIGHT_MOUNTAIN
	t9.lock_single_biome = true
	t9.world_seed = 90909
	t9.length_m = 5000.0
	t9.weather = WeatherState.WeatherType.CLEAR
	t9.time_of_day_hour = 22.8
	t9.ai_skill = AiDifficultyProfile.SkillTier.LEGEND
	t9.primary_surface_label = "Tarmac / Mountain Pass"
	t9.difficulty_label = "Legend"
	t9.weather_label = "Clear Night"
	t9.recommended_vehicle_id = &"rally_awd_wrc"
	t9.preview_path = "res://assets/previews/track_night_mountain.png"
	t9.rewards = {1: 42000, 2: 26000, 3: 16500, 4: 7000}

	var t10: TrackConfig = TrackConfig.new()
	t10.event_id = &"savannah_dirt_rally"
	t10.track_id = &"track_savannah_dirt_rally"
	t10.display_name = "Savannah Dirt Rally"
	t10.tier = 10
	t10.biome = RallyEnums.BiomeType.SAVANNAH_DIRT
	t10.lock_single_biome = true
	t10.world_seed = 101010
	t10.length_m = 5200.0
	t10.weather = WeatherState.WeatherType.CLEAR
	t10.time_of_day_hour = 14.5
	t10.ai_skill = AiDifficultyProfile.SkillTier.PRO
	t10.primary_surface_label = "Red Dirt / Hardpack"
	t10.difficulty_label = "Pro"
	t10.weather_label = "Hot & Dry"
	t10.recommended_vehicle_id = &"rally_awd_group_a"
	t10.preview_path = "res://assets/previews/track_savannah_dirt.png"
	t10.rewards = {1: 40000, 2: 25000, 3: 15500, 4: 6800}

	var t11: TrackConfig = TrackConfig.new()
	t11.event_id = &"new_york_city_gp"
	t11.track_id = &"track_new_york_city_gp"
	t11.display_name = "New York City Grand Prix"
	t11.tier = 11
	t11.biome = RallyEnums.BiomeType.NEW_YORK_CITY
	t11.lock_single_biome = true
	t11.world_seed = 111111
	t11.length_m = 4800.0
	t11.default_laps = 3
	t11.weather = WeatherState.WeatherType.CLEAR
	t11.time_of_day_hour = 13.8
	t11.ai_skill = AiDifficultyProfile.SkillTier.PRO
	t11.primary_surface_label = "Urban Tarmac (16.8m)"
	t11.difficulty_label = "Pro"
	t11.weather_label = "Golden Hour"
	t11.recommended_vehicle_id = &"rally_awd_wrc"
	t11.preview_path = "res://assets/previews/track_alpine_tarmac.png"
	t11.rewards = {1: 50000, 2: 32000, 3: 20000, 4: 8500}

	var t12: TrackConfig = TrackConfig.new()
	t12.event_id = &"desert_city_mirage"
	t12.track_id = &"track_desert_city_mirage"
	t12.display_name = "Desert City Mirage"
	t12.tier = 12
	t12.biome = RallyEnums.BiomeType.DESERT_CITY
	t12.lock_single_biome = true
	t12.world_seed = 121212
	t12.length_m = 5200.0
	t12.default_laps = 3
	t12.weather = WeatherState.WeatherType.CLEAR
	t12.time_of_day_hour = 14.5
	t12.ai_skill = AiDifficultyProfile.SkillTier.LEGEND
	t12.primary_surface_label = "Boulevard Tarmac / Sand"
	t12.difficulty_label = "Legend"
	t12.weather_label = "Desert Sun"
	t12.recommended_vehicle_id = &"rally_dune_raider"
	t12.preview_path = "res://assets/previews/track_desert_canyon.png"
	t12.rewards = {1: 55000, 2: 35000, 3: 22000, 4: 9500}

	var t13: TrackConfig = TrackConfig.new()
	t13.event_id = &"russian_city_winter_gp"
	t13.track_id = &"track_russian_city_winter_gp"
	t13.display_name = "Russian City Winter GP"
	t13.tier = 13
	t13.biome = RallyEnums.BiomeType.RUSSIAN_CITY
	t13.lock_single_biome = true
	t13.world_seed = 131313
	t13.length_m = 5400.0
	t13.default_laps = 3
	t13.weather = WeatherState.WeatherType.CLEAR
	t13.time_of_day_hour = 11.8
	t13.ai_skill = AiDifficultyProfile.SkillTier.LEGEND
	t13.primary_surface_label = "Winter Tarmac / Snow"
	t13.difficulty_label = "Legend"
	t13.weather_label = "Light Snow"
	t13.recommended_vehicle_id = &"rally_awd_wrc"
	t13.preview_path = "res://assets/previews/track_nordic_snow.png"
	t13.rewards = {1: 60000, 2: 38000, 3: 24000, 4: 10000}

	return [t5, t6, t7, t8, t9, t10, t11, t12, t13]


static func get_all_tracks() -> Array[TrackConfig]:
	var all_tracks: Array[TrackConfig] = get_championship_tracks()
	all_tracks.append_array(get_additional_tracks())
	return all_tracks


static func get_track_by_event_id(id: StringName) -> TrackConfig:
	for tc: TrackConfig in get_all_tracks():
		if tc.event_id == id:
			return tc
	return null


static func get_track_by_id(tid: StringName) -> TrackConfig:
	for tc: TrackConfig in get_all_tracks():
		if tc.track_id == tid:
			return tc
	return null


func to_event_dict() -> Dictionary:
	return {
		"id": event_id,
		"track_id": track_id,
		"name": display_name,
		"tier": tier,
		"biome": biome,
		"lock_single_biome": lock_single_biome,
		"weather": weather,
		"time_of_day_hour": time_of_day_hour,
		"length_m": length_m,
		"default_laps": default_laps,
		"seed": world_seed,
		"ai_skill": ai_skill,
		"surface_label": primary_surface_label,
		"difficulty_label": difficulty_label,
		"weather_label": weather_label,
		"recommended_vehicle_id": recommended_vehicle_id,
		"preview_path": preview_path,
		"rewards": rewards.duplicate(),
	}


static func from_event_dict(ev: Dictionary) -> TrackConfig:
	var tc: TrackConfig = TrackConfig.new()
	tc.event_id = ev.get("id", &"club_forest_rally") as StringName
	tc.track_id = ev.get("track_id", StringName("track_" + String(tc.event_id))) as StringName
	tc.display_name = str(ev.get("name", "Rally Stage"))
	tc.tier = int(ev.get("tier", 1))
	tc.biome = int(ev.get("biome", int(RallyEnums.BiomeType.FOREST_GRAVEL))) as RallyEnums.BiomeType
	tc.lock_single_biome = bool(ev.get("lock_single_biome", true))
	tc.weather = int(ev.get("weather", int(WeatherState.WeatherType.CLEAR))) as WeatherState.WeatherType
	tc.time_of_day_hour = float(ev.get("time_of_day_hour", 11.5))
	tc.length_m = float(ev.get("length_m", 2500.0))
	tc.default_laps = maxi(int(ev.get("default_laps", 1)), 1)
	tc.world_seed = int(ev.get("seed", 10101))
	tc.ai_skill = int(ev.get("ai_skill", int(AiDifficultyProfile.SkillTier.CLUBMAN))) as AiDifficultyProfile.SkillTier
	tc.primary_surface_label = str(ev.get("surface_label", "Gravel"))
	tc.difficulty_label = str(ev.get("difficulty_label", "Clubman"))
	tc.weather_label = str(ev.get("weather_label", "Clear"))
	tc.recommended_vehicle_id = ev.get("recommended_vehicle_id", &"rally_fwd_junior") as StringName
	tc.preview_path = str(ev.get("preview_path", ""))
	if ev.has("rewards") and ev["rewards"] is Dictionary:
		tc.rewards = (ev["rewards"] as Dictionary).duplicate()
	return tc
