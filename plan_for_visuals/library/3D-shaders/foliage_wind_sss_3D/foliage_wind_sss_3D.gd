@tool
class_name FoliageWindScatter
extends MultiMeshInstance3D

const DEFAULT_SHADER_PATH: String = "res://addons/shaders_lib/3D-shaders/foliage_wind_sss_3D/foliage_wind_sss_3D.gdshader"

@export var seed_value: int = 42:
	set(value):
		seed_value = value
		_rebuild()

@export_range(10, 2000, 10) var clump_count: int = 260:
	set(value):
		clump_count = value
		_rebuild()

@export var area_size: Vector2 = Vector2(6.5, 6.5):
	set(value):
		area_size = value
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return

	if material_override == null:
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = load(DEFAULT_SHADER_PATH) as Shader
		material_override = mat

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _build_grass_clump_mesh()
	mm.instance_count = clump_count

	var hx: float = area_size.x * 0.5
	var hz: float = area_size.y * 0.5

	for i: int in range(clump_count):
		var pos: Vector3 = Vector3(rng.randf_range(-hx, hx), 0.0, rng.randf_range(-hz, hz))
		var rot_y: float = rng.randf_range(0.0, TAU)
		var scale_y: float = rng.randf_range(0.75, 1.35)
		var scale_xz: float = rng.randf_range(0.85, 1.2)
		var basis: Basis = Basis(Vector3.UP, rot_y).scaled(Vector3(scale_xz, scale_y, scale_xz))

		mm.set_instance_transform(i, Transform3D(basis, pos))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 0.0, 1.0))

	multimesh = mm


func _build_grass_clump_mesh() -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	# 2 скрещенные травинки (2 сегмента каждая) в одном пучке
	for blade: int in range(2):
		var angle: float = float(blade) * (PI * 0.5)
		var dir_x: float = cos(angle)
		var dir_z: float = sin(angle)

		var w0: float = 0.09
		var w1: float = 0.05
		var h1: float = 0.48
		var h2: float = 0.95
		var bend: float = 0.08 * (1.0 if blade == 0 else -1.0)

		var b_l: Vector3 = Vector3(-dir_x * w0, 0.0, -dir_z * w0)
		var b_r: Vector3 = Vector3(dir_x * w0, 0.0, dir_z * w0)
		var m_l: Vector3 = Vector3(-dir_x * w1 + dir_z * bend, h1, -dir_z * w1 - dir_x * bend)
		var m_r: Vector3 = Vector3(dir_x * w1 + dir_z * bend, h1, dir_z * w1 - dir_x * bend)
		var tip: Vector3 = Vector3(dir_z * bend * 2.4, h2, -dir_x * bend * 2.4)

		var c0: Color = Color(0.25, 0.25, 0.25, 1.0)
		var c1: Color = Color(0.65, 0.65, 0.65, 1.0)
		var c2: Color = Color(1.0, 1.0, 1.0, 1.0)

		_add_tri(verts, norms, colors, indices, b_l, b_r, m_r, c0, c0, c1)
		_add_tri(verts, norms, colors, indices, b_l, m_r, m_l, c0, c1, c1)
		_add_tri(verts, norms, colors, indices, m_l, m_r, tip, c1, c1, c2)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add_tri(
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
	var base: int = verts.size()
	verts.append(v0)
	verts.append(v1)
	verts.append(v2)
	norms.append(n)
	norms.append(n)
	norms.append(n)
	colors.append(c0)
	colors.append(c1)
	colors.append(c2)
	indices.append(base)
	indices.append(base + 1)
	indices.append(base + 2)
