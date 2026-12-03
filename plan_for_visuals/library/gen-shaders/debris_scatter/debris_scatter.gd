@tool
class_name DebrisScatter
extends Node3D

signal rebuilt

const SHADER_PATH: String = "res://addons/shaders_lib/gen-shaders/debris_scatter/debris_scatter.gdshader"
const ROCK_B_VARIANTS: int = 4
const TREE_VARIANTS: int = 4

@export var seed_value: int = 42:
	set(value):
		seed_value = value
		_rebuild()

@export_range(1, 1000, 1) var rock_count: int = 120:
	set(value):
		rock_count = value
		_rebuild()

@export_range(1, 500, 1) var tree_count: int = 40:
	set(value):
		tree_count = value
		_rebuild()

@export var zone_size: Vector2 = Vector2(8.0, 8.0):
	set(value):
		zone_size = value
		_rebuild()

@export var zone_spacing: float = 12.0:
	set(value):
		zone_spacing = value
		_rebuild()

@export_range(2, 7, 1) var min_tree_tiers: int = 2:
	set(value):
		min_tree_tiers = mini(value, max_tree_tiers)
		_rebuild()

@export_range(2, 7, 1) var max_tree_tiers: int = 7:
	set(value):
		max_tree_tiers = maxi(value, min_tree_tiers)
		_rebuild()

var zone_stats: Array[Dictionary] = []


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return

	var old_container: Node = get_node_or_null("GeneratedZones")
	if old_container != null:
		old_container.free()

	var container: Node3D = Node3D.new()
	container.name = "GeneratedZones"
	add_child(container)

	zone_stats.clear()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value

	var shader: Shader = load(SHADER_PATH) as Shader
	var half_span: float = 1.5 * zone_spacing

	# Зона 1: Камни А (MultiMesh + Vertex Displacement)
	var zone1_pos: Vector3 = Vector3(-half_span, 0.0, 0.0)
	_build_rocks_a_zone(container, zone1_pos, rng, shader)

	# Зона 2: Камни Б (Процедурный CPU ArrayMesh с flat-нормалями)
	var zone2_pos: Vector3 = Vector3(-0.5 * zone_spacing, 0.0, 0.0)
	_build_rocks_b_zone(container, zone2_pos, rng, shader)

	# Зона 3: Ёлка А (Объёмная 3D low-poly ёлка)
	var zone3_pos: Vector3 = Vector3(0.5 * zone_spacing, 0.0, 0.0)
	_build_trees_a_zone(container, zone3_pos, rng, shader)

	# Зона 4: Ёлка Б (Стилизованная 2.5D / плоскостная ёлка)
	var zone4_pos: Vector3 = Vector3(half_span, 0.0, 0.0)
	_build_trees_b_zone(container, zone4_pos, rng, shader)

	rebuilt.emit()


func _build_rocks_a_zone(parent: Node3D, origin: Vector3, rng: RandomNumberGenerator, shader: Shader) -> void:
	var zone_node: Node3D = _create_zone_root("Zone1_Rocks_A_GPU", origin, parent)
	var rock_mesh: ArrayMesh = _create_icosahedron_mesh(0.32, false, rng, 0.0)

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("u_base_color", Color(0.46, 0.45, 0.43, 1.0))
	mat.set_shader_parameter("u_alt_color", Color(0.30, 0.29, 0.28, 1.0))
	mat.set_shader_parameter("u_displace_amp", 0.16)
	mat.set_shader_parameter("u_displace_freq", 3.2)
	mat.set_shader_parameter("u_wind_strength", 0.0)

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = rock_mesh
	mm.instance_count = rock_count

	for i: int in range(rock_count):
		var xform: Transform3D = _random_scatter_transform(rng, 0.55, 1.35, 0.1)
		mm.set_instance_transform(i, xform)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf_range(0.5, 1.0), 0.0))

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "RocksA_MultiMesh"
	mmi.multimesh = mm
	mmi.material_override = mat
	zone_node.add_child(mmi)

	var tri_per_inst: int = _get_mesh_triangle_count(rock_mesh)
	var vert_per_inst: int = _get_mesh_vertex_count(rock_mesh)
	zone_stats.append({
		"name": "Камни А (GPU Disp)",
		"instances": rock_count,
		"triangles": tri_per_inst * rock_count,
		"vertices": vert_per_inst * rock_count,
		"draw_calls": 1,
	})


