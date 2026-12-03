class_name CBHeroVisuals
extends RefCounted

## Standalone gl_compatibility hero visual module: 4-dir idle/hit sprites, 10-color LUT, scarf, and fakelight.

const HERO_SIZE: float = 1.5
const HERO_TILT_DEG: float = -32.0
const HERO_BODY_Z_OFFSET: float = 0.25
const HERO_FAKELIGHT_HALF_SIZE: float = 1.25

const HERO_NORMAL_LUT_COLORS: Array[String] = [
	"000000", "231f3f", "052246", "61000d", "771200",
	"004c72", "ba0f00", "00bee8", "ca5200", "d8f2ff",
]

const HERO_SHADER_PATH: String = "res://shaders/cb_hero_sprite.gdshader"
const SCARF_SHADER_PATH: String = "res://shaders/cb_scarf_ribbon.gdshader"
const HERO_FAKELIGHT_SHADER_PATH: String = "res://shaders/cb_hero_fakelight.gdshader"
const SANTA_HAT_PATH: String = "res://assets/secrets/santa_head.png"

const HERO_IDLE_PATHS: Dictionary = {
	"front": "res://assets/hero/idle_front_sheet.png",
	"back": "res://assets/hero/idle_back_sheet.png",
	"left": "res://assets/hero/idle_left_sheet.png",
	"right": "res://assets/hero/idle_right_sheet.png",
}

const HERO_HIT_PATHS: Dictionary = {
	"front": "res://assets/hero/hit_forward_sheet.png",
	"back": "res://assets/hero/hit_back_sheet.png",
	"left": "res://assets/hero/hit_left_sheet.png",
	"right": "res://assets/hero/hit_right_sheet.png",
}

static var _hero_lut_tex: ImageTexture = null
static var _work_lut_img: Image = null
static var _hero_mesh: ArrayMesh = null
static var _hero_fakelight_mesh: ArrayMesh = null
static var _hero_shader: Shader = null
static var _scarf_shader: Shader = null
static var _fakelight_shader: Shader = null
static var _anim_textures: Dictionary = {}
static var _santa_hat_tex: Texture2D = null
static var _santa_hat_mesh: ArrayMesh = null
static var _santa_hat_mat: StandardMaterial3D = null


static func _ensure_resources() -> void:
	if _hero_shader == null:
		_hero_shader = load(HERO_SHADER_PATH) as Shader
	if _scarf_shader == null:
		_scarf_shader = load(SCARF_SHADER_PATH) as Shader
	if _fakelight_shader == null:
		_fakelight_shader = load(HERO_FAKELIGHT_SHADER_PATH) as Shader
	if _anim_textures.is_empty():
		for dir_k: String in HERO_IDLE_PATHS.keys():
			_anim_textures["idle_%s" % dir_k] = load(String(HERO_IDLE_PATHS[dir_k])) as Texture2D
		for dir_k2: String in HERO_HIT_PATHS.keys():
			_anim_textures["hit_%s" % dir_k2] = load(String(HERO_HIT_PATHS[dir_k2])) as Texture2D


static func get_hero_lut_texture() -> ImageTexture:
	if _hero_lut_tex != null:
		return _hero_lut_tex
	var img: Image = Image.create(HERO_NORMAL_LUT_COLORS.size(), 1, false, Image.FORMAT_RGBA8)
	for i: int in range(HERO_NORMAL_LUT_COLORS.size()):
		img.set_pixel(i, 0, Color(HERO_NORMAL_LUT_COLORS[i]))
	_hero_lut_tex = ImageTexture.create_from_image(img)
	return _hero_lut_tex


static func set_hero_palette(hex_colors: Array[String]) -> void:
	var lut: ImageTexture = get_hero_lut_texture()
	if hex_colors.size() != HERO_NORMAL_LUT_COLORS.size():
		return
	if _work_lut_img == null:
		_work_lut_img = Image.create(HERO_NORMAL_LUT_COLORS.size(), 1, false, Image.FORMAT_RGBA8)
	for i: int in range(hex_colors.size()):
		_work_lut_img.set_pixel(i, 0, Color(hex_colors[i]))
	lut.update(_work_lut_img)


static func dir_to_hero_name(dir: Vector2i) -> String:
	if dir.y > 0:
		return "front"
	if dir.y < 0:
		return "back"
	if dir.x < 0:
		return "left"
	return "right"


static func get_hero_anim_texture(anim_name: String, dir_name: String) -> Texture2D:
	_ensure_resources()
	var key: String = "%s_%s" % [anim_name, dir_name]
	if _anim_textures.has(key):
		return _anim_textures[key] as Texture2D
	return _anim_textures.get("idle_front", null) as Texture2D


static func get_hero_mesh() -> ArrayMesh:
	if _hero_mesh != null:
		return _hero_mesh
	var hw: float = HERO_SIZE * 0.5
	_hero_mesh = _build_quad_mesh(
		Vector3(-hw, HERO_SIZE, 0.0),
		Vector3(hw, HERO_SIZE, 0.0),
		Vector3(hw, 0.0, 0.0),
		Vector3(-hw, 0.0, 0.0),
		Vector3.BACK
	)
	return _hero_mesh


