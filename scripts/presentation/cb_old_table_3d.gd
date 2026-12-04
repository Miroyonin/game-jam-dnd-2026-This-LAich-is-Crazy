class_name CBOldTable3D
extends Node3D

## 2.5D Reverse Side of the Board ("CBContractTable3D"): flat Sprite3D table + vertical LichGazeRig3D.
## Zero physics/collision nodes. Supports instant mode for headless verification.

const TABLE_TOP_Y: float = 0.05
const FLIP_IN_DURATION: float = 0.28
const FLIP_OUT_DURATION: float = 0.20
const WOOD_DESK_TEX_PATH: String = "res://assets/ui/wooden_desk.png"
const CARPET_TEX_PATH: String = "res://assets/ui/carpet.png"
const TABLE_LICH_DIR: String = "res://assets/lich/table"
const TABLE_LICH_SHADER_PATH: String = "res://shaders/cb_lich_table_sprite.gdshader"
const TABLE_LICH_PIXEL_SIZE: float = 0.036
const TABLE_LICH_SPRITE_PX: Vector2 = Vector2(64.0, 128.0)
const TABLE_LICH_ANIM_FPS: float = 6.0
const TABLE_LICH_FRAME_COUNT: int = 6
const EYE_ORIGIN_OFFSET_Y_NORM: float = -0.42
const TABLE_PIXEL_SCALE: int = 3
const WOOD_DESK_LUT: Array[String] = ["171C1F", "241D29", "3B2631", "52303C"]
const CARPET_LUT: Array[String] = ["100F24", "222034", "45283C"]

static var _wood_desk_tiled_tex: ImageTexture = null
static var _carpet_tiled_tex: ImageTexture = null
static var _table_lich_shader: Shader = null
static var _table_lich_frames: Dictionary = {}

var _theme: CBTableTheme = null
var _board_pivot: Node3D = null
var _cloth_sprite: Sprite3D = null
var _frame_sprite: Sprite3D = null

var _gaze_rig: Node3D = null
var _lich_body_mesh: MeshInstance3D = null
var _lich_body_mat: ShaderMaterial = null
var _eyes_sprite: Sprite3D = null

var _eyes_base_pos: Vector3 = Vector3(0.0, 2.25, 0.02)
var _gaze_base_y: float = 0.0
var _table_variant: int = 0
var _is_angry: bool = false
var _anim_time: float = 0.0
var _anim_frame_idx: int = -1
var _table_tween: Tween = null
var _jaw_tween: Tween = null
var _intro_darkness: float = 0.0
var _snap_tween: Tween = null


func _ready() -> void:
	if _theme == null:
		_theme = CBTableTheme.load_or_default()
	ensure_visuals()
	visible = false


func _exit_tree() -> void:
	_kill_tween()
	if _jaw_tween != null and is_instance_valid(_jaw_tween):
		_jaw_tween.kill()
		_jaw_tween = null
	if _snap_tween != null and is_instance_valid(_snap_tween):
		_snap_tween.kill()
		_snap_tween = null


func set_theme(p_theme: CBTableTheme) -> void:
	_theme = p_theme if p_theme != null else CBTableTheme.new()
	if _board_pivot != null:
		_apply_theme_textures()


