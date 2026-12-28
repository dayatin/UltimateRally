class_name LeaderboardStore
extends RefCounted

const MAX_ENTRIES_PER_BOARD: int = 20

var _boards: Dictionary = {} # board_id (String) -> Array[Dictionary]


func submit_result(
	board_id: String,
	player_name: String,
	vehicle_id: StringName,
	total_time_s: float,
	score: int,
	higher_score_wins: bool = false,
	verified: bool = true
) -> int:
	if board_id.is_empty() or not is_finite(total_time_s) or total_time_s <= 0.0:
		return -1
	if not _boards.has(board_id):
		_boards[board_id] = []
	var list: Array = _boards[board_id] as Array
	var entry: Dictionary = {
		"player": player_name.substr(0, 24),
		"vehicle_id": String(vehicle_id),
		"time_s": total_time_s,
		"score": maxi(score, 0),
		"verified": verified,
	}
	list.append(entry)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if higher_score_wins:
			return int(a["score"]) > int(b["score"])
		return float(a["time_s"]) < float(b["time_s"])
	)
	while list.size() > MAX_ENTRIES_PER_BOARD:
		list.pop_back()
	return list.find(entry) + 1 if list.has(entry) else -1


func get_board(board_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _boards.has(board_id):
		return out
	for item: Variant in (_boards[board_id] as Array):
		out.append((item as Dictionary).duplicate(true))
	return out


func to_dict() -> Dictionary:
	return _boards.duplicate(true)


static func from_dict(data: Dictionary) -> LeaderboardStore:
	var store: LeaderboardStore = LeaderboardStore.new()
	for k: Variant in data.keys():
		var bid: String = str(k)
		if not (data[k] is Array):
			continue
		var list: Array = []
		for item: Variant in (data[k] as Array):
			if item is Dictionary:
				var d: Dictionary = item as Dictionary
				list.append({
					"player": str(d.get("player", "Driver")).substr(0, 24),
					"vehicle_id": str(d.get("vehicle_id", "rally_fwd_junior")),
					"time_s": maxf(float(d.get("time_s", 0.0)), 0.01),
					"score": maxi(int(d.get("score", 0)), 0),
					"verified": bool(d.get("verified", false)),
				})
		store._boards[bid] = list.slice(0, MAX_ENTRIES_PER_BOARD)
	return store
