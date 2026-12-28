class_name WeatherState
extends RefCounted

enum WeatherType {
	CLEAR,
	OVERCAST,
	LIGHT_RAIN,
	HEAVY_RAIN,
	SNOWFALL,
	DENSE_FOG,
	DUST_STORM,
}

var weather_type: WeatherType = WeatherType.CLEAR
var rain_intensity: float = 0.0
var snow_intensity: float = 0.0
var dust_intensity: float = 0.0
var cloud_cover: float = 0.1
var fog_density_mult: float = 1.0
var surface_wetness: float = 0.0
var wind_vector: Vector3 = Vector3(2.0, 0.0, 1.0)


static func create_preset(w_type: WeatherType) -> WeatherState:
	var s: WeatherState = WeatherState.new()
	s.weather_type = w_type
	match w_type:
		WeatherType.CLEAR:
			s.rain_intensity = 0.0
			s.snow_intensity = 0.0
			s.cloud_cover = 0.10
			s.fog_density_mult = 1.0
			s.wind_vector = Vector3(2.5, 0.0, 1.0)
		WeatherType.OVERCAST:
			s.rain_intensity = 0.0
			s.snow_intensity = 0.0
			s.cloud_cover = 0.78
			s.fog_density_mult = 1.5
			s.wind_vector = Vector3(4.5, 0.0, 2.0)
		WeatherType.LIGHT_RAIN:
			s.rain_intensity = 0.45
			s.snow_intensity = 0.0
			s.cloud_cover = 0.85
			s.fog_density_mult = 2.0
			s.wind_vector = Vector3(6.5, 0.0, 3.0)
		WeatherType.HEAVY_RAIN:
			s.rain_intensity = 1.0
			s.snow_intensity = 0.0
			s.cloud_cover = 0.96
			s.fog_density_mult = 3.2
			s.wind_vector = Vector3(11.0, 0.0, 5.0)
		WeatherType.SNOWFALL:
			s.rain_intensity = 0.0
			s.snow_intensity = 0.85
			s.cloud_cover = 0.90
			s.fog_density_mult = 2.8
			s.wind_vector = Vector3(7.0, 0.0, -3.0)
		WeatherType.DENSE_FOG:
			s.rain_intensity = 0.0
			s.snow_intensity = 0.0
			s.cloud_cover = 0.88
			s.fog_density_mult = 5.5
			s.wind_vector = Vector3(1.5, 0.0, 0.5)
		WeatherType.DUST_STORM:
			s.rain_intensity = 0.0
			s.snow_intensity = 0.0
			s.dust_intensity = 0.90
			s.cloud_cover = 0.72
			s.fog_density_mult = 3.8
			s.wind_vector = Vector3(13.5, 0.0, 6.0)
	return s