func ensure_visuals() -> void:
	if _board_pivot != null:
		return
	if _theme == null:
		_theme = CBTableTheme.load_or_default()

	_board_pivot = Node3D.new()
	_board_pivot.name = "OldTableMeshRoot"
	add_child(_board_pivot)

	_frame_sprite = Sprite3D.new()
	_frame_sprite.name = "FrameSprite3D"
	_frame_sprite.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_frame_sprite.position = Vector3(0.0, 0.0, 0.0)
	_frame_sprite.pixel_size = 0.011
	_frame_sprite.modulate = Color(0.76, 0.74, 0.80, 1.0)
	_frame_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_frame_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_board_pivot.add_child(_frame_sprite)

	_cloth_sprite = Sprite3D.new()
	_cloth_sprite.name = "ClothSprite3D"
	_cloth_sprite.rotation_degrees = Vector3(-90.0, -2.0, 0.0)
	_cloth_sprite.position = Vector3(0.0, 0.03, 0.0)
	_cloth_sprite.pixel_size = 0.009
	_cloth_sprite.modulate = Color(0.76, 0.74, 0.80, 1.0)
	_cloth_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_cloth_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_board_pivot.add_child(_cloth_sprite)

	_gaze_rig = Node3D.new()
	_gaze_rig.name = "LichGazeRig3D"
	_gaze_rig.position = Vector3(0.0, _gaze_base_y, -3.4)
	add_child(_gaze_rig)

	_lich_body_mesh = MeshInstance3D.new()
	_lich_body_mesh.name = "LichBodyMesh3D"
	var quad := QuadMesh.new()
	quad.size = TABLE_LICH_SPRITE_PX * TABLE_LICH_PIXEL_SIZE
	_lich_body_mesh.mesh = quad
	_lich_body_mesh.position = Vector3(0.0, 2.25, 0.0)
	if _table_lich_shader == null and ResourceLoader.exists(TABLE_LICH_SHADER_PATH):
		_table_lich_shader = load(TABLE_LICH_SHADER_PATH) as Shader
	if _table_lich_shader != null:
		_lich_body_mat = ShaderMaterial.new()
		_lich_body_mat.shader = _table_lich_shader
		_lich_body_mesh.material_override = _lich_body_mat
	else:
		var fallback_mat := StandardMaterial3D.new()
		fallback_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fallback_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		fallback_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_lich_body_mesh.material_override = fallback_mat
	_gaze_rig.add_child(_lich_body_mesh)

	_eyes_sprite = Sprite3D.new()
	_eyes_sprite.name = "EyesSprite3D"
	_eyes_sprite.position = _eyes_base_pos
	_eyes_sprite.pixel_size = TABLE_LICH_PIXEL_SIZE
	_eyes_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_eyes_sprite.shaded = false
	_eyes_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_gaze_rig.add_child(_eyes_sprite)

	_apply_theme_textures()


static func _load_rgba8_image(path: String) -> Image:
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


static func _get_wood_desk_texture() -> ImageTexture:
	if _wood_desk_tiled_tex != null:
		return _wood_desk_tiled_tex
	var src: Image = _load_rgba8_image(WOOD_DESK_TEX_PATH)
	if src == null:
		return null
	var colors: Array[Color] = []
	for hex_c: String in WOOD_DESK_LUT:
		colors.append(Color(hex_c))
	var tile := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	for y: int in range(src.get_height()):
		for x: int in range(src.get_width()):
			var px: Color = src.get_pixel(x, y)
			var idx: int = 0
			if px.r >= 0.1941:
				idx = 3
			elif px.r >= 0.1451:
				idx = 2
			elif px.r >= 0.1137:
				idx = 1
			var mapped: Color = colors[idx]
			mapped.a = px.a
			tile.set_pixel(x, y, mapped)
	var tw: int = tile.get_width() * TABLE_PIXEL_SCALE
	var th: int = tile.get_height() * TABLE_PIXEL_SCALE
	tile.resize(tw, th, Image.INTERPOLATE_NEAREST)
	var cols: int = 10
	var rows: int = 6
	var out := Image.create(tw * cols, th * rows, false, Image.FORMAT_RGBA8)
	var src_rect := Rect2i(0, 0, tw, th)
	for ry: int in range(rows):
		for cx: int in range(cols):
			out.blit_rect(tile, src_rect, Vector2i(cx * tw, ry * th))
	_wood_desk_tiled_tex = ImageTexture.create_from_image(out)
	return _wood_desk_tiled_tex


