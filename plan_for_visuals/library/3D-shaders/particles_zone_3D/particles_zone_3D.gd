@tool
class_name ParticlesZone3D
extends MultiMeshInstance3D

const DEFAULT_SHADER_PATH: String = "res://addons/shaders_lib/3D-shaders/particles_zone_3D/particles_zone_3D.gdshader"

@export var seed_value: int = 42:
	set(value):
		seed_value = value
		_rebuild()

@export_range(4, 256, 1) var particle_count: int = 36:
	set(value):
		particle_count = value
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
	mm.mesh = _build_quad_mesh()
	mm.instance_count = particle_count

	for i: int in range(particle_count):
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))

	multimesh = mm


func _build_quad_mesh() -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array([
		Vector3(-0.5, -0.5, 0.0),
		Vector3(0.5, -0.5, 0.0),
		Vector3(0.5, 0.5, 0.0),
		Vector3(-0.5, 0.5, 0.0),
	])

	var normals: PackedVector3Array = PackedVector3Array([
		Vector3.BACK,
		Vector3.BACK,
		Vector3.BACK,
		Vector3.BACK,
	])

	var uvs: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0),
	])

	var indices: PackedInt32Array = PackedInt32Array([
		0, 1, 2,
		0, 2, 3,
	])

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
