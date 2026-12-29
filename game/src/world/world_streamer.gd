class_name WorldStreamer
extends Node3D

signal chunk_activated(chunk_index: int)
signal chunk_recycled(chunk_index: int)

@export var world_seed: int = 1337
@export var chunks_ahead: int = 5
@export var chunks_behind: int = 2
@export var max_attachments_per_frame: int = 1
@export var max_in_flight_jobs: int = 3
@export var use_background_threads: bool = true
@export var build_collision_shapes: bool = true
@export var custom_biomes: Array[BiomeDefinition] = []
@export var closed_loop: bool = false
@export var loop_length_m: float = 0.0

var spline: RoadSplineGenerator
var terrain_builder: TerrainChunkBuilder
var current_distance_m: float = 0.0

var _active_chunks: Dictionary = {} # int -> TerrainChunkNode
var _pool: Array[TerrainChunkNode] = []
var _pending_jobs: Dictionary = {} # int -> Dictionary {task_id, result_box}
var _ready_queue: Array[Dictionary] = [] # [{chunk_data, prop_data}]
var _mutex: Mutex = Mutex.new()

var _total_chunks_built: int = 0
var _pool_reuses: int = 0
var _stale_jobs_dropped: int = 0
var _accumulated_origin_offset: Vector3 = Vector3.ZERO
var _last_min_chunk: int = 0
var _last_max_chunk: int = 0


func _ready() -> void:
	initialize_world(world_seed, custom_biomes)


func initialize_world(seed_value: int, biome_override: Array[BiomeDefinition] = []) -> void:
	_wait_all_pending_jobs()
	clear_all_chunks()

	world_seed = seed_value
	if not biome_override.is_empty():
		custom_biomes = biome_override
	spline = RoadSplineGenerator.new(world_seed, custom_biomes)
	if closed_loop and loop_length_m >= 1200.0:
		spline.configure_closed_loop(world_seed, loop_length_m, custom_biomes)
	terrain_builder = TerrainChunkBuilder.new(world_seed)
	current_distance_m = 0.0
	_total_chunks_built = 0
	_pool_reuses = 0
	_stale_jobs_dropped = 0
	_accumulated_origin_offset = Vector3.ZERO
	_last_min_chunk = 0
	_last_max_chunk = 0
	var start_biome: RallyEnums.BiomeType = spline.sample_at_distance(0.0).biome_id
	PbrMaterialFactory.prewarm_biome(start_biome)

	if WorldOrigin != null and not WorldOrigin.origin_shifted.is_connected(_on_origin_shifted):
		WorldOrigin.origin_shifted.connect(_on_origin_shifted)


func _exit_tree() -> void:
	_wait_all_pending_jobs()
	if WorldOrigin != null and WorldOrigin.origin_shifted.is_connected(_on_origin_shifted):
		WorldOrigin.origin_shifted.disconnect(_on_origin_shifted)


func _on_origin_shifted(offset: Vector3) -> void:
	_accumulated_origin_offset -= offset
	for key: Variant in _active_chunks.keys():
		var node: TerrainChunkNode = _active_chunks[key] as TerrainChunkNode
		if node != null:
			node.position += offset


func get_active_terrain_materials() -> Array[ShaderMaterial]:
	var mats: Array[ShaderMaterial] = []
	for key: Variant in _active_chunks.keys():
		var node: TerrainChunkNode = _active_chunks[key] as TerrainChunkNode
		if node != null:
			var m: ShaderMaterial = node.get_terrain_material()
			if m != null:
				mats.append(m)
	return mats


func get_wrapped_distance_m() -> float:
	if closed_loop and loop_length_m > 0.0:
		return fposmod(current_distance_m, loop_length_m)
	return current_distance_m