static func get_hero_fakelight_mesh() -> ArrayMesh:
	if _hero_fakelight_mesh != null:
		return _hero_fakelight_mesh
	var hs: float = HERO_FAKELIGHT_HALF_SIZE
	_hero_fakelight_mesh = _build_quad_mesh(
		Vector3(-hs, 0.0, -hs),
		Vector3(hs, 0.0, -hs),
		Vector3(hs, 0.0, hs),
		Vector3(-hs, 0.0, hs),
		Vector3.UP
	)
	return _hero_fakelight_mesh


static func create_hero_material() -> ShaderMaterial:
	_ensure_resources()
	var mat := ShaderMaterial.new()
	mat.shader = _hero_shader
	mat.set_shader_parameter("u_hero_tex", get_hero_anim_texture("idle", "front"))
	mat.set_shader_parameter("u_palette_tex", get_hero_lut_texture())
	mat.set_shader_parameter("u_palette_size", float(HERO_NORMAL_LUT_COLORS.size()))
	mat.set_shader_parameter("u_frames", 6.0)
	mat.set_shader_parameter("u_fps", 8.0)
	mat.set_shader_parameter("u_flip_x", 0.0)
	mat.set_shader_parameter("u_manual_frame", -1.0)
	mat.set_shader_parameter("u_flash_amount", 0.0)
	return mat


static func create_scarf_material() -> ShaderMaterial:
	_ensure_resources()
	var mat := ShaderMaterial.new()
	mat.shader = _scarf_shader
	mat.set_shader_parameter("u_palette_tex", get_hero_lut_texture())
	mat.set_shader_parameter("u_palette_size", float(HERO_NORMAL_LUT_COLORS.size()))
	mat.set_shader_parameter("u_flash_amount", 0.0)
	return mat


static func create_hero_fakelight_material() -> ShaderMaterial:
	_ensure_resources()
	var mat := ShaderMaterial.new()
	mat.shader = _fakelight_shader
	mat.set_shader_parameter("u_palette_tex", get_hero_lut_texture())
	mat.set_shader_parameter("u_palette_size", float(HERO_NORMAL_LUT_COLORS.size()))
	return mat


static func _get_santa_hat_mesh() -> ArrayMesh:
	if _santa_hat_mesh != null:
		return _santa_hat_mesh
	var hs: float = 0.24
	_santa_hat_mesh = _build_quad_mesh(
		Vector3(-hs, hs, 0.0),
		Vector3(hs, hs, 0.0),
		Vector3(hs, -hs, 0.0),
		Vector3(-hs, -hs, 0.0),
		Vector3.BACK
	)
	return _santa_hat_mesh


static func _get_santa_hat_material() -> StandardMaterial3D:
	if _santa_hat_mat != null:
		return _santa_hat_mat
	if _santa_hat_tex == null:
		_santa_hat_tex = load(SANTA_HAT_PATH) as Texture2D
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = _santa_hat_tex
	_santa_hat_mat = mat
	return _santa_hat_mat


static func set_santa_hat_visible(player_node: Node3D, visible_flag: bool) -> void:
	if player_node == null or not is_instance_valid(player_node):
		return
	var hat: MeshInstance3D = player_node.get_node_or_null("Body/SantaHat") as MeshInstance3D
	if hat != null:
		hat.visible = visible_flag


static func create_player_rig() -> Node3D:
	var root := Node3D.new()
	root.name = "PlayerCube"

	var body_inst := MeshInstance3D.new()
	body_inst.name = "Body"
	body_inst.mesh = get_hero_mesh()
	body_inst.position = Vector3(0.0, 0.0, HERO_BODY_Z_OFFSET)
	body_inst.rotation_degrees = Vector3(HERO_TILT_DEG, 0.0, 0.0)
	body_inst.material_override = create_hero_material()
	root.add_child(body_inst)

	var hat_inst := MeshInstance3D.new()
	hat_inst.name = "SantaHat"
	hat_inst.mesh = _get_santa_hat_mesh()
	hat_inst.position = Vector3(0.0, 1 * HERO_SIZE, 0.02)
	hat_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hat_inst.material_override = _get_santa_hat_material()
	hat_inst.visible = CBForestVisuals.is_winter_active()
	body_inst.add_child(hat_inst)

	var glow_inst := MeshInstance3D.new()
	glow_inst.name = "HeroFakeLight"
	glow_inst.mesh = get_hero_fakelight_mesh()
	glow_inst.position = Vector3(0.0, 0.015, 0.0)
	glow_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow_inst.material_override = create_hero_fakelight_material()
	root.add_child(glow_inst)

	return root


