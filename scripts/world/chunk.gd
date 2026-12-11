class_name WorldChunk
extends Node3D

var chunk_coord: Vector2i = Vector2i.ZERO

var _mesh_instance: MeshInstance3D
var _static_body: StaticBody3D
var _collision_shape: CollisionShape3D
var _water_mesh: MeshInstance3D

static var _water_material: ShaderMaterial = null
static var _stone_material: StandardMaterial3D = null
static var _biome_materials: Dictionary = {}

func build(coord: Vector2i, gen: WorldGenerator, chunk_size: float, grid_res: int, water_level: float) -> void:
	chunk_coord = coord
	position = Vector3(float(coord.x) * chunk_size, 0.0, float(coord.y) * chunk_size)

	var center_wx := position.x + chunk_size * 0.5
	var center_wz := position.z + chunk_size * 0.5
	var region := gen.get_region_info(center_wx, center_wz)
	var biome_id: String = region["biome"]
	var bdata := gen.get_biome_data(biome_id)

	_ensure_shared_materials(biome_id, bdata)
	_build_terrain_mesh(gen, chunk_size, grid_res, biome_id, water_level)
	_build_props_and_stairs(gen, chunk_size, bdata, water_level)

func _ensure_shared_materials(biome_id: String, bdata: Dictionary) -> void:
	if _water_material == null:
		_water_material = ShaderMaterial.new()
		_water_material.shader = load("res://assets/shaders/stylized_water.gdshader")

	if _stone_material == null:
		_stone_material = StandardMaterial3D.new()
		_stone_material.albedo_color = Color("#9498a6")
		var stone_tex_path := "res://assets/textures/stone_brick.png"
		if ResourceLoader.exists(stone_tex_path):
			_stone_material.albedo_texture = load(stone_tex_path)
		_stone_material.uv1_triplanar = true
		_stone_material.roughness = 0.85

	if not _biome_materials.has(biome_id):
		var mat := StandardMaterial3D.new()
		var tex_path := str(bdata.get("texture", ""))
		if tex_path != "" and ResourceLoader.exists(tex_path):
			mat.albedo_texture = load(tex_path)
		mat.vertex_color_use_as_albedo = true
		mat.uv1_scale = Vector3(4.0, 4.0, 4.0)
		mat.roughness = 0.88
		_biome_materials[biome_id] = mat