func update_for_focus(local_focus_pos: Vector3) -> void:
	if spline == null:
		initialize_world(world_seed)

	var world_focus: Vector3 = local_focus_pos + _accumulated_origin_offset
	current_distance_m = spline.project_position_to_distance(world_focus, current_distance_m, 160.0)
	var center_chunk: int = int(floor(current_distance_m / TerrainChunkBuilder.CHUNK_LENGTH_M))

	var min_chunk: int = (center_chunk - chunks_behind) if closed_loop else maxi(center_chunk - chunks_behind, 0)
	var max_chunk: int = center_chunk + chunks_ahead
	_last_min_chunk = min_chunk
	_last_max_chunk = max_chunk

	# Ensure spline is generated well ahead (covers +-120m valley/biome blend lookahead)
	# on the main thread before spawning worker jobs so workers only read existing samples.
	spline.ensure_generated_to(float(max_chunk + 4) * TerrainChunkBuilder.CHUNK_LENGTH_M)

	# 1. Recycle chunks behind retention window
	var to_unload: Array[int] = []
	for key: Variant in _active_chunks.keys():
		var cid: int = int(key)
		if cid < min_chunk or cid > max_chunk + 2:
			to_unload.append(cid)
	for cid: int in to_unload:
		_recycle_chunk(cid)

	# 2. Prune old spline samples only for open endless stages (closed loops wrap via fposmod across Lap 2/3)
	var prune_dist: float = float(maxi(min_chunk - 1, 0)) * TerrainChunkBuilder.CHUNK_LENGTH_M
	if not closed_loop and prune_dist > 0.0 and _pending_jobs.is_empty():
		spline.prune_before(prune_dist)

	# 3. Enqueue missing chunks in window (capped by max_in_flight_jobs to avoid mobile thread storms)
	for cid: int in range(min_chunk, max_chunk + 1):
		if _active_chunks.has(cid) or _pending_jobs.has(cid):
			continue
		if use_background_threads:
			if _pending_jobs.size() >= maxi(max_in_flight_jobs, 1):
				break
			_enqueue_async_chunk(cid)
		else:
			var c_data: TerrainChunkData = terrain_builder.build_chunk(cid, spline)
			var p_data: PropScatterData = PropScatterGenerator.generate_for_chunk(c_data, spline, world_seed)
			_attach_chunk(c_data, p_data)

	# 4. Poll completed background jobs and time-slice scene attachments
	if use_background_threads:
		_poll_async_jobs()
		_drain_ready_queue()


func _enqueue_async_chunk(chunk_index: int) -> void:
	var result_box: Dictionary = {"chunk": null, "props": null}
	var task_id: int = WorkerThreadPool.add_task(func() -> void:
		var c_data: TerrainChunkData = terrain_builder.build_chunk(chunk_index, spline)
		var p_data: PropScatterData = PropScatterGenerator.generate_for_chunk(c_data, spline, world_seed)
		_mutex.lock()
		result_box["chunk"] = c_data
		result_box["props"] = p_data
		_mutex.unlock()
	)
	_pending_jobs[chunk_index] = {"task_id": task_id, "result": result_box}


func _poll_async_jobs() -> void:
	var finished_ids: Array[int] = []
	for key: Variant in _pending_jobs.keys():
		var cid: int = int(key)
		var entry: Dictionary = _pending_jobs[cid] as Dictionary
		var tid: int = int(entry["task_id"])
		if WorkerThreadPool.is_task_completed(tid):
			WorkerThreadPool.wait_for_task_completion(tid)
			if cid < _last_min_chunk or cid > _last_max_chunk + 2:
				_stale_jobs_dropped += 1
			else:
				_mutex.lock()
				var res: Dictionary = entry["result"] as Dictionary
				_ready_queue.append(res)
				_mutex.unlock()
			finished_ids.append(cid)
	for cid: int in finished_ids:
		_pending_jobs.erase(cid)


func _drain_ready_queue() -> void:
	if _ready_queue.size() > 1:
		_ready_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ca: TerrainChunkData = a["chunk"] as TerrainChunkData
			var cb: TerrainChunkData = b["chunk"] as TerrainChunkData
			return (ca.chunk_index if ca != null else 0) < (cb.chunk_index if cb != null else 0)
		)
	var attached: int = 0
	while not _ready_queue.is_empty() and attached < max_attachments_per_frame:
		var item: Dictionary = _ready_queue.pop_front() as Dictionary
		var c_data: TerrainChunkData = item["chunk"] as TerrainChunkData
		var p_data: PropScatterData = item["props"] as PropScatterData
		if c_data == null:
			continue
		if c_data.chunk_index < _last_min_chunk or c_data.chunk_index > _last_max_chunk + 2:
			_stale_jobs_dropped += 1
			continue
		if not _active_chunks.has(c_data.chunk_index):
			_attach_chunk(c_data, p_data)
			attached += 1


func _attach_chunk(chunk_data: TerrainChunkData, prop_data: PropScatterData) -> void:
	var node: TerrainChunkNode
	if not _pool.is_empty():
		node = _pool.pop_back()
		_pool_reuses += 1
	else:
		node = TerrainChunkNode.new()
		add_child(node)

	node.apply_chunk_data(chunk_data, prop_data, _accumulated_origin_offset, build_collision_shapes)
	_active_chunks[chunk_data.chunk_index] = node
	_total_chunks_built += 1
	chunk_activated.emit(chunk_data.chunk_index)


