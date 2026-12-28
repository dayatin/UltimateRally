class_name AiDifficultyProfile
extends Resource

enum SkillTier {
	NOVICE,
	CLUBMAN,
	PRO,
	LEGEND,
}

@export var tier: SkillTier = SkillTier.CLUBMAN
@export var display_name: String = "Clubman"
@export_range(0.55, 1.02, 0.02) var pace_factor: float = 0.82
@export var lookahead_min_m: float = 12.0
@export var lookahead_speed_gain: float = 0.45
@export var steering_gain: float = 1.65
@export var brake_aggressiveness: float = 0.85
@export var adaptive_enabled: bool = true

var _adaptive_multiplier: float = 1.0


static func create_for_tier(skill: SkillTier) -> AiDifficultyProfile:
	var p: AiDifficultyProfile = AiDifficultyProfile.new()
	p.tier = skill
	match skill:
		SkillTier.NOVICE:
			p.display_name = "Novice"
			p.pace_factor = 0.68
			p.brake_aggressiveness = 0.72
			p.steering_gain = 1.45
		SkillTier.CLUBMAN:
			p.display_name = "Clubman"
			p.pace_factor = 0.82
			p.brake_aggressiveness = 0.85
			p.steering_gain = 1.65
		SkillTier.PRO:
			p.display_name = "Pro"
			p.pace_factor = 0.92
			p.brake_aggressiveness = 0.95
			p.steering_gain = 1.85
		SkillTier.LEGEND:
			p.display_name = "Legend"
			p.pace_factor = 0.99
			p.brake_aggressiveness = 1.0
			p.steering_gain = 2.0
	return p


func update_adaptive_pace(gap_ahead_of_player_m: float, delta: float) -> void:
	if not adaptive_enabled:
		_adaptive_multiplier = 1.0
		return
	var dt: float = maxf(delta, 0.0)
	var deadzone_m: float = 25.0
	var target_mult: float = 1.0
	if absf(gap_ahead_of_player_m) > deadzone_m:
		var effective_gap: float = gap_ahead_of_player_m - signf(gap_ahead_of_player_m) * deadzone_m
		var strength: float = 0.14
		match tier:
			SkillTier.NOVICE: strength = 0.18
			SkillTier.CLUBMAN: strength = 0.14
			SkillTier.PRO: strength = 0.11
			SkillTier.LEGEND: strength = 0.08
		# Positive gap = AI ahead of player -> ease gently; negative = AI behind -> push cleanly within physical bounds
		target_mult = clampf(1.0 - (effective_gap / 350.0) * strength, 0.78, 1.05)
	var rate: float = 0.16 if target_mult > _adaptive_multiplier else 0.10
	_adaptive_multiplier = move_toward(_adaptive_multiplier, target_mult, rate * dt)


func effective_pace_factor() -> float:
	return clampf(pace_factor * _adaptive_multiplier, 0.50, 1.02)


func get_adaptive_multiplier() -> float:
	return _adaptive_multiplier


func reset_adaptive() -> void:
	_adaptive_multiplier = 1.0
