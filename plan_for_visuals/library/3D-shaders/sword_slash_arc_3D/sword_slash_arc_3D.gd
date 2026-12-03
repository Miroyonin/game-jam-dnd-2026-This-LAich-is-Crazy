@tool
class_name SwordSlashArc3D
extends MeshInstance3D

const DEFAULT_SHADER_PATH: String = "res://addons/shaders_lib/3D-shaders/sword_slash_arc_3D/sword_slash_arc_3D.gdshader"

@export_range(30.0, 300.0, 5.0) var arc_angle_deg: float = 150.0:
	set(value):
		arc_angle_deg = value
		_rebuild()

@export_range(0.1, 3.0, 0.05) var inner_radius: float = 0.75:
	set(value):
		inner_radius = value
		_rebuild()

@export_range(0.2, 5.0, 0.05) var outer_radius: float = 1.65:
	set(value):
		outer_radius = value
		_rebuild()

@export_range(6, 48, 1) var segments: int = 20:
	set(value):
		segments = value
		_rebuild()

@export_range(0.1, 2.0, 0.02) var duration: float = 0.32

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
	_tween.tween_method(
		func(val: float) -> void: mat.set_shader_parameter("u_progress", val),
		0.0,
		1.0,
		duration
	)


func _rebuild() -> void:
	if not is_inside_tree():
		return

	if material_override == null:
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = load(DEFAULT_SHADER_PATH) as Shader
		mat.set_shader_parameter("u_noise_tex", _create_noise_tex(128))
		mat.set_shader_parameter("u_progress", 0.0)
		material_override = mat

	mesh = _build_arc_mesh()


func _build_arc_mesh() -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()

	var half_rad: float = deg_to_rad(arc_angle_deg) * 0.5
	for i: int in range(segments + 1):
		var t: float = float(i) / float(segments)
		var angle: float = lerpf(-half_rad, half_rad, t)
		var dir: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		# Сужение ленты на концах полумесяца
		var taper: float = sin(t * PI)
		var r_in: float = lerpf(outer_radius, inner_radius, taper)

		verts.append(dir * r_in)
		verts.append(dir * outer_radius)
		norms.append(Vector3.UP)
		norms.append(Vector3.UP)
		uvs.append(Vector2(t, 0.0))
		uvs.append(Vector2(t, 1.0))

	for i: int in range(segments):
		var b: int = i * 2
		indices.append(b)
		indices.append(b + 1)
		indices.append(b + 3)
		indices.append(b)
		indices.append(b + 3)
		indices.append(b + 2)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var arr_mesh: ArrayMesh = ArrayMesh.new()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return arr_mesh


func _create_noise_tex(tex_size: int) -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 42
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.05
	var img: Image = noise.get_seamless_image(tex_size, tex_size, false, false, 0.15)
	return ImageTexture.create_from_image(img)
