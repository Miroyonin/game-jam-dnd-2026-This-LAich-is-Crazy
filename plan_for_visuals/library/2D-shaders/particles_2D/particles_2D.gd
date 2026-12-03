@tool
class_name Particles2DBurst
extends MultiMeshInstance2D

const DEFAULT_SHADER_PATH: String = "res://addons/shaders_lib/2D-shaders/particles_2D/particles_2D.gdshader"

@export var seed_value: int = 42:
	set(value):
		seed_value = value
		_rebuild()

@export_range(4, 256, 1) var particle_count: int = 20:
	set(value):
		particle_count = value
		_rebuild()

@export_range(0.1, 5.0, 0.05) var duration: float = 0.65

var _tween: Tween = null


func _ready() -> void:
	_rebuild()


func trigger() -> void:
	var mat: ShaderMaterial = material as ShaderMaterial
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

	if material == null:
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = load(DEFAULT_SHADER_PATH) as Shader
		material = mat

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = _build_quad_mesh()
	mm.instance_count = particle_count

	for i: int in range(particle_count):
		mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))

	multimesh = mm


func _build_quad_mesh() -> ArrayMesh:
	var verts: PackedVector2Array = PackedVector2Array([
		Vector2(-0.5, -0.5),
		Vector2(0.5, -0.5),
		Vector2(0.5, 0.5),
		Vector2(-0.5, 0.5),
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
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
