class_name AiDifficultyProfile
extends Resource

enum SkillTier {
	NOVICE,
	CLUBMAN,
	PRO,
	LEGEND,
}

const DRIVER_PERSONAS: Array[Dictionary] = [
	{"name": "M. Lindholm", "aggression": 0.72, "late_brake": 1.08, "line_bias": -0.18, "n2o_thresh": 0.30, "pace_off": 0.02},
	{"name": "K. Taniguchi", "aggression": 0.84, "late_brake": 1.12, "line_bias": 0.22, "n2o_thresh": 0.25, "pace_off": 0.03},
	{"name": "S. Moreau", "aggression": 0.56, "late_brake": 1.02, "line_bias": -0.08, "n2o_thresh": 0.40, "pace_off": 0.00},
	{"name": "D. Navarro", "aggression": 0.78, "late_brake": 1.10, "line_bias": 0.14, "n2o_thresh": 0.28, "pace_off": -0.01},
	{"name": "A. Petrov", "aggression": 0.65, "late_brake": 1.06, "line_bias": -0.26, "n2o_thresh": 0.35, "pace_off": -0.02},
	{"name": "L. Lindqvist", "aggression": 0.48, "late_brake": 0.96, "line_bias": 0.28, "n2o_thresh": 0.45, "pace_off": -0.03},
	{"name": "R. Almeida", "aggression": 0.88, "late_brake": 1.14, "line_bias": -0.12, "n2o_thresh": 0.22, "pace_off": 0.01},
	{"name": "J. McAllister", "aggression": 0.60, "late_brake": 1.04, "line_bias": 0.10, "n2o_thresh": 0.38, "pace_off": -0.04},
	{"name": "T. Kobayashi", "aggression": 0.90, "late_brake": 1.15, "line_bias": -0.30, "n2o_thresh": 0.20, "pace_off": 0.00},
	{"name": "E. Vance", "aggression": 0.52, "late_brake": 0.98, "line_bias": 0.18, "n2o_thresh": 0.42, "pace_off": -0.05},
	{"name": "P. Rossi", "aggression": 0.74, "late_brake": 1.09, "line_bias": -0.04, "n2o_thresh": 0.32, "pace_off": -0.02},
	{"name": "N. Okafor", "aggression": 0.68, "late_brake": 1.05, "line_bias": 0.26, "n2o_thresh": 0.34, "pace_off": -0.06},
]

@export var tier: SkillTier = SkillTier.CLUBMAN
@export var display_name: String = "Clubman"
@export var driver_name: String = "AI Rival"
@export_range(0.55, 1.02, 0.02) var pace_factor: float = 0.82
@export var lookahead_min_m: float = 12.0
@export var lookahead_speed_gain: float = 0.45
@export var steering_gain: float = 1.65
@export var brake_aggressiveness: float = 0.85
@export_range(0.20, 0.95, 0.02) var aggression: float = 0.55
@export_range(0.90, 1.18, 0.01) var late_braking_factor: float = 1.02
@export_range(-0.35, 0.35, 0.02) var preferred_line_bias: float = 0.0
@export_range(0.15, 0.80, 0.05) var nitrous_reserve_threshold: float = 0.35
@export var adaptive_enabled: bool = true

var _adaptive_multiplier: float = 1.0


static func create_for_tier(skill: SkillTier) -> AiDifficultyProfile:
	var p: AiDifficultyProfile = AiDifficultyProfile.new()
	p.tier = skill
	match skill:
		SkillTier.NOVICE:
			p.display_name = "Novice"
			p.pace_factor = 0.62
			p.brake_aggressiveness = 0.72
			p.steering_gain = 1.45
		SkillTier.CLUBMAN:
			p.display_name = "Clubman"
			p.pace_factor = 0.74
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


static func create_driver_persona(slot_idx: int, skill: SkillTier) -> AiDifficultyProfile:
	var p: AiDifficultyProfile = create_for_tier(skill)
	var meta: Dictionary = DRIVER_PERSONAS[absi(slot_idx) % DRIVER_PERSONAS.size()]
	p.driver_name = str(meta["name"])
	p.aggression = float(meta["aggression"])
	p.late_braking_factor = float(meta["late_brake"])
	p.preferred_line_bias = float(meta["line_bias"])
	p.nitrous_reserve_threshold = float(meta["n2o_thresh"])
	p.pace_factor = clampf(p.pace_factor + float(meta["pace_off"]), 0.55, 1.02)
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