static func _get_carpet_texture() -> ImageTexture:
	if _carpet_tiled_tex != null:
		return _carpet_tiled_tex
	var src: Image = _load_rgba8_image(CARPET_TEX_PATH)
	if src == null or src.get_width() < 64:
		return null
	var colors: Array[Color] = []
	for hex_c: String in CARPET_LUT:
		colors.append(Color(hex_c))
	var recolored := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	for y: int in range(src.get_height()):
		for x: int in range(src.get_width()):
			var px: Color = src.get_pixel(x, y)
			if px.a < 0.1:
				recolored.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var idx: int = 0
			if px.r >= 0.1569:
				idx = 2
			elif px.r >= 0.0961:
				idx = 1
			var mapped: Color = colors[idx]
			mapped.a = px.a
			recolored.set_pixel(x, y, mapped)
	var main_tile: Image = recolored.get_region(Rect2i(0, 0, 32, 32))
	var right_edge: Image = recolored.get_region(Rect2i(32, 0, 32, 32))
	var left_edge: Image = right_edge.duplicate() as Image
	left_edge.flip_x()
	var ts: int = 32 * TABLE_PIXEL_SCALE
	main_tile.resize(ts, ts, Image.INTERPOLATE_NEAREST)
	right_edge.resize(ts, ts, Image.INTERPOLATE_NEAREST)
	left_edge.resize(ts, ts, Image.INTERPOLATE_NEAREST)
	var cols: int = 8
	var rows: int = 8
	var out := Image.create(ts * cols, ts * rows, false, Image.FORMAT_RGBA8)
	var src_rect := Rect2i(0, 0, ts, ts)
	for ry: int in range(rows):
		for cx: int in range(cols):
			var stamp: Image = main_tile
			if cx == 0:
				stamp = left_edge
			elif cx == cols - 1:
				stamp = right_edge
			out.blit_rect(stamp, src_rect, Vector2i(cx * ts, ry * ts))
	_carpet_tiled_tex = ImageTexture.create_from_image(out)
	return _carpet_tiled_tex


func _process(delta: float) -> void:
	if not visible or _gaze_rig == null:
		return
	_anim_time += delta
	var frame_idx: int = int(floor(_anim_time * TABLE_LICH_ANIM_FPS)) % TABLE_LICH_FRAME_COUNT
	if frame_idx != _anim_frame_idx:
		_apply_lich_frame(frame_idx)


func roll_session_variation() -> void:
	_table_variant = randi() % 2
	_anim_time = 0.0
	_anim_frame_idx = -1
	_apply_lich_frame(0)


static func _get_table_lich_anim_frames(anim_key: String) -> Array[Texture2D]:
	if _table_lich_frames.has(anim_key):
		return _table_lich_frames[anim_key] as Array[Texture2D]
	var arr: Array[Texture2D] = []
	for i: int in range(1, TABLE_LICH_FRAME_COUNT + 1):
		var path: String = "%s/%s_%d.png" % [TABLE_LICH_DIR, anim_key, i]
		var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
		arr.append(tex)
	_table_lich_frames[anim_key] = arr
	return arr


func _get_active_anim_name() -> String:
	if _is_angry:
		return "angry_2" if _table_variant == 1 else "angry"
	return "idle_2" if _table_variant == 1 else "idle"


func _apply_lich_frame(frame_idx: int) -> void:
	_anim_frame_idx = frame_idx
	var anim_name: String = _get_active_anim_name()
	var body_frames: Array[Texture2D] = _get_table_lich_anim_frames(anim_name)
	var eye_frames: Array[Texture2D] = _get_table_lich_anim_frames("eye_%s" % anim_name)
	var body_tex: Texture2D = body_frames[frame_idx] if frame_idx >= 0 and frame_idx < body_frames.size() else null
	var eye_tex: Texture2D = eye_frames[frame_idx] if frame_idx >= 0 and frame_idx < eye_frames.size() else null

	if body_tex != null:
		if _lich_body_mat != null:
			_lich_body_mat.set_shader_parameter("u_sprite_tex", body_tex)
		elif _lich_body_mesh != null and _lich_body_mesh.material_override is StandardMaterial3D:
			(_lich_body_mesh.material_override as StandardMaterial3D).albedo_texture = body_tex
	if _eyes_sprite != null:
		_eyes_sprite.texture = eye_tex


