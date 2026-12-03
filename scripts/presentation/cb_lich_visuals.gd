class_name CBLichVisuals
extends RefCounted

## Standalone gl_compatibility 2.5D sprite rig for the Lich (head emotions, jawbone, torso, mirrored hands, 13-color LUT).

const LICH_SHADER_PATH: String = "res://shaders/cb_lich_sprite.gdshader"
const SANTA_HAT_PATH: String = "res://assets/secrets/santa_head.png"
const PIXEL_SIZE: float = 0.068
const HAND_SCALE: float = 0.75
const LICH_TILT_DEG: float = -32.0
const HEAD_TOP_OFFSET_PX: float = 2.0

const LICH_LUT_COLORS: Array[String] = [
	"180011", "1A163E", "191E54", "541942", "5C4E5A",
	"696A69", "691681", "7A868B", "08C376", "61EE00",
	"FFFFFF", "98FF36", "FFF632",
]

static var _lich_shader: Shader = null
static var _lich_lut_tex: ImageTexture = null
static var _torso_mesh: ArrayMesh = null
static var _quad32_mesh: ArrayMesh = null
static var _hand_mesh: ArrayMesh = null
static var _santa_hat_tex: Texture2D = null
static var _santa_hat_mesh: ArrayMesh = null
static var _santa_hat_mat: StandardMaterial3D = null

static var _torso_frames: Dictionary = {}
static var _head_textures: Dictionary = {}
static var _hand_anims: Dictionary = {}


static func _load_hand_seq(prefix: String, count: int) -> Array[Texture2D]:
	var arr: Array[Texture2D] = []
	for i: int in range(1, count + 1):
		arr.append(load("res://assets/lich/hand/%s_%d.png" % [prefix, i]) as Texture2D)
	return arr


static func _ensure_resources() -> void:
	if _lich_shader == null:
		_lich_shader = load(LICH_SHADER_PATH) as Shader
	if _santa_hat_tex == null:
		_santa_hat_tex = load(SANTA_HAT_PATH) as Texture2D
	if _torso_frames.is_empty():
		var front_arr: Array[Texture2D] = []
		for i: int in range(1, 7):
			front_arr.append(load("res://assets/lich/torso/torso_front_%d.png" % i) as Texture2D)
		var left_arr: Array[Texture2D] = []
		for i: int in range(1, 6):
			left_arr.append(load("res://assets/lich/torso/torso_left_%d.png" % i) as Texture2D)
		var right_arr: Array[Texture2D] = []
		for i: int in range(1, 6):
			right_arr.append(load("res://assets/lich/torso/torso_right_%d.png" % i) as Texture2D)
		_torso_frames = {
			"front": front_arr,
			"left": left_arr,
			"right": right_arr,
		}
	if _head_textures.is_empty():
		_head_textures = {
			"idle": load("res://assets/lich/head/idle_1.png") as Texture2D,
			"happy": load("res://assets/lich/head/happy_1.png") as Texture2D,
			"curious": load("res://assets/lich/head/curious_1.png") as Texture2D,
			"angry": load("res://assets/lich/head/angry_1.png") as Texture2D,
			"leftside": load("res://assets/lich/head/leftside_1.png") as Texture2D,
			"rightside": load("res://assets/lich/head/rightside_1.png") as Texture2D,
			"jawbone": load("res://assets/lich/head/jawbone.png") as Texture2D,
			"mantle_back": load("res://assets/lich/head/mantle_back_1.png") as Texture2D,
		}
	if _hand_anims.is_empty():
		_hand_anims = {
			"idle": _load_hand_seq("idle", 20),
			"idle_leftside": _load_hand_seq("idle_lefttside", 7),
			"idle_rightside": _load_hand_seq("idle_rightside", 7),
			"telekinesis": _load_hand_seq("telekinesis", 7),
			"summon": _load_hand_seq("summon", 6),
			"deformation": _load_hand_seq("deformation", 5),
			"smash": _load_hand_seq("smash", 5),
		}


static func get_lich_lut_texture() -> ImageTexture:
	if _lich_lut_tex != null:
		return _lich_lut_tex
	var img: Image = Image.create(LICH_LUT_COLORS.size(), 1, false, Image.FORMAT_RGBA8)
	for i: int in range(LICH_LUT_COLORS.size()):
		img.set_pixel(i, 0, Color(LICH_LUT_COLORS[i]))
	_lich_lut_tex = ImageTexture.create_from_image(img)
	return _lich_lut_tex