func _build_terrain_mesh(gen: WorldGenerator, chunk_size: float, grid_res: int, biome_id: String, water_level: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step := chunk_size / float(grid_res)
	var heights: Array[float] = []
	heights.resize((grid_res + 1) * (grid_res + 1))

	var has_water := false
	for gz in range(grid_res + 1):
		for gx in range(grid_res + 1):
			var lx := float(gx) * step
			var lz := float(gz) * step
			var h := gen.get_height(position.x + lx, position.z + lz)
			heights[gz * (grid_res + 1) + gx] = h
			if h < water_level:
				has_water = true

	var bdata := gen.get_biome_data(biome_id)
	var base_col := Color(str(bdata.get("ground_color", "#62b25c")))
	var cliff_col := Color(str(bdata.get("stone_color", "#8e929e")))

	for gz in range(grid_res):
		for gx in range(grid_res):
			var i00 := gz * (grid_res + 1) + gx
			var i10 := i00 + 1
			var i01 := (gz + 1) * (grid_res + 1) + gx
			var i11 := i01 + 1

			var p00 := Vector3(float(gx) * step, heights[i00], float(gz) * step)
			var p10 := Vector3(float(gx + 1) * step, heights[i10], float(gz) * step)
			var p01 := Vector3(float(gx) * step, heights[i01], float(gz + 1) * step)
			var p11 := Vector3(float(gx + 1) * step, heights[i11], float(gz + 1) * step)

			var uv00 := Vector2(float(gx) / float(grid_res), float(gz) / float(grid_res))
			var uv10 := Vector2(float(gx + 1) / float(grid_res), float(gz) / float(grid_res))
			var uv01 := Vector2(float(gx) / float(grid_res), float(gz + 1) / float(grid_res))
			var uv11 := Vector2(float(gx + 1) / float(grid_res), float(gz + 1) / float(grid_res))

			# Triangle 1: p00, p10, p11
			var n1 := (p10 - p00).cross(p11 - p00).normalized()
			var c1 := cliff_col if absf(n1.y) < 0.78 else base_col
			st.set_color(c1)
			st.set_uv(uv00)
			st.add_vertex(p00)
			st.set_color(c1)
			st.set_uv(uv10)
			st.add_vertex(p10)
			st.set_color(c1)
			st.set_uv(uv11)
			st.add_vertex(p11)

			# Triangle 2: p00, p11, p01
			var n2 := (p11 - p00).cross(p01 - p00).normalized()
			var c2 := cliff_col if absf(n2.y) < 0.78 else base_col
			st.set_color(c2)
			st.set_uv(uv00)
			st.add_vertex(p00)
			st.set_color(c2)
			st.set_uv(uv11)
			st.add_vertex(p11)
			st.set_color(c2)
			st.set_uv(uv01)
			st.add_vertex(p01)

	st.generate_normals()
	var array_mesh := st.commit()

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = array_mesh
	_mesh_instance.material_override = _biome_materials[biome_id]
	add_child(_mesh_instance)

	_static_body = StaticBody3D.new()
	_collision_shape = CollisionShape3D.new()
	_collision_shape.shape = array_mesh.create_trimesh_shape()
	_static_body.add_child(_collision_shape)
	add_child(_static_body)

	if has_water:
		_water_mesh = MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(chunk_size, chunk_size)
		plane.subdivide_width = 4
		plane.subdivide_depth = 4
		_water_mesh.mesh = plane
		_water_mesh.material_override = _water_material
		_water_mesh.position = Vector3(chunk_size * 0.5, water_level, chunk_size * 0.5)
		add_child(_water_mesh)

func _build_props_and_stairs(gen: WorldGenerator, chunk_size: float, bdata: Dictionary, water_level: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(chunk_coord.x * 73856093, chunk_coord.y * 19349663))

	# Stylized stone stair/ruin platform accent per chunk when above water
	var sx := rng.randf_range(6.0, chunk_size - 6.0)
	var sz := rng.randf_range(6.0, chunk_size - 6.0)
	var sh := gen.get_height(position.x + sx, position.z + sz)
	if sh > water_level + 0.4 and rng.randf() < 0.65:
		_create_stone_stair_cluster(Vector3(sx, sh, sz))

	# Low-poly trees & rocks with distance LOD culling
	var density := float(bdata.get("tree_density", 0.3))
	var prop_count := int(roundf(density * 14.0))
	var foliage_col := Color(str(bdata.get("tree_foliage", "#4ca64c")))
	var trunk_col := Color(str(bdata.get("tree_trunk", "#6e4e37")))

	var foliage_mat := StandardMaterial3D.new()
	foliage_mat.albedo_color = foliage_col
	foliage_mat.roughness = 0.85

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = trunk_col
	trunk_mat.roughness = 0.9

	for i in range(prop_count):
		var px := rng.randf_range(2.0, chunk_size - 2.0)
		var pz := rng.randf_range(2.0, chunk_size - 2.0)
		var ph := gen.get_height(position.x + px, position.z + pz)
		if ph <= water_level + 0.25:
			continue
		if Vector2(position.x + px + 160.0, position.z + pz + 100.0).length() < 6.0:
			continue
		_create_low_poly_tree(Vector3(px, ph, pz), rng.randf_range(0.8, 1.35), trunk_mat, foliage_mat)

func _create_stone_stair_cluster(local_pos: Vector3) -> void:
	var cluster := StaticBody3D.new()
	cluster.position = local_pos

	for step_idx in range(4):
		var step_mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(3.2, 0.35, 0.9)
		step_mesh.mesh = box
		step_mesh.material_override = _stone_material
		step_mesh.position = Vector3(0.0, float(step_idx) * 0.32 + 0.15, float(step_idx) * 0.85)
		step_mesh.visibility_range_end = 75.0
		cluster.add_child(step_mesh)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box.size
		col.shape = shape
		col.position = step_mesh.position
		cluster.add_child(col)

	# Side stone wall pillars
	for side in [-1.75, 1.75]:
		var wall := MeshInstance3D.new()
		var wbox := BoxMesh.new()
		wbox.size = Vector3(0.45, 1.6, 3.6)
		wall.mesh = wbox
		wall.material_override = _stone_material
		wall.position = Vector3(side, 0.7, 1.3)
		wall.visibility_range_end = 75.0
		cluster.add_child(wall)

		var wcol := CollisionShape3D.new()
		var wshape := BoxShape3D.new()
		wshape.size = wbox.size
		wcol.shape = wshape
		wcol.position = wall.position
		cluster.add_child(wcol)

	add_child(cluster)

func _create_low_poly_tree(local_pos: Vector3, scale_factor: float, trunk_mat: StandardMaterial3D, foliage_mat: StandardMaterial3D) -> void:
	var tree := StaticBody3D.new()
	tree.position = local_pos

	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22 * scale_factor
	cyl.bottom_radius = 0.34 * scale_factor
	cyl.height = 1.6 * scale_factor
	cyl.radial_segments = 6
	trunk.mesh = cyl
	trunk.material_override = trunk_mat
	trunk.position = Vector3(0.0, 0.8 * scale_factor, 0.0)
	trunk.visibility_range_end = 70.0
	tree.add_child(trunk)

	var crown := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 1.35 * scale_factor
	cone.height = 2.4 * scale_factor
	cone.radial_segments = 6
	crown.mesh = cone
	crown.material_override = foliage_mat
	crown.position = Vector3(0.0, 2.3 * scale_factor, 0.0)
	crown.visibility_range_end = 70.0
	tree.add_child(crown)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.35 * scale_factor
	shape.height = 1.8 * scale_factor
	col.shape = shape
	col.position = Vector3(0.0, 0.9 * scale_factor, 0.0)
	tree.add_child(col)

	add_child(tree)