func _recycle_chunk(chunk_index: int) -> void:
	if not _active_chunks.has(chunk_index):
		return
	var node: TerrainChunkNode = _active_chunks[chunk_index] as TerrainChunkNode
	_active_chunks.erase(chunk_index)
	if node != null:
		node.recycle_to_pool()
		_pool.append(node)
	chunk_recycled.emit(chunk_index)


func _wait_all_pending_jobs() -> void:
	for key: Variant in _pending_jobs.keys():
		var entry: Dictionary = _pending_jobs[key] as Dictionary
		WorkerThreadPool.wait_for_task_completion(int(entry["task_id"]))
	_pending_jobs.clear()
	_ready_queue.clear()


func clear_all_chunks() -> void:
	for key: Variant in _active_chunks.keys():
		var node: TerrainChunkNode = _active_chunks[key] as TerrainChunkNode
		if node != null:
			node.recycle_to_pool()
			_pool.append(node)
	_active_chunks.clear()


func get_metrics() -> Dictionary:
	return {
		"active_chunks": _active_chunks.size(),
		"pooled_chunks": _pool.size(),
		"pending_jobs": _pending_jobs.size(),
		"stale_jobs_dropped": _stale_jobs_dropped,
		"total_chunks_built": _total_chunks_built,
		"pool_reuses": _pool_reuses,
		"spline_cached_samples": spline.get_cached_sample_count() if spline != null else 0,
		"current_distance_m": current_distance_m,
		"accumulated_origin_offset": _accumulated_origin_offset,
	}


func get_collision_sync_status() -> Dictionary:
	var synced_count: int = 0
	var unsynced_chunks: Array[int] = []
	for key: Variant in _active_chunks.keys():
		var node: TerrainChunkNode = _active_chunks[key] as TerrainChunkNode
		if node != null and node.is_collision_synchronized():
			synced_count += 1
		else:
			unsynced_chunks.append(int(key))

	var leaked_pooled: int = 0
	for p_node: TerrainChunkNode in _pool:
		if p_node != null and not p_node.is_collision_disabled_and_cleared():
			leaked_pooled += 1

	return {
		"active_count": _active_chunks.size(),
		"synced_count": synced_count,
		"unsynced_chunks": unsynced_chunks,
		"leaked_pooled_collisions": leaked_pooled,
	}


## Computes a deterministic 64-bit digest of spline, terrain heightfield, and prop scatter
## for the given seed and chunk indices (useful for replay/multiplayer parity verification).
static func compute_world_digest(seed_value: int, chunk_indices: Array[int]) -> int:
	var sp: RoadSplineGenerator = RoadSplineGenerator.new(seed_value)
	var tb: TerrainChunkBuilder = TerrainChunkBuilder.new(seed_value)
	var h: int = -3750763034362895579 # FNV-1a 64-bit offset basis
	for cid: int in chunk_indices:
		var c_data: TerrainChunkData = tb.build_chunk(cid, sp)
		var p_data: PropScatterData = PropScatterGenerator.generate_for_chunk(c_data, sp, seed_value)
		h = _fnv_mix(h, cid)
		h = _fnv_mix(h, int(c_data.biome_id))
		h = _fnv_mix(h, int(c_data.dominant_surface))
		for v: Vector3 in c_data.vertices:
			h = _fnv_mix(h, int(round(v.x * 100.0)))
			h = _fnv_mix(h, int(round(v.y * 100.0)))
			h = _fnv_mix(h, int(round(v.z * 100.0)))
		h = _fnv_mix(h, p_data.total_instance_count())
		for xf: Transform3D in p_data.tree_transforms:
			h = _fnv_mix(h, int(round(xf.origin.x * 100.0)))
			h = _fnv_mix(h, int(round(xf.origin.y * 100.0)))
			h = _fnv_mix(h, int(round(xf.origin.z * 100.0)))
		for xf: Transform3D in p_data.rock_transforms:
			h = _fnv_mix(h, int(round(xf.origin.x * 100.0)))
			h = _fnv_mix(h, int(round(xf.origin.y * 100.0)))
			h = _fnv_mix(h, int(round(xf.origin.z * 100.0)))
	return h & 0x7FFFFFFFFFFFFFFF


static func _fnv_mix(h: int, value: int) -> int:
	return ((h ^ value) * 1099511628211) & 0x7FFFFFFFFFFFFFFF
