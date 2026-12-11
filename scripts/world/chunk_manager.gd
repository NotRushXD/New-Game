class_name ChunkManager
extends Node3D

@export var player_path: NodePath

var _generator: WorldGenerator
var _chunk_size: float = 32.0
var _grid_res: int = 16
var _load_radius: int = 2
var _water_level: float = -0.6

var _loaded_chunks: Dictionary = {}
var _pending_coords: Array[Vector2i] = []
var _last_player_chunk: Vector2i = Vector2i(999999, 999999)
var _player: Node3D = null

func _ready() -> void:
	var cfg := GameState.world_config
	_chunk_size = float(cfg.get("chunk_size_meters", 32.0))
	_grid_res = int(cfg.get("chunk_grid_resolution", 16))
	_load_radius = int(cfg.get("load_radius_chunks", 2))
	_water_level = float(cfg.get("water_level", -0.6))
	_generator = WorldGenerator.new(GameState.world_seed, cfg)

	if player_path != NodePath():
		_player = get_node_or_null(player_path)

	if _player != null:
		var start_pos := _player.global_position
		var h := _generator.get_height(start_pos.x, start_pos.z)
		_player.global_position.y = maxf(h + 1.2, _water_level + 1.5)
		_update_chunks_around_player(true)

func _process(_delta: float) -> void:
	if _player == null:
		return

	var p := _player.global_position
	var region := _generator.get_region_info(p.x, p.z)
	GameState.current_continent = region["continent"]
	GameState.current_country = region["country"]
	GameState.current_biome = region["biome"]
	GameState.player_world_position = p

	var cx := int(floorf(p.x / _chunk_size))
	var cz := int(floorf(p.z / _chunk_size))
	var current_chunk := Vector2i(cx, cz)
	if current_chunk != _last_player_chunk:
		_last_player_chunk = current_chunk
		_update_chunks_around_player(false)

	# Build up to 1 queued chunk per frame to keep mobile FPS smooth
	if not _pending_coords.is_empty():
		var next_coord: Vector2i = _pending_coords.pop_front()
		if not _loaded_chunks.has(next_coord):
			_spawn_chunk(next_coord)

func _update_chunks_around_player(immediate: bool) -> void:
	var p := _player.global_position
	var cx := int(floorf(p.x / _chunk_size))
	var cz := int(floorf(p.z / _chunk_size))
	var desired: Dictionary = {}

	for dz in range(-_load_radius, _load_radius + 1):
		for dx in range(-_load_radius, _load_radius + 1):
			var coord := Vector2i(cx + dx, cz + dz)
			desired[coord] = true
			if not _loaded_chunks.has(coord) and not _pending_coords.has(coord):
				if immediate and absi(dx) <= 1 and absi(dz) <= 1:
					_spawn_chunk(coord)
				else:
					_pending_coords.append(coord)

	# Unload distant chunks with 1-chunk hysteresis
	var unload_radius := _load_radius + 1
	var to_remove: Array[Vector2i] = []
	for key in _loaded_chunks.keys():
		var c: Vector2i = key
		if absi(c.x - cx) > unload_radius or absi(c.y - cz) > unload_radius:
			to_remove.append(c)

	for c in to_remove:
		var node: Node = _loaded_chunks[c]
		_loaded_chunks.erase(c)
		node.queue_free()

func _spawn_chunk(coord: Vector2i) -> void:
	var chunk := WorldChunk.new()
	add_child(chunk)
	chunk.build(coord, _generator, _chunk_size, _grid_res, _water_level)
	_loaded_chunks[coord] = chunk
