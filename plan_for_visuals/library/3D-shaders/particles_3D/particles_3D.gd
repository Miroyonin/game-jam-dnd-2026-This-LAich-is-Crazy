@tool
class_name Particles3DBurst
extends MultiMeshInstance3D

const DEFAULT_SHADER_PATH: String = "res://addons/shaders_lib/3D-shaders/particles_3D/particles_3D.gdshader"

@export var seed_value: int = 42:
	set(value):
		seed_value = value
		_rebuild()

@export_range(4, 256, 1) var particle_count: int = 28:
	set(value):
		particle_count = value
		_rebuild()

@export_range(0.1, 5.0, 0.05) var duration: float = 0.85

var _tween: Tween = null


func _ready() -> void:
	_rebuild()


func trigger() -> void:
	var mat: ShaderMaterial = material_override as ShaderMaterial
	if mat == null:
		return

	if _tween != null and _tween.is_valid():
		_tween.kill()

	mat.set_shader_parameter("u_progress", 0.0)
	_tween = create_tween()
	_tween.tween_property(mat, "shader_parameter/u_progress", 1.0, duration)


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
	mm.mesh = _build_octahedron_mesh()
	mm.instance_count = particle_count

	for i: int in range(particle_count):
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))

	multimesh = mm


func _build_octahedron_mesh() -> ArrayMesh:
	var top: Vector3 = Vector3(0.0, 1.0, 0.0)
	var bottom: Vector3 = Vector3(0.0, -1.0, 0.0)
	var p0: Vector3 = Vector3(1.0, 0.0, 0.0)
	var p1: Vector3 = Vector3(0.0, 0.0, 1.0)
	var p2: Vector3 = Vector3(-1.0, 0.0, 0.0)
	var p3: Vector3 = Vector3(0.0, 0.0, -1.0)

	var verts: PackedVector3Array = PackedVector3Array([
		top, p0, p1,
		top, p1, p2,
		top, p2, p3,
		top, p3, p0,
		bottom, p1, p0,
		bottom, p2, p1,
		bottom, p3, p2,
		bottom, p0, p3,
	])

	var norms: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for i: int in range(0, verts.size(), 3):
		var n: Vector3 = (verts[i + 1] - verts[i]).cross(verts[i + 2] - verts[i]).normalized()
		norms.append(n)
		norms.append(n)
		norms.append(n)
		indices.append(i)
		indices.append(i + 1)
		indices.append(i + 2)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