static func get_scarf_anchor(player_node: Node3D, move_dir: Vector2i, camera_yaw_deg: float = 0.0) -> Vector3:
	if player_node == null or not is_instance_valid(player_node):
		return Vector3.ZERO
	var side_x: float = 0.0
	if move_dir.y == 0:
		side_x = 0.02 * HERO_SIZE if move_dir.x < 0 else -0.02 * HERO_SIZE
	var local_neck_y: float = 0.6 * HERO_SIZE
	var world_neck_y: float = local_neck_y * 0.848
	var body_neck_z: float = HERO_BODY_Z_OFFSET - 0.530 * local_neck_y
	var z_depth: float = -0.04
	if move_dir.y > 0:
		z_depth = -0.08
	elif move_dir.y < 0:
		z_depth = 0.08
	var local_off := Vector3(side_x, world_neck_y, body_neck_z + z_depth)
	if not is_zero_approx(camera_yaw_deg):
		local_off = local_off.rotated(Vector3.UP, deg_to_rad(camera_yaw_deg))
	return player_node.position + local_off


static func apply_idle_state(player_node: Node3D, move_dir: Vector2i) -> void:
	if player_node == null or not is_instance_valid(player_node):
		return
	var body: MeshInstance3D = player_node.get_node_or_null("Body") as MeshInstance3D
	if body != null and body.material_override is ShaderMaterial:
		var smat: ShaderMaterial = body.material_override as ShaderMaterial
		var dir_name: String = dir_to_hero_name(move_dir)
		smat.set_shader_parameter("u_hero_tex", get_hero_anim_texture("idle", dir_name))
		smat.set_shader_parameter("u_frames", 6.0)
		smat.set_shader_parameter("u_manual_frame", -1.0)
		smat.set_shader_parameter("u_flip_x", 0.0)
	var hat: MeshInstance3D = player_node.get_node_or_null("Body/SantaHat") as MeshInstance3D
	if hat != null:
		hat.visible = CBForestVisuals.is_winter_active()
		hat.scale.x = -1.0 if move_dir.x < 0 else 1.0


static func play_hit_state(player_node: Node3D, move_dir: Vector2i, host: Node) -> Tween:
	if player_node == null or not is_instance_valid(player_node) or host == null or not host.is_inside_tree():
		return null
	var body: MeshInstance3D = player_node.get_node_or_null("Body") as MeshInstance3D
	if body == null or not (body.material_override is ShaderMaterial):
		return null
	var smat: ShaderMaterial = body.material_override as ShaderMaterial
	var dir_name: String = dir_to_hero_name(move_dir)
	smat.set_shader_parameter("u_hero_tex", get_hero_anim_texture("hit", dir_name))
	smat.set_shader_parameter("u_frames", 2.0)
	smat.set_shader_parameter("u_manual_frame", 0.0)
	smat.set_shader_parameter("u_flip_x", 0.0)

	var body_id: int = body.get_instance_id()
	var player_id: int = player_node.get_instance_id()
	var tw: Tween = host.create_tween()
	tw.tween_interval(0.09)
	tw.tween_callback(func() -> void:
		var b := instance_from_id(body_id) as MeshInstance3D
		if b != null and is_instance_valid(b) and b.material_override is ShaderMaterial:
			(b.material_override as ShaderMaterial).set_shader_parameter("u_manual_frame", 1.0)
	)
	tw.tween_interval(0.11)
	tw.tween_callback(func() -> void:
		var p := instance_from_id(player_id) as Node3D
		if p != null and is_instance_valid(p):
			apply_idle_state(p, move_dir)
	)
	return tw


static func flash_player(player_node: Node3D, scarf_node: CBHeroScarf, host: Node) -> Tween:
	if player_node == null or not is_instance_valid(player_node) or host == null or not host.is_inside_tree():
		return null
	var body: MeshInstance3D = player_node.get_node_or_null("Body") as MeshInstance3D
	if body == null or not (body.material_override is ShaderMaterial):
		return null
	(body.material_override as ShaderMaterial).set_shader_parameter("u_flash_amount", 1.0)
	if scarf_node != null and is_instance_valid(scarf_node) and scarf_node.material_override is ShaderMaterial:
		(scarf_node.material_override as ShaderMaterial).set_shader_parameter("u_flash_amount", 1.0)
	var body_id: int = body.get_instance_id()
	var scarf_id: int = scarf_node.get_instance_id() if (scarf_node != null and is_instance_valid(scarf_node)) else 0
	var tw: Tween = host.create_tween()
	tw.tween_method(func(v: float) -> void:
		var b := instance_from_id(body_id) as MeshInstance3D
		if b != null and is_instance_valid(b) and b.material_override is ShaderMaterial:
			(b.material_override as ShaderMaterial).set_shader_parameter("u_flash_amount", v)
		if scarf_id != 0:
			var sc := instance_from_id(scarf_id) as CBHeroScarf
			if sc != null and is_instance_valid(sc) and sc.material_override is ShaderMaterial:
				(sc.material_override as ShaderMaterial).set_shader_parameter("u_flash_amount", v)
	, 1.0, 0.0, 0.16)
	return tw


static func _build_quad_mesh(
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	normal: Vector3
) -> ArrayMesh:
	var verts := PackedVector3Array([p0, p1, p2, p3])
	var norms := PackedVector3Array([normal, normal, normal, normal])
	var uvs := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