static func _get_torso_mesh() -> ArrayMesh:
	if _torso_mesh == null:
		_torso_mesh = _build_centered_quad(64.0 * PIXEL_SIZE, 80.0 * PIXEL_SIZE)
	return _torso_mesh


static func _get_quad32_mesh() -> ArrayMesh:
	if _quad32_mesh == null:
		_quad32_mesh = _build_centered_quad(32.0 * PIXEL_SIZE, 32.0 * PIXEL_SIZE)
	return _quad32_mesh


static func _get_hand_mesh() -> ArrayMesh:
	if _hand_mesh == null:
		var s: float = 32.0 * PIXEL_SIZE * HAND_SCALE
		_hand_mesh = _build_centered_quad(s, s)
	return _hand_mesh


static func _get_santa_hat_mesh() -> ArrayMesh:
	if _santa_hat_mesh == null:
		var s: float = 16.0 * PIXEL_SIZE * 1.15
		_santa_hat_mesh = _build_centered_quad(s, s)
	return _santa_hat_mesh


static func _get_santa_hat_material() -> StandardMaterial3D:
	_ensure_resources()
	if _santa_hat_mat == null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = _santa_hat_tex
		_santa_hat_mat = mat
	return _santa_hat_mat


static func _create_lich_material(tex: Texture2D, enable_stars: bool, flip_x: bool, glow_strength: float) -> ShaderMaterial:
	_ensure_resources()
	var mat := ShaderMaterial.new()
	mat.shader = _lich_shader
	mat.set_shader_parameter("u_sprite_tex", tex)
	mat.set_shader_parameter("u_palette_tex", get_lich_lut_texture())
	mat.set_shader_parameter("u_palette_size", float(LICH_LUT_COLORS.size()))
	mat.set_shader_parameter("u_flip_x", 1.0 if flip_x else 0.0)
	mat.set_shader_parameter("u_enable_stars", 1.0 if enable_stars else 0.0)
	mat.set_shader_parameter("u_white_glow_strength", glow_strength)
	return mat


static func create_lich_rig() -> Dictionary:
	_ensure_resources()
	var body := Node3D.new()
	body.name = "LichBody"

	var sprite_rig := Node3D.new()
	sprite_rig.name = "SpriteRig"
	sprite_rig.rotation_order = EULER_ORDER_YXZ
	sprite_rig.rotation_degrees = Vector3(LICH_TILT_DEG, 0.0, 0.0)
	body.add_child(sprite_rig)

	var front_frames: Array = _torso_frames["front"] as Array
	var torso_inst := MeshInstance3D.new()
	torso_inst.name = "TorsoSprite"
	torso_inst.mesh = _get_torso_mesh()
	torso_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torso_inst.material_override = _create_lich_material(front_frames[0] as Texture2D, true, false, 0.42)
	sprite_rig.add_child(torso_inst)

	var torso_half_h: float = 40.0 * PIXEL_SIZE
	var head_anchor := Node3D.new()
	head_anchor.name = "HeadAnchor"
	head_anchor.position = Vector3(0.0, torso_half_h - (16.0 - HEAD_TOP_OFFSET_PX) * PIXEL_SIZE, 0.06)
	sprite_rig.add_child(head_anchor)

	var mantle_inst := MeshInstance3D.new()
	mantle_inst.name = "MantleBackSprite"
	mantle_inst.mesh = _get_quad32_mesh()
	mantle_inst.position = Vector3(0.0, 0.0, -0.02)
	mantle_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mantle_inst.material_override = _create_lich_material(_head_textures["mantle_back"] as Texture2D, false, false, 0.35)
	head_anchor.add_child(mantle_inst)

	var jaw_inst := MeshInstance3D.new()
	jaw_inst.name = "JawSprite"
	jaw_inst.mesh = _get_quad32_mesh()
	jaw_inst.position = Vector3(0.0, 0.0, -0.01)
	jaw_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jaw_inst.material_override = _create_lich_material(_head_textures["jawbone"] as Texture2D, false, false, 0.35)
	head_anchor.add_child(jaw_inst)

	var head_inst := MeshInstance3D.new()
	head_inst.name = "HeadSprite"
	head_inst.mesh = _get_quad32_mesh()
	head_inst.position = Vector3.ZERO
	head_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_inst.material_override = _create_lich_material(_head_textures["idle"] as Texture2D, false, false, 0.38)
	head_anchor.add_child(head_inst)

	var hat_inst := MeshInstance3D.new()
	hat_inst.name = "SantaHat"
	hat_inst.mesh = _get_santa_hat_mesh()
	hat_inst.position = Vector3(0.0, 9.5 * PIXEL_SIZE, 0.02)
	hat_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hat_inst.material_override = _get_santa_hat_material()
	hat_inst.visible = CBForestVisuals.is_winter_active()
	head_anchor.add_child(hat_inst)

	var idle_frames: Array = _hand_anims["idle"] as Array
	var first_hand_tex: Texture2D = idle_frames[0] as Texture2D

	var left_hand := Node3D.new()
	left_hand.name = "LichLeftHand"
	var left_sprite := MeshInstance3D.new()
	left_sprite.name = "HandSprite"
	left_sprite.mesh = _get_hand_mesh()
	left_sprite.rotation_order = EULER_ORDER_YXZ
	left_sprite.rotation_degrees = Vector3(LICH_TILT_DEG, 0.0, 0.0)
	left_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	left_sprite.material_override = _create_lich_material(first_hand_tex, false, false, 0.45)
	left_hand.add_child(left_sprite)

	var right_hand := Node3D.new()
	right_hand.name = "LichRightHand"
	var right_sprite := MeshInstance3D.new()
	right_sprite.name = "HandSprite"
	right_sprite.mesh = _get_hand_mesh()
	right_sprite.rotation_order = EULER_ORDER_YXZ
	right_sprite.rotation_degrees = Vector3(LICH_TILT_DEG, 0.0, 0.0)
	right_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	right_sprite.material_override = _create_lich_material(first_hand_tex, false, true, 0.45)
	right_hand.add_child(right_sprite)

	return {
		"body": body,
		"left_hand": left_hand,
		"right_hand": right_hand,
	}