func _apply_theme_textures() -> void:
	if _theme == null:
		return
	if _frame_sprite != null:
		var wood_tex: Texture2D = _theme.table_frame_tex if _theme.table_frame_tex != null else _get_wood_desk_texture()
		_frame_sprite.texture = wood_tex if wood_tex != null else CBTableTheme.make_solid_texture(Vector2i(960, 560), _theme.frame_color)
	if _cloth_sprite != null:
		var carpet_tex: Texture2D = _theme.table_cloth_tex if _theme.table_cloth_tex != null else _get_carpet_texture()
		_cloth_sprite.texture = carpet_tex if carpet_tex != null else CBTableTheme.make_solid_texture(Vector2i(900, 500), _theme.cloth_color)
	_apply_lich_frame(maxi(0, _anim_frame_idx))


func set_gaze_mood(mood: int, poke_count: int) -> void:
	ensure_visuals()
	var next_angry: bool = (
		poke_count >= 3
		or mood == CBLichMind.Mood.HERD
		or mood == CBLichMind.Mood.AMBUSH
		or mood == CBLichMind.Mood.CATASTROPHE
	)
	_is_angry = next_angry
	if _lich_body_mat != null:
		var tint: Color = Color(1.0, 0.92, 0.90, 1.0) if _is_angry else Color.WHITE
		var final_col: Color = tint.lerp(Color(0.0, 0.0, 0.0, 1.0), _intro_darkness)
		_lich_body_mat.set_shader_parameter("u_modulate", final_col)
	if _eyes_sprite != null:
		var eye_col: Color = _eyes_sprite.modulate
		eye_col.r = 1.0
		eye_col.g = 1.0
		eye_col.b = 1.0
		_eyes_sprite.modulate = eye_col
	_apply_lich_frame(maxi(0, _anim_frame_idx))


func set_intro_darkness(darkness: float) -> void:
	ensure_visuals()
	_intro_darkness = clampf(darkness, 0.0, 1.0)
	var target_tint: Color = Color(1.0, 0.92, 0.90, 1.0) if _is_angry else Color.WHITE
	var final_col: Color = target_tint.lerp(Color(0.0, 0.0, 0.0, 1.0), _intro_darkness)
	if _lich_body_mat != null:
		_lich_body_mat.set_shader_parameter("u_modulate", final_col)


func set_eyes_alpha(alpha: float) -> void:
	ensure_visuals()
	if _eyes_sprite != null:
		_eyes_sprite.modulate.a = clampf(alpha, 0.0, 1.0)


func play_snap_gesture(is_sharp: bool, on_snap_peak: Callable = Callable()) -> void:
	ensure_visuals()
	if _snap_tween != null and is_instance_valid(_snap_tween):
		_snap_tween.kill()
		_snap_tween = null
	if DisplayServer.get_name() == "headless" or not is_inside_tree() or _gaze_rig == null:
		if _gaze_rig != null:
			_gaze_rig.position.y = _gaze_base_y
			_gaze_rig.scale = Vector3.ONE
		if on_snap_peak.is_valid():
			on_snap_peak.call()
		return
	_snap_tween = create_tween()
	var peak_y: float = _gaze_base_y + (0.09 if is_sharp else 0.05)
	_snap_tween.tween_property(_gaze_rig, "position:y", peak_y, 0.06)
	_snap_tween.parallel().tween_property(_gaze_rig, "scale", Vector3(1.03, 0.98, 1.0), 0.06)
	_snap_tween.tween_callback(func() -> void:
		if on_snap_peak.is_valid():
			on_snap_peak.call()
	)
	_snap_tween.tween_property(_gaze_rig, "position:y", _gaze_base_y, 0.05)
	_snap_tween.parallel().tween_property(_gaze_rig, "scale", Vector3.ONE, 0.05)