func _build_rocks_b_zone(parent: Node3D, origin: Vector3, rng: RandomNumberGenerator, shader: Shader) -> void:
	var zone_node: Node3D = _create_zone_root("Zone2_Rocks_B_CPU", origin, parent)

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("u_base_color", Color(0.48, 0.44, 0.40, 1.0))
	mat.set_shader_parameter("u_alt_color", Color(0.28, 0.26, 0.25, 1.0))
	mat.set_shader_parameter("u_displace_amp", 0.0)
	mat.set_shader_parameter("u_wind_strength", 0.0)

	var meshes: Array[ArrayMesh] = []
	for v: int in range(ROCK_B_VARIANTS):
		meshes.append(_create_icosahedron_mesh(0.32, true, rng, 0.12))

	var total_tris: int = 0
	var total_verts: int = 0
	var base_count: int = rock_count / ROCK_B_VARIANTS
	var remainder: int = rock_count % ROCK_B_VARIANTS

	for v: int in range(ROCK_B_VARIANTS):
		var count_for_variant: int = base_count + (1 if v < remainder else 0)
		if count_for_variant <= 0:
			continue

		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = meshes[v]
		mm.instance_count = count_for_variant

		for i: int in range(count_for_variant):
			var xform: Transform3D = _random_scatter_transform(rng, 0.55, 1.35, 0.1)
			mm.set_instance_transform(i, xform)
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 1.0, 0.0))

		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "RocksB_Variant_%d" % v
		mmi.multimesh = mm
		mmi.material_override = mat
		zone_node.add_child(mmi)

		total_tris += _get_mesh_triangle_count(meshes[v]) * count_for_variant
		total_verts += _get_mesh_vertex_count(meshes[v]) * count_for_variant

	zone_stats.append({
		"name": "Камни Б (CPU Flat)",
		"instances": rock_count,
		"triangles": total_tris,
		"vertices": total_verts,
		"draw_calls": ROCK_B_VARIANTS,
	})


func _build_trees_a_zone(parent: Node3D, origin: Vector3, rng: RandomNumberGenerator, shader: Shader) -> void:
	var zone_node: Node3D = _create_zone_root("Zone3_Trees_A_3D", origin, parent)

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("u_base_color", Color(0.16, 0.42, 0.24, 1.0))
	mat.set_shader_parameter("u_alt_color", Color(0.10, 0.28, 0.18, 1.0))
	mat.set_shader_parameter("u_shadow_tint", Color(0.06, 0.14, 0.10, 1.0))
	mat.set_shader_parameter("u_displace_amp", 0.0)
	mat.set_shader_parameter("u_wind_speed", 1.4)
	mat.set_shader_parameter("u_wind_strength", 0.04)

	var meshes: Array[ArrayMesh] = []
	for v: int in range(TREE_VARIANTS):
		var tiers: int = rng.randi_range(min_tree_tiers, max_tree_tiers)
		meshes.append(_create_pine_tree_3d_mesh(tiers, rng))

	var total_tris: int = 0
	var total_verts: int = 0
	var base_count: int = tree_count / TREE_VARIANTS
	var remainder: int = tree_count % TREE_VARIANTS

	for v: int in range(TREE_VARIANTS):
		var count_for_variant: int = base_count + (1 if v < remainder else 0)
		if count_for_variant <= 0:
			continue

		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = meshes[v]
		mm.instance_count = count_for_variant

		for i: int in range(count_for_variant):
			var xform: Transform3D = _random_scatter_transform(rng, 0.75, 1.25, 0.0)
			mm.set_instance_transform(i, xform)
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 1.0, 1.0))

		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "TreesA_Variant_%d" % v
		mmi.multimesh = mm
		mmi.material_override = mat
		zone_node.add_child(mmi)

		total_tris += _get_mesh_triangle_count(meshes[v]) * count_for_variant
		total_verts += _get_mesh_vertex_count(meshes[v]) * count_for_variant

	zone_stats.append({
		"name": "Ёлка А (3D LowPoly)",
		"instances": tree_count,
		"triangles": total_tris,
		"vertices": total_verts,
		"draw_calls": TREE_VARIANTS,
	})


