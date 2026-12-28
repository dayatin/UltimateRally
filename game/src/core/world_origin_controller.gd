class_name WorldOriginController
extends Node

signal origin_shifted(offset: Vector3)

const REBASE_THRESHOLD_M: float = 500.0

var accumulated_world_offset: Vector3 = Vector3.ZERO
var rebase_count: int = 0


func check_and_rebase(focus_position: Vector3) -> Vector3:
	var horizontal: Vector3 = Vector3(focus_position.x, 0.0, focus_position.z)
	if horizontal.length() < REBASE_THRESHOLD_M:
		return Vector3.ZERO
	accumulated_world_offset += horizontal
	rebase_count += 1
	origin_shifted.emit(-horizontal)
	return -horizontal


func local_to_world(local_pos: Vector3) -> Vector3:
	return local_pos + accumulated_world_offset


func world_to_local(world_pos: Vector3) -> Vector3:
	return world_pos - accumulated_world_offset


func get_status() -> Dictionary:
	return {
		"accumulated_world_offset": accumulated_world_offset,
		"offset_length_m": accumulated_world_offset.length(),
		"rebase_count": rebase_count,
		"threshold_m": REBASE_THRESHOLD_M,
	}


func reset_origin() -> void:
	accumulated_world_offset = Vector3.ZERO
	rebase_count = 0