static func get_mood_emotion(mood: CBLichMind.Mood) -> String:
	match mood:
		CBLichMind.Mood.PLAYFUL:
			return "happy"
		CBLichMind.Mood.OBSERVE, CBLichMind.Mood.MERCY_TEST:
			return "curious"
		CBLichMind.Mood.CATASTROPHE:
			return "angry"
		_:
			return "idle"


static func get_hand_anim_for_move(move: CBTypes.LichMove) -> String:
	match move:
		CBTypes.LichMove.SUMMON_RARE_ENEMY, CBTypes.LichMove.PLACE_TRAP, CBTypes.LichMove.COMPLEX_TRAP:
			return "summon"
		CBTypes.LichMove.SHIFT_ROW, CBTypes.LichMove.SYMMETRY_SHIFT, CBTypes.LichMove.TEAR_ARENA, CBTypes.LichMove.SPLIT_TEAR, CBTypes.LichMove.CUSTOM_TEAR, CBTypes.LichMove.COMPRESS_ARENA, CBTypes.LichMove.ARENA_MORPH:
			return "deformation"
		CBTypes.LichMove.HAND_SLAM:
			return "smash"
		_:
			return "telekinesis"


static func _apply_hand_visual(
	hand_node: Node3D,
	is_right_hand: bool,
	side_name: String,
	anim_name: String,
	t: float,
	cam_yaw_deg: float,
	phase_offset: float
) -> void:
	if hand_node == null or not is_instance_valid(hand_node):
		return
	var hs: MeshInstance3D = hand_node.get_node_or_null("HandSprite") as MeshInstance3D
	if hs == null:
		return
	hs.rotation_degrees = Vector3(LICH_TILT_DEG, cam_yaw_deg, 0.0)
	if not (hs.material_override is ShaderMaterial):
		return

	var key: String = "idle"
	var flip_x: bool = false
	if anim_name == "idle" or anim_name.is_empty():
		if side_name == "left":
			key = "idle_rightside" if is_right_hand else "idle_leftside"
			flip_x = not is_right_hand
		elif side_name == "right":
			key = "idle_rightside" if is_right_hand else "idle_leftside"
			flip_x = is_right_hand
		else:
			key = "idle"
			flip_x = is_right_hand
	else:
		key = anim_name if _hand_anims.has(anim_name) else "idle"
		flip_x = (side_name == "right")

	var frames: Array = _hand_anims.get(key, _hand_anims["idle"]) as Array
	if frames.is_empty():
		return
	var fps: float = 12.0 if key == "idle" else 10.0
	var idx: int = int(floorf(maxf(0.0, t) * fps + (phase_offset if key == "idle" else 0.0))) % frames.size()
	var smat: ShaderMaterial = hs.material_override as ShaderMaterial
	smat.set_shader_parameter("u_sprite_tex", frames[idx] as Texture2D)
	smat.set_shader_parameter("u_flip_x", 1.0 if flip_x else 0.0)


