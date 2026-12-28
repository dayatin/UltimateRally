class_name DamageState
extends RefCounted

var engine: float = 1.0
var transmission: float = 1.0
var suspension_fl: float = 1.0
var suspension_fr: float = 1.0
var suspension_rl: float = 1.0
var suspension_rr: float = 1.0
var tyre_fl: float = 1.0
var tyre_fr: float = 1.0
var tyre_rl: float = 1.0
var tyre_rr: float = 1.0
var body_front: float = 1.0
var body_rear: float = 1.0
var body_left: float = 1.0
var body_right: float = 1.0
var headlights: float = 1.0


func overall_integrity() -> float:
	var total: float = (
		engine + transmission
		+ suspension_fl + suspension_fr + suspension_rl + suspension_rr
		+ tyre_fl + tyre_fr + tyre_rl + tyre_rr
		+ body_front + body_rear + body_left + body_right + headlights
	)
	return clampf(total / 15.0, 0.0, 1.0)
