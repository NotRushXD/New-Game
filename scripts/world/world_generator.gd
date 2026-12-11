class_name WorldGenerator
extends RefCounted

var _noise_base: FastNoiseLite
var _noise_detail: FastNoiseLite
var _continents: Array = []
var _biomes: Dictionary = {}
var _chunk_size: float = 32.0
var _world_radius_meters: float = 512.0
var _water_level: float = -0.6

func _init(seed_value: int, config: Dictionary) -> void:
	_chunk_size = float(config.get("chunk_size_meters", 32.0))
	var radius_chunks := int(config.get("world_radius_chunks", 16))
	_world_radius_meters = float(radius_chunks) * _chunk_size
	_water_level = float(config.get("water_level", -0.6))
	_continents = config.get("continents", [])
	_biomes = config.get("biomes", {})

	_noise_base = FastNoiseLite.new()
	_noise_base.seed = seed_value
	_noise_base.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_base.frequency = 0.012
	_noise_base.fractal_octaves = 3

	_noise_detail = FastNoiseLite.new()
	_noise_detail.seed = seed_value + 1337
	_noise_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise_detail.frequency = 0.045
	_noise_detail.fractal_octaves = 2

func get_region_info(wx: float, wz: float) -> Dictionary:
	var best_continent := "Verdania"
	var best_country := "Blossom Vale"
	var best_biome := "temperate"
	var best_dist := INF

	for cont in _continents:
		var countries: Array = cont.get("countries", [])
		for c in countries:
			var center: Array = c.get("center", [0.0, 0.0])
			var dx := wx - float(center[0])
			var dz := wz - float(center[1])
			var d := dx * dx + dz * dz
			if d < best_dist:
				best_dist = d
				best_continent = str(cont.get("name", "Verdania"))
				best_country = str(c.get("name", "Blossom Vale"))
				best_biome = str(c.get("biome", "temperate"))

	return {
		"continent": best_continent,
		"country": best_country,
		"biome": best_biome
	}

func get_biome_data(biome_id: String) -> Dictionary:
	return _biomes.get(biome_id, _biomes.get("temperate", {}))

func get_height(wx: float, wz: float) -> float:
	var region := get_region_info(wx, wz)
	var bdata := get_biome_data(region["biome"])
	var elev_scale := float(bdata.get("elevation_scale", 3.5))

	var dist_from_origin := Vector2(wx, wz).length()
	var edge_t := clampf((dist_from_origin - (_world_radius_meters * 0.78)) / (_world_radius_meters * 0.22), 0.0, 1.0)

	var n := _noise_base.get_noise_2d(wx, wz) * 0.75 + _noise_detail.get_noise_2d(wx, wz) * 0.25
	var raw_h := (n + 0.35) * elev_scale
	# Gentle terracing for stylized isometric plateaus
	var terrace := floorf(raw_h * 1.25) / 1.25
	var blended := lerpf(raw_h, terrace, 0.45)

	# Keep starting spawn area around (-160, -100) flat and welcoming
	var spawn_dist := Vector2(wx + 160.0, wz + 100.0).length()
	if spawn_dist < 18.0:
		var flat_t := clampf(spawn_dist / 18.0, 0.0, 1.0)
		blended = lerpf(1.2, blended, flat_t)

	return lerpf(blended, _water_level - 2.2, edge_t)