func update_eye_tracking(norm_cursor: Vector2) -> void:
	if _eyes_sprite == null:
		return
	var rel_y: float = norm_cursor.y - EYE_ORIGIN_OFFSET_Y_NORM
	var py: int = 0
	if rel_y < -0.18:
		py = 1
	elif rel_y > 0.18:
		py = -1
	var px: int = clampi(int(round(norm_cursor.x * 1.5)), -1, 1) if py != 0 else clampi(int(round(norm_cursor.x * 2.3)), -2, 2)
	_eyes_sprite.position = _eyes_base_pos + Vector3(float(px) * TABLE_LICH_PIXEL_SIZE, float(py) * TABLE_LICH_PIXEL_SIZE, 0.0)


func pulse_jaw(speaking: bool) -> void:
	if _gaze_rig == null:
		return
	if _jaw_tween != null and is_instance_valid(_jaw_tween):
		_jaw_tween.kill()
		_jaw_tween = null
	if not speaking or not is_inside_tree():
		_gaze_rig.position.y = _gaze_base_y
		return
	_jaw_tween = create_tween()
	_jaw_tween.tween_property(_gaze_rig, "position:y", _gaze_base_y + 0.05, 0.08)
	_jaw_tween.tween_property(_gaze_rig, "position:y", _gaze_base_y, 0.10)


func get_table_top_y() -> float:
	return TABLE_TOP_Y


func play_flip_in(anchor_world: Vector3, instant: bool = false, camera_yaw_deg: float = 0.0) -> void:
	ensure_visuals()
	_kill_tween()
	var target_pos := Vector3(anchor_world.x, 0.0, anchor_world.z)
	position = target_pos
	rotation_degrees = Vector3(0.0, camera_yaw_deg, 0.0)
	visible = true
	if instant or not is_inside_tree():
		_board_pivot.rotation_degrees = Vector3.ZERO
		if _gaze_rig != null:
			_gaze_rig.visible = true
			_gaze_rig.scale = Vector3.ONE
		return
	_board_pivot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	if _gaze_rig != null:
		_gaze_rig.visible = true
		_gaze_rig.scale = Vector3(1.0, 0.01, 1.0)
	_table_tween = create_tween()
	_table_tween.tween_property(_board_pivot, "rotation_degrees:x", 0.0, FLIP_IN_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _gaze_rig != null:
		_table_tween.parallel().tween_property(_gaze_rig, "scale:y", 1.0, FLIP_IN_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func play_flip_out(instant: bool = false, on_edge: Callable = Callable()) -> void:
	ensure_visuals()
	_kill_tween()
	if _snap_tween != null and is_instance_valid(_snap_tween):
		_snap_tween.kill()
		_snap_tween = null
	if instant or not is_inside_tree() or not visible:
		visible = false
		_board_pivot.rotation_degrees = Vector3.ZERO
		if on_edge.is_valid():
			on_edge.call()
		return
	_table_tween = create_tween()
	_table_tween.tween_property(_board_pivot, "rotation_degrees:x", 90.0, FLIP_OUT_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _gaze_rig != null:
		_table_tween.parallel().tween_property(_gaze_rig, "scale:y", 0.01, FLIP_OUT_DURATION * 0.7)
	_table_tween.tween_callback(func() -> void:
		visible = false
		_board_pivot.rotation_degrees = Vector3.ZERO
		if on_edge.is_valid():
			on_edge.call()
	)


func show_table(anchor_world: Vector3, immediate: bool = false) -> void:
	play_flip_in(anchor_world, immediate)


func hide_table(immediate: bool = false) -> void:
	play_flip_out(immediate)


func _kill_tween() -> void:
	if _table_tween != null and is_instance_valid(_table_tween):
		_table_tween.kill()
	_table_tween = null
