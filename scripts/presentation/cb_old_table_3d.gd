class_name CBOldTable3D
extends Node3D

## 2.5D Reverse Side of the Board ("CBContractTable3D"): flat Sprite3D table + vertical LichGazeRig3D.
## Zero physics/collision nodes. Supports instant mode for headless verification.

const TABLE_TOP_Y: float = 0.05
const FLIP_IN_DURATION: float = 0.28
const FLIP_OUT_DURATION: float = 0.20
const WOOD_DESK_TEX_PATH: String = "res://assets/ui/wooden_desk.png"
const CARPET_TEX_PATH: String = "res://assets/ui/carpet.png"
const TABLE_PIXEL_SCALE: int = 3
const WOOD_DESK_LUT: Array[String] = ["171C1F", "241D29", "3B2631", "52303C"]
const CARPET_LUT: Array[String] = ["100F24", "222034", "45283C"]

static var _wood_desk_tiled_tex: ImageTexture = null
static var _carpet_tiled_tex: ImageTexture = null

var _theme: CBTableTheme = null
var _board_pivot: Node3D = null
var _cloth_sprite: Sprite3D = null
var _frame_sprite: Sprite3D = null

var _gaze_rig: Node3D = null
var _torso_sprite: Sprite3D = null
var _head_sprite: Sprite3D = null
var _eyes_sprite: Sprite3D = null
var _jaw_sprite: Sprite3D = null

var _eyes_base_pos: Vector3 = Vector3(0.0, 2.35, 0.04)
var _jaw_base_pos: Vector3 = Vector3(0.0, 1.98, 0.03)
var _table_tween: Tween = null
var _jaw_tween: Tween = null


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
	_frame_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_frame_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_board_pivot.add_child(_frame_sprite)

	_cloth_sprite = Sprite3D.new()
	_cloth_sprite.name = "ClothSprite3D"
	_cloth_sprite.rotation_degrees = Vector3(-90.0, -2.0, 0.0)
	_cloth_sprite.position = Vector3(0.0, 0.03, 0.0)
	_cloth_sprite.pixel_size = 0.009
	_cloth_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_cloth_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_board_pivot.add_child(_cloth_sprite)

	_gaze_rig = Node3D.new()
	_gaze_rig.name = "LichGazeRig3D"
	_gaze_rig.position = Vector3(0.0, 0.0, -3.4)
	add_child(_gaze_rig)

	_torso_sprite = Sprite3D.new()
	_torso_sprite.name = "TorsoSprite3D"
	_torso_sprite.position = Vector3(0.0, 1.35, 0.0)
	_torso_sprite.pixel_size = 0.0045
	_torso_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_gaze_rig.add_child(_torso_sprite)

	_head_sprite = Sprite3D.new()
	_head_sprite.name = "HeadSprite3D"
	_head_sprite.position = Vector3(0.0, 2.25, 0.02)
	_head_sprite.pixel_size = 0.0045
	_head_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_gaze_rig.add_child(_head_sprite)

	_eyes_sprite = Sprite3D.new()
	_eyes_sprite.name = "EyesSprite3D"
	_eyes_sprite.position = _eyes_base_pos
	_eyes_sprite.pixel_size = 0.0045
	_eyes_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_gaze_rig.add_child(_eyes_sprite)

	_jaw_sprite = Sprite3D.new()
	_jaw_sprite.name = "JawSprite3D"
	_jaw_sprite.position = _jaw_base_pos
	_jaw_sprite.pixel_size = 0.0045
	_jaw_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_gaze_rig.add_child(_jaw_sprite)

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


func _apply_theme_textures() -> void:
	if _theme == null:
		return
	if _frame_sprite != null:
		var wood_tex: Texture2D = _theme.table_frame_tex if _theme.table_frame_tex != null else _get_wood_desk_texture()
		_frame_sprite.texture = wood_tex if wood_tex != null else CBTableTheme.make_solid_texture(Vector2i(960, 560), _theme.frame_color)
	if _cloth_sprite != null:
		var carpet_tex: Texture2D = _theme.table_cloth_tex if _theme.table_cloth_tex != null else _get_carpet_texture()
		_cloth_sprite.texture = carpet_tex if carpet_tex != null else CBTableTheme.make_solid_texture(Vector2i(900, 500), _theme.cloth_color)
	if _torso_sprite != null:
		_torso_sprite.texture = _theme.lich_torso_tex if _theme.lich_torso_tex != null else CBTableTheme.make_solid_texture(Vector2i(420, 320), _theme.lich_cloak_color)
	if _head_sprite != null:
		_head_sprite.texture = _theme.lich_head_neutral_tex if _theme.lich_head_neutral_tex != null else CBTableTheme.make_solid_texture(Vector2i(200, 220), _theme.lich_bone_color)
	if _eyes_sprite != null:
		_eyes_sprite.texture = _theme.lich_eyes_tex if _theme.lich_eyes_tex != null else CBTableTheme.make_solid_texture(Vector2i(96, 28), _theme.lich_eye_color)
	if _jaw_sprite != null:
		_jaw_sprite.texture = _theme.lich_jaw_tex if _theme.lich_jaw_tex != null else CBTableTheme.make_solid_texture(Vector2i(110, 44), _theme.lich_bone_color.darkened(0.16))


func set_gaze_mood(mood: int, poke_count: int) -> void:
	ensure_visuals()
	if _head_sprite == null or _theme == null:
		return
	if poke_count >= 3 or mood == CBLichMind.Mood.HERD or mood == CBLichMind.Mood.AMBUSH or mood == CBLichMind.Mood.CATASTROPHE:
		if _theme.lich_head_annoyed_tex != null:
			_head_sprite.texture = _theme.lich_head_annoyed_tex
		_head_sprite.modulate = Color(1.0, 0.88, 0.86, 1.0)
		if _eyes_sprite != null:
			_eyes_sprite.modulate = Color("#e6482e")
	elif mood == CBLichMind.Mood.PLAYFUL or mood == CBLichMind.Mood.MERCY_TEST:
		if _theme.lich_head_amused_tex != null:
			_head_sprite.texture = _theme.lich_head_amused_tex
		_head_sprite.modulate = Color(1.0, 0.98, 0.92, 1.0)
		if _eyes_sprite != null:
			_eyes_sprite.modulate = Color("#f4b41b")
	else:
		if _theme.lich_head_neutral_tex != null:
			_head_sprite.texture = _theme.lich_head_neutral_tex
		_head_sprite.modulate = Color.WHITE
		if _eyes_sprite != null:
			_eyes_sprite.modulate = Color.WHITE


func update_eye_tracking(norm_cursor: Vector2) -> void:
	if _eyes_sprite == null:
		return
	var ox: float = clampf(norm_cursor.x, -1.0, 1.0) * 0.08
	var oy: float = clampf(-norm_cursor.y, -1.0, 1.0) * 0.05
	_eyes_sprite.position = _eyes_base_pos + Vector3(ox, oy, 0.0)


func pulse_jaw(speaking: bool) -> void:
	if _jaw_sprite == null:
		return
	if _jaw_tween != null and is_instance_valid(_jaw_tween):
		_jaw_tween.kill()
		_jaw_tween = null
	if not speaking or not is_inside_tree():
		_jaw_sprite.position = _jaw_base_pos
		return
	_jaw_tween = create_tween()
	_jaw_tween.tween_property(_jaw_sprite, "position", _jaw_base_pos + Vector3(0.0, -0.07, 0.0), 0.08)
	_jaw_tween.tween_property(_jaw_sprite, "position", _jaw_base_pos, 0.10)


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