func _build_trees_b_zone(parent: Node3D, origin: Vector3, rng: RandomNumberGenerator, shader: Shader) -> void:
	var zone_node: Node3D = _create_zone_root("Zone4_Trees_B_25D", origin, parent)

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("u_base_color", Color(0.18, 0.46, 0.26, 1.0))
	mat.set_shader_parameter("u_alt_color", Color(0.11, 0.30, 0.19, 1.0))
	mat.set_shader_parameter("u_shadow_tint", Color(0.05, 0.12, 0.09, 1.0))
	mat.set_shader_parameter("u_displace_amp", 0.0)
	mat.set_shader_parameter("u_wind_speed", 1.4)
	mat.set_shader_parameter("u_wind_strength", 0.04)

	var meshes: Array[ArrayMesh] = []
	for v: int in range(TREE_VARIANTS):
		var tiers: int = rng.randi_range(min_tree_tiers, max_tree_tiers)
		meshes.append(_create_pine_tree_25d_mesh(tiers, rng))

	var total_tris: int = 0
	var total_verts: int = 0
	var base_count: int = tree_count / TREE_VARIANTS
	var remainder: int = tree_count % TREE_VARIANTS

	for v: int in range(TREE_VARIANTS):
		var count_for_variant: int = base_count + (1 if v < remainder else 0)
		if count_for_variant <= 0:
			continue

		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = meshes[v]
		mm.instance_count = count_for_variant

		for i: int in range(count_for_variant):
			var xform: Transform3D = _random_scatter_transform(rng, 0.75, 1.25, 0.0)
			mm.set_instance_transform(i, xform)
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 1.0, 1.0))

		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "TreesB_Variant_%d" % v
		mmi.multimesh = mm
		mmi.material_override = mat
		zone_node.add_child(mmi)

		total_tris += _get_mesh_triangle_count(meshes[v]) * count_for_variant
		total_verts += _get_mesh_vertex_count(meshes[v]) * count_for_variant

	zone_stats.append({
		"name": "Ёлка Б (2.5D Planes)",
		"instances": tree_count,
		"triangles": total_tris,
		"vertices": total_verts,
		"draw_calls": TREE_VARIANTS,
	})


func _create_zone_root(zone_name: String, origin: Vector3, parent: Node3D) -> Node3D:
	var zone_node: Node3D = Node3D.new()
	zone_node.name = zone_name
	zone_node.position = origin
	parent.add_child(zone_node)

	# Подложка зоны для наглядности границ участка
	var pad_mesh: PlaneMesh = PlaneMesh.new()
	pad_mesh.size = zone_size
	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.18, 0.20, 0.22, 1.0)
	pad_mat.roughness = 0.95
	var pad_inst: MeshInstance3D = MeshInstance3D.new()
	pad_inst.name = "ZonePad"
	pad_inst.mesh = pad_mesh
	pad_inst.material_override = pad_mat
	zone_node.add_child(pad_inst)

	return zone_node


func _random_scatter_transform(rng: RandomNumberGenerator, min_scale: float, max_scale: float, y_offset: float) -> Transform3D:
	var hx: float = zone_size.x * 0.45
	var hz: float = zone_size.y * 0.45
	var pos: Vector3 = Vector3(rng.randf_range(-hx, hx), y_offset, rng.randf_range(-hz, hz))
	var rot_y: float = rng.randf_range(0.0, TAU)
	var scale_val: float = rng.randf_range(min_scale, max_scale)
	var basis: Basis = Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * scale_val)
	return Transform3D(basis, pos)


func _create_icosahedron_mesh(radius: float, flat_normals: bool, rng: RandomNumberGenerator, cpu_jitter: float) -> ArrayMesh:
	var t: float = (1.0 + sqrt(5.0)) * 0.5
	var base_verts: Array[Vector3] = [
		Vector3(-1.0, t, 0.0).normalized(), Vector3(1.0, t, 0.0).normalized(),
		Vector3(-1.0, -t, 0.0).normalized(), Vector3(1.0, -t, 0.0).normalized(),
		Vector3(0.0, -1.0, t).normalized(), Vector3(0.0, 1.0, t).normalized(),
		Vector3(0.0, -1.0, -t).normalized(), Vector3(0.0, 1.0, -t).normalized(),
		Vector3(t, 0.0, -1.0).normalized(), Vector3(t, 0.0, 1.0).normalized(),
		Vector3(-t, 0.0, -1.0).normalized(), Vector3(-t, 0.0, 1.0).normalized(),
	]

	if cpu_jitter > 0.0:
		for i: int in range(base_verts.size()):
			var offset: float = rng.randf_range(-cpu_jitter, cpu_jitter)
			base_verts[i] = base_verts[i] * (radius + offset)
	else:
		for i: int in range(base_verts.size()):
			base_verts[i] = base_verts[i] * radius

	var faces: PackedInt32Array = PackedInt32Array([
		0, 11, 5,   0, 5, 1,    0, 1, 7,    0, 7, 10,   0, 10, 11,
		1, 5, 9,    5, 11, 4,   11, 10, 2,  10, 7, 6,   7, 1, 8,
		3, 9, 4,    3, 4, 2,    3, 2, 6,    3, 6, 8,    3, 8, 9,
		4, 9, 5,    2, 4, 11,   6, 2, 10,   8, 6, 7,    9, 8, 1,
	])

	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	if flat_normals:
		for f: int in range(0, faces.size(), 3):
			var v0: Vector3 = base_verts[faces[f]]
			var v1: Vector3 = base_verts[faces[f + 1]]
			var v2: Vector3 = base_verts[faces[f + 2]]
			var n: Vector3 = (v1 - v0).cross(v2 - v0).normalized()
			var base_idx: int = verts.size()
			verts.append(v0)
			verts.append(v1)
			verts.append(v2)
			norms.append(n)
			norms.append(n)
			norms.append(n)
			colors.append(Color.WHITE)
			colors.append(Color.WHITE)
			colors.append(Color.WHITE)
			indices.append(base_idx)
			indices.append(base_idx + 1)
			indices.append(base_idx + 2)
	else:
		for i: int in range(base_verts.size()):
			verts.append(base_verts[i])
			norms.append(base_verts[i].normalized())
			colors.append(Color.WHITE)
		indices = faces

	return _assemble_array_mesh(verts, norms, colors, indices)