static func update_lich_rig(
	body: Node3D,
	left_hand: Node3D,
	right_hand: Node3D,
	side_name: String,
	emotion: String,
	anim_time: float,
	jaw_open: float,
	cam_yaw_deg: float,
	left_hand_anim: String = "idle",
	right_hand_anim: String = "idle",
	hand_anim_time: float = -1.0
) -> void:
	_ensure_resources()
	if body == null or not is_instance_valid(body):
		return

	var sprite_rig: Node3D = body.get_node_or_null("SpriteRig") as Node3D
	if sprite_rig != null:
		sprite_rig.rotation_degrees = Vector3(LICH_TILT_DEG, cam_yaw_deg - body.rotation_degrees.y, 0.0)

		var torso_inst: MeshInstance3D = sprite_rig.get_node_or_null("TorsoSprite") as MeshInstance3D
		if torso_inst != null and torso_inst.material_override is ShaderMaterial:
			var t_arr: Array = _torso_frames.get(side_name, _torso_frames["front"]) as Array
			if not t_arr.is_empty():
				var t_idx: int = int(floorf(anim_time * 7.0)) % t_arr.size()
				(torso_inst.material_override as ShaderMaterial).set_shader_parameter("u_sprite_tex", t_arr[t_idx] as Texture2D)

		var head_anchor: Node3D = sprite_rig.get_node_or_null("HeadAnchor") as Node3D
		if head_anchor != null:
			var mantle_inst: MeshInstance3D = head_anchor.get_node_or_null("MantleBackSprite") as MeshInstance3D
			var head_inst: MeshInstance3D = head_anchor.get_node_or_null("HeadSprite") as MeshInstance3D
			var jaw_inst: MeshInstance3D = head_anchor.get_node_or_null("JawSprite") as MeshInstance3D
			var is_front: bool = (side_name == "front")
			if mantle_inst != null:
				mantle_inst.visible = is_front
			if head_inst != null and head_inst.material_override is ShaderMaterial:
				var h_key: String = emotion if is_front else ("leftside" if side_name == "left" else "rightside")
				var h_tex: Texture2D = _head_textures.get(h_key, _head_textures["idle"]) as Texture2D
				(head_inst.material_override as ShaderMaterial).set_shader_parameter("u_sprite_tex", h_tex)
			if jaw_inst != null:
				jaw_inst.visible = is_front
				jaw_inst.position.y = -clampf(jaw_open, 0.0, 1.0) * (5.0 * PIXEL_SIZE)
			var hat_inst: MeshInstance3D = head_anchor.get_node_or_null("SantaHat") as MeshInstance3D
			if hat_inst != null:
				hat_inst.visible = CBForestVisuals.is_winter_active()
				hat_inst.scale.x = -1.0 if side_name == "left" else 1.0

	var ht: float = hand_anim_time if hand_anim_time >= 0.0 else anim_time
	_apply_hand_visual(left_hand, false, side_name, left_hand_anim, anim_time if left_hand_anim == "idle" else ht, cam_yaw_deg, 0.0)
	_apply_hand_visual(right_hand, true, side_name, right_hand_anim, anim_time if right_hand_anim == "idle" else ht, cam_yaw_deg, 10.0)


static func _build_centered_quad(width: float, height: float) -> ArrayMesh:
	var hw: float = width * 0.5
	var hh: float = height * 0.5
	var verts := PackedVector3Array([
		Vector3(-hw, hh, 0.0),
		Vector3(hw, hh, 0.0),
		Vector3(hw, -hh, 0.0),
		Vector3(-hw, -hh, 0.0),
	])
	var norms := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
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