func _create_pine_tree_3d_mesh(tiers: int, rng: RandomNumberGenerator) -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	var sides: int = 4
	var base_y: float = 0.25
	var total_height: float = 1.6 + float(tiers) * 0.22
	var step_y: float = (total_height - base_y) / float(tiers)

	for t: int in range(tiers):
		var frac: float = float(t) / float(tiers)
		var tier_y: float = base_y + float(t) * step_y * 0.78
		var tier_h: float = step_y * 1.25
		var tier_r: float = lerpf(0.65, 0.22, frac)
		var rot_offset: float = rng.randf_range(0.0, TAU)
		var apex: Vector3 = Vector3(0.0, tier_y + tier_h, 0.0)
		var shade: float = lerpf(0.75, 1.0, frac)
		var tier_col: Color = Color(shade, shade, shade, 1.0)

		for s: int in range(sides):
			var a0: float = rot_offset + float(s) * TAU / float(sides)
			var a1: float = rot_offset + float((s + 1) % sides) * TAU / float(sides)
			var p0: Vector3 = Vector3(cos(a0) * tier_r, tier_y, sin(a0) * tier_r)
			var p1: Vector3 = Vector3(cos(a1) * tier_r, tier_y, sin(a1) * tier_r)
			_append_flat_triangle(verts, norms, colors, indices, p0, p1, apex, tier_col, tier_col, Color.WHITE)

	return _assemble_array_mesh(verts, norms, colors, indices)


func _create_pine_tree_25d_mesh(tiers: int, rng: RandomNumberGenerator) -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	var base_y: float = 0.2
	var total_height: float = 1.6 + float(tiers) * 0.22
	var step_y: float = (total_height - base_y) / float(tiers)

	for t: int in range(tiers):
		var frac: float = float(t) / float(tiers)
		var tier_y: float = base_y + float(t) * step_y * 0.78
		var tier_h: float = step_y * 1.28
		var tier_w: float = lerpf(0.68, 0.24, frac)
		var yaw: float = rng.randf_range(-0.25, 0.25)

		# Искусственная тень: нижние углы яруса темнее (COLOR.r = 0.45), вершина светлее (1.0)
		var bottom_col: Color = Color(0.45, 0.45, 0.45, 1.0)
		var top_col: Color = Color(1.0, 1.0, 1.0, 1.0)

		# Две скрещенные треугольные плоскости под 90° для объёма с любого ракурса
		for p: int in range(2):
			var angle: float = yaw + float(p) * (PI * 0.5)
			var right: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * tier_w
			var p0: Vector3 = Vector3(0.0, tier_y, 0.0) - right
			var p1: Vector3 = Vector3(0.0, tier_y, 0.0) + right
			var apex: Vector3 = Vector3(0.0, tier_y + tier_h, 0.0)
			_append_flat_triangle(verts, norms, colors, indices, p0, p1, apex, bottom_col, bottom_col, top_col)

	return _assemble_array_mesh(verts, norms, colors, indices)


func _append_flat_triangle(
	verts: PackedVector3Array,
	norms: PackedVector3Array,
	colors: PackedColorArray,
	indices: PackedInt32Array,
	v0: Vector3,
	v1: Vector3,
	v2: Vector3,
	c0: Color,
	c1: Color,
	c2: Color
) -> void:
	var n: Vector3 = (v1 - v0).cross(v2 - v0).normalized()
	var base_idx: int = verts.size()
	verts.append(v0)
	verts.append(v1)
	verts.append(v2)
	norms.append(n)
	norms.append(n)
	norms.append(n)
	colors.append(c0)
	colors.append(c1)
	colors.append(c2)
	indices.append(base_idx)
	indices.append(base_idx + 1)
	indices.append(base_idx + 2)


func _assemble_array_mesh(
	verts: PackedVector3Array,
	norms: PackedVector3Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _get_mesh_triangle_count(mesh: ArrayMesh) -> int:
	if mesh.get_surface_count() == 0:
		return 0
	var arrays: Array = mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	return indices.size() / 3


func _get_mesh_vertex_count(mesh: ArrayMesh) -> int:
	if mesh.get_surface_count() == 0:
		return 0
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	return verts.size()
