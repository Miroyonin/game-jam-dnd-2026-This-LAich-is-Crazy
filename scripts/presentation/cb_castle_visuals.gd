class_name CBCastleVisuals
extends RefCounted

## Shared gl_compatibility meshes, LUT textures, and cached ShaderMaterials for Castle & Bridge tiles.

const CASTLE_TILES_LUT: Array[String] = ["000000", "0d0a0c", "17192e", "1f2930", "373732", "373732"]
const DUNGEON_TILES_LUT: Array[String] = ["000000", "0a0a0d", "1e1128", "43173a", "334e44", "334e44"]
const BOSS_SANCTUM_TILES_LUT: Array[String] = ["000000", "0e0608", "1a0d12", "321520", "59222c", "6e4838"]
const BOSS_SANCTUM_WALLS_LUT: Array[String] = ["000000", "070810", "0f1320", "192032", "263046", "3a465e"]
const DUNGEON_VAR2_NOISE_THRESHOLD: float = -0.11
const BRIDGE_LUT: Array[String] = ["22162cff", "371f39ff", "45283cff"]
const CASTLE_PROPS_LUT: Array[String] = ["00000000", "11111eff", "2c2a3fff", "50433bff", "675f4eff", "837060ff", "ddd17bff", "ffffffff"]
const CASTLE_DECOR_LUT: Array[String] = ["00000000", "0e0c1bff", "371816ff", "69603bff", "69603bff", "868b48ff", "868b48ff", "868b48ff"]
const DUNGEON_PROPS_LUT: Array[String] = ["00000000", "111111ff", "20131eff", "67384bff", "67384bff", "d1a0a0ff", "d1a0a0ff", "eed5b0ff"]
const DUNGEON_DECOR_LUT: Array[String] = ["00000000", "040404ff", "040404ff", "1a1a1eff", "352539ff", "5d3f52ff", "ddd17bff", "ffffffff"]
const ENEMIES_LUT: Array[String] = ["00000000", "2c0404ff", "561622ff", "94241fff", "eeafa1ff"]

const FLOOR_SHADER_PATH: String = "res://shaders/cb_forest_floor_tile.gdshader"
const CASTLE_TILESET_PATH: String = "res://assets/castle/tileset_castle_grascale.png"
const BRIDGE_TEX_PATH: String = "res://assets/castle/bridge_tile.png"
const CASTLE_PROPS_TEX_PATH: String = "res://assets/castle/castle_props.png"
const CASTLE_DECOR_TEX_PATH: String = "res://assets/castle/сastle_decor.png"
const DUNGEON_PROPS_TEX_PATH: String = "res://assets/dungeon/dungeon_props.png"
const DUNGEON_DECOR_TEX_PATH: String = "res://assets/dungeon/dungeon decor.png"
const ENEMIES_TEX_PATH: String = "res://assets/enemies/enemies.png"
const ENEMY_SHADER_PATH: String = "res://shaders/cb_enemy_sprite.gdshader"
const ARROW_DIR_PREFIX: String = "res://assets/ui/telegraphs/arrow_sign_lefttoright"
const ARROW_SHADER_PATH: String = "res://shaders/cb_telegraph_arrow.gdshader"
const CASTLE_PROP_SHADER_PATH: String = "res://shaders/cb_castle_prop.gdshader"
const BRAZIER_LIGHT_SHADER_PATH: String = "res://shaders/cb_brazier_fakelight.gdshader"
const CASTLE_DECOR_CHANCE: float = 0.30
const DUNGEON_DECOR_CHANCE: float = 0.34
const PROP_CENTER_Z_OFFSET: float = 0.26

static var _floor_shader: Shader = null
static var _castle_tileset_tex: Texture2D = null
static var _castle_lut_tex: ImageTexture = null
static var _castle_mat_cache: Dictionary = {}
static var _dungeon_lut_tex: ImageTexture = null
static var _dungeon_mat_cache: Dictionary = {}
static var _boss_sanctum_lut_tex: ImageTexture = null
static var _boss_sanctum_mat_cache: Dictionary = {}
static var _boss_sanctum_wall_lut_tex: ImageTexture = null
static var _boss_sanctum_wall_mat: ShaderMaterial = null
static var _wall_box_mesh: ArrayMesh = null
static var _arrow_strip_tex: ImageTexture = null
static var _arrow_shader: Shader = null
static var _arrow_quad_mesh: QuadMesh = null
static var _arrow_mat_cache: Dictionary = {}

static var _bridge_tex_variants: Array[ImageTexture] = []
static var _bridge_mat_cache: Dictionary = {}
static var _bridge_top_mesh: QuadMesh = null
static var _bridge_beam_mesh: BoxMesh = null
static var _bridge_beam_mat: StandardMaterial3D = null

static var _castle_props_tex: Texture2D = null
static var _castle_props_lut_tex: ImageTexture = null
static var _castle_decor_tex: Texture2D = null
static var _castle_decor_lut_tex: ImageTexture = null
static var _dungeon_props_tex: Texture2D = null
static var _dungeon_props_lut_tex: ImageTexture = null
static var _dungeon_decor_tex: Texture2D = null
static var _dungeon_decor_lut_tex: ImageTexture = null
static var _enemies_tex: Texture2D = null
static var _enemies_lut_tex: ImageTexture = null
static var _enemy_shader: Shader = null
static var _enemy_quad_mesh: ArrayMesh = null
static var _castle_prop_shader: Shader = null
static var _brazier_light_shader: Shader = null
static var _castle_prop_mesh: ArrayMesh = null
static var _castle_decor_mesh: QuadMesh = null
static var _spike_trap_mesh: QuadMesh = null
static var _brazier_floor_light_mesh: QuadMesh = null
static var _brazier_halo_mesh: QuadMesh = null
static var _ember_mesh: QuadMesh = null
static var _ember_grad: Gradient = null
static var _castle_prop_mat_cache: Dictionary = {}
static var _castle_decor_mat_cache: Dictionary = {}
static var _dungeon_prop_mat_cache: Dictionary = {}
static var _dungeon_decor_mat_cache: Dictionary = {}
static var _brazier_light_mat_cache: Dictionary = {}


static func _ensure_castle_resources() -> void:
	if _floor_shader == null:
		_floor_shader = load(FLOOR_SHADER_PATH) as Shader
	if _castle_tileset_tex == null and ResourceLoader.exists(CASTLE_TILESET_PATH):
		_castle_tileset_tex = load(CASTLE_TILESET_PATH) as Texture2D
	if _castle_lut_tex == null:
		var img: Image = Image.create(CASTLE_TILES_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(CASTLE_TILES_LUT.size()):
			img.set_pixel(i, 0, Color(CASTLE_TILES_LUT[i]))
		_castle_lut_tex = ImageTexture.create_from_image(img)
	if _dungeon_lut_tex == null:
		var d_img: Image = Image.create(DUNGEON_TILES_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(DUNGEON_TILES_LUT.size()):
			d_img.set_pixel(i, 0, Color(DUNGEON_TILES_LUT[i]))
		_dungeon_lut_tex = ImageTexture.create_from_image(d_img)
	if _boss_sanctum_lut_tex == null:
		var bs_img: Image = Image.create(BOSS_SANCTUM_TILES_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(BOSS_SANCTUM_TILES_LUT.size()):
			bs_img.set_pixel(i, 0, Color(BOSS_SANCTUM_TILES_LUT[i]))
		_boss_sanctum_lut_tex = ImageTexture.create_from_image(bs_img)
	if _boss_sanctum_wall_lut_tex == null:
		var bsw_img: Image = Image.create(BOSS_SANCTUM_WALLS_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(BOSS_SANCTUM_WALLS_LUT.size()):
			bsw_img.set_pixel(i, 0, Color(BOSS_SANCTUM_WALLS_LUT[i]))
		_boss_sanctum_wall_lut_tex = ImageTexture.create_from_image(bsw_img)


static func get_dungeon_variation(cell: Vector2i, seed_val: int) -> int:
	var noise: FastNoiseLite = CBForestVisuals._get_noise(seed_val + 911)
	return 1 if noise.get_noise_2d(float(cell.x), float(cell.y)) > DUNGEON_VAR2_NOISE_THRESHOLD else 0


static func get_dungeon_floor_spec(cell: Vector2i, grid: Dictionary, seed_val: int) -> Dictionary:
	var variation: int = get_dungeon_variation(cell, seed_val)
	var rng: RandomNumberGenerator = CBForestVisuals._make_cell_rng(cell, seed_val, 1)
	var col: int = CBForestVisuals._pick_deterministic_base_col(cell, variation, seed_val)
	if variation == 0:
		var check_order: Array[Array] = [
			[Vector2i(-1, 0), 5],
			[Vector2i(1, 0), 6],
			[Vector2i(0, -1), 7],
			[Vector2i(0, 1), 8],
		]
		for item: Array in check_order:
			if get_dungeon_variation(cell + (item[0] as Vector2i), seed_val) == 1:
				col = item[1] as int
				break
	return {
		"variation": variation,
		"col": col,
		"rot": rng.randi_range(0, 3),
		"neighbor_mask": CBForestVisuals.get_cell_neighbor_mask(cell, grid),
		"relief_y": CBForestVisuals.get_cell_relief_y(cell, seed_val),
	}


static func get_dungeon_floor_material(
	col: int,
	variation: int,
	rot_idx: int,
	is_skip_warning: bool = false
) -> ShaderMaterial:
	_ensure_castle_resources()
	var clamped_col: int = clampi(col, 0, 8)
	var clamped_var: int = clampi(variation, 0, 1)
	var clamped_rot: int = clampi(rot_idx, 0, 3)
	var warn_flag: int = 1 if is_skip_warning else 0
	var key := Vector4i(clamped_col, clamped_var, clamped_rot, warn_flag)
	if _dungeon_mat_cache.has(key):
		return _dungeon_mat_cache[key] as ShaderMaterial

	var mat := ShaderMaterial.new()
	mat.shader = _floor_shader
	mat.set_shader_parameter("u_tileset_tex", _castle_tileset_tex)
	mat.set_shader_parameter("u_palette_tex", _dungeon_lut_tex)
	mat.set_shader_parameter("u_palette_size", 6.0)
	mat.set_shader_parameter("u_tile_col", float(clamped_col))
	mat.set_shader_parameter("u_variation", float(clamped_var))
	mat.set_shader_parameter("u_rot_idx", float(clamped_rot))
	mat.set_shader_parameter("u_warn_tint", 0.55 if is_skip_warning else 0.0)
	_dungeon_mat_cache[key] = mat
	return mat


static func get_boss_sanctum_floor_material(
	col: int,
	variation: int,
	rot_idx: int,
	is_skip_warning: bool = false
) -> ShaderMaterial:
	_ensure_castle_resources()
	var clamped_col: int = clampi(col, 0, 8)
	var clamped_var: int = clampi(variation, 0, 1)
	var clamped_rot: int = clampi(rot_idx, 0, 3)
	var warn_flag: int = 1 if is_skip_warning else 0
	var key := Vector4i(clamped_col, clamped_var, clamped_rot, warn_flag)
	if _boss_sanctum_mat_cache.has(key):
		return _boss_sanctum_mat_cache[key] as ShaderMaterial

	var mat := ShaderMaterial.new()
	mat.shader = _floor_shader
	mat.set_shader_parameter("u_tileset_tex", _castle_tileset_tex)
	mat.set_shader_parameter("u_palette_tex", _boss_sanctum_lut_tex)
	mat.set_shader_parameter("u_palette_size", 6.0)
	mat.set_shader_parameter("u_tile_col", float(clamped_col))
	mat.set_shader_parameter("u_variation", float(clamped_var))
	mat.set_shader_parameter("u_rot_idx", float(clamped_rot))
	mat.set_shader_parameter("u_warn_tint", 0.55 if is_skip_warning else 0.0)
	_boss_sanctum_mat_cache[key] = mat
	return mat


static func get_wall_box_mesh() -> ArrayMesh:
	if _wall_box_mesh == null:
		_wall_box_mesh = CBForestVisuals._build_tile_box_mesh(1.0, 0.95)
	return _wall_box_mesh


static func get_boss_sanctum_wall_material() -> ShaderMaterial:
	_ensure_castle_resources()
	if _boss_sanctum_wall_mat != null:
		return _boss_sanctum_wall_mat
	var mat := ShaderMaterial.new()
	mat.shader = _floor_shader
	mat.set_shader_parameter("u_tileset_tex", _castle_tileset_tex)
	mat.set_shader_parameter("u_palette_tex", _boss_sanctum_wall_lut_tex)
	mat.set_shader_parameter("u_palette_size", 6.0)
	mat.set_shader_parameter("u_tile_col", 0.0)
	mat.set_shader_parameter("u_variation", 1.0)
	mat.set_shader_parameter("u_rot_idx", 0.0)
	mat.set_shader_parameter("u_warn_tint", 0.0)
	_boss_sanctum_wall_mat = mat
	return _boss_sanctum_wall_mat


static func get_wall_material_for_biome(biome: CBTypes.Biome) -> Material:
	if biome == CBTypes.Biome.FOREST:
		return CBForestVisuals.get_floor_material(0, 1, 0, false)
	if biome == CBTypes.Biome.CASTLE:
		return get_castle_floor_material(0, 1, 0, false)
	if biome == CBTypes.Biome.DUNGEON:
		return get_dungeon_floor_material(0, 1, 0, false)
	if biome == CBTypes.Biome.BOSS_SANCTUM:
		return get_boss_sanctum_wall_material()
	return CBPalette.make_mat(CBPalette.WALL)


static func add_animated_arrow_telegraph(parent: Node3D, dir: Vector2i, color: Color) -> void:
	if _arrow_shader == null and ResourceLoader.exists(ARROW_SHADER_PATH):
		_arrow_shader = load(ARROW_SHADER_PATH) as Shader
	if _arrow_quad_mesh == null:
		_arrow_quad_mesh = QuadMesh.new()
		_arrow_quad_mesh.size = Vector2(0.76, 0.76)
	if _arrow_strip_tex == null:
		var strip_img: Image = Image.create(13 * 64, 64, false, Image.FORMAT_RGBA8)
		for fi: int in range(13):
			var p: String = "%s%d.png" % [ARROW_DIR_PREFIX, fi + 1]
			if ResourceLoader.exists(p):
				var ftex: Texture2D = load(p) as Texture2D
				if ftex != null:
					var fimg: Image = ftex.get_image()
					if fimg != null and not fimg.is_empty():
						if fimg.is_compressed():
							fimg.decompress()
						if fimg.get_format() != Image.FORMAT_RGBA8:
							fimg.convert(Image.FORMAT_RGBA8)
						strip_img.blit_rect(fimg, Rect2i(0, 0, mini(64, fimg.get_width()), mini(64, fimg.get_height())), Vector2i(fi * 64, 0))
		_arrow_strip_tex = ImageTexture.create_from_image(strip_img)

	var col_key: String = color.to_html(true)
	var mat: ShaderMaterial
	if _arrow_mat_cache.has(col_key):
		mat = _arrow_mat_cache[col_key] as ShaderMaterial
	else:
		mat = ShaderMaterial.new()
		mat.shader = _arrow_shader
		mat.set_shader_parameter("u_strip_tex", _arrow_strip_tex)
		mat.set_shader_parameter("u_frames", 13.0)
		mat.set_shader_parameter("u_fps", 14.0)
		mat.set_shader_parameter("u_color", color)
		_arrow_mat_cache[col_key] = mat

	var arrow_holder := Node3D.new()
	arrow_holder.name = "AnimatedArrow"
	if dir != Vector2i.ZERO:
		arrow_holder.rotation.y = atan2(-float(dir.y), float(dir.x))
	var quad := MeshInstance3D.new()
	quad.mesh = _arrow_quad_mesh
	quad.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	quad.position = Vector3(0.0, 0.02, 0.0)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.material_override = mat
	arrow_holder.add_child(quad)
	parent.add_child(arrow_holder)


static func get_castle_floor_material(
	col: int,
	variation: int,
	rot_idx: int,
	is_skip_warning: bool = false
) -> ShaderMaterial:
	_ensure_castle_resources()
	var clamped_col: int = clampi(col, 0, 8)
	var clamped_var: int = clampi(variation, 0, 1)
	var clamped_rot: int = clampi(rot_idx, 0, 3)
	var warn_flag: int = 1 if is_skip_warning else 0
	var key := Vector4i(clamped_col, clamped_var, clamped_rot, warn_flag)
	if _castle_mat_cache.has(key):
		return _castle_mat_cache[key] as ShaderMaterial

	var mat := ShaderMaterial.new()
	mat.shader = _floor_shader
	mat.set_shader_parameter("u_tileset_tex", _castle_tileset_tex)
	mat.set_shader_parameter("u_palette_tex", _castle_lut_tex)
	mat.set_shader_parameter("u_palette_size", 6.0)
	mat.set_shader_parameter("u_tile_col", float(clamped_col))
	mat.set_shader_parameter("u_variation", float(clamped_var))
	mat.set_shader_parameter("u_rot_idx", float(clamped_rot))
	mat.set_shader_parameter("u_warn_tint", 0.55 if is_skip_warning else 0.0)
	_castle_mat_cache[key] = mat
	return mat


static func _ensure_bridge_textures() -> void:
	if not _bridge_tex_variants.is_empty():
		return
	if not ResourceLoader.exists(BRIDGE_TEX_PATH):
		return
	var src_tex: Texture2D = load(BRIDGE_TEX_PATH) as Texture2D
	if src_tex == null:
		return
	var src_img: Image = src_tex.get_image()
	if src_img == null or src_img.is_empty() or src_img.get_width() < 64:
		return
	if src_img.is_compressed():
		src_img.decompress()
	if src_img.get_format() != Image.FORMAT_RGBA8:
		src_img.convert(Image.FORMAT_RGBA8)

	var recolored: Image = Image.create(src_img.get_width(), src_img.get_height(), false, Image.FORMAT_RGBA8)
	var colors: Array[Color] = []
	for hex_c: String in BRIDGE_LUT:
		colors.append(Color(hex_c))
	for y: int in range(src_img.get_height()):
		for x: int in range(src_img.get_width()):
			var px: Color = src_img.get_pixel(x, y)
			if px.a < 0.1:
				recolored.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var idx: int = 0
			if px.r >= 0.1647:
				idx = 2
			elif px.r >= 0.1235:
				idx = 1
			var mapped: Color = colors[idx]
			mapped.a = px.a
			recolored.set_pixel(x, y, mapped)

	# [0] = main (left 32x32), [1] = right edge (right 32x32), [2] = left edge (mirrored right edge)
	var main_img: Image = recolored.get_region(Rect2i(0, 0, 32, 32))
	var right_img: Image = recolored.get_region(Rect2i(32, 0, 32, 32))
	var left_img: Image = right_img.duplicate() as Image
	left_img.flip_x()
	_bridge_tex_variants = [
		ImageTexture.create_from_image(main_img),
		ImageTexture.create_from_image(right_img),
		ImageTexture.create_from_image(left_img),
	]


static func _get_bridge_material(variant_idx: int, is_skip_warning: bool) -> StandardMaterial3D:
	_ensure_bridge_textures()
	var v_idx: int = clampi(variant_idx, 0, maxi(0, _bridge_tex_variants.size() - 1))
	var warn_flag: int = 1 if is_skip_warning else 0
	var key := Vector2i(v_idx, warn_flag)
	if _bridge_mat_cache.has(key):
		return _bridge_mat_cache[key] as StandardMaterial3D

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if v_idx < _bridge_tex_variants.size():
		mat.albedo_texture = _bridge_tex_variants[v_idx]
	mat.albedo_color = Color(1.25, 0.85, 1.35, 1.0) if is_skip_warning else Color.WHITE
	_bridge_mat_cache[key] = mat
	return mat


static func add_bridge_visuals(root: Node3D, cell: Vector2i, is_skip_warning: bool = false) -> void:
	if _bridge_top_mesh == null:
		_bridge_top_mesh = QuadMesh.new()
		_bridge_top_mesh.size = Vector2(1.0, 1.0)
	if _bridge_beam_mesh == null:
		_bridge_beam_mesh = BoxMesh.new()
		_bridge_beam_mesh.size = Vector3(0.56, 0.14, 0.96)
	if _bridge_beam_mat == null:
		_bridge_beam_mat = StandardMaterial3D.new()
		_bridge_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bridge_beam_mat.albedo_color = Color("#180f22")

	var variant_idx: int = 0
	if cell.x == 0:
		variant_idx = 2
	elif cell.x == 3:
		variant_idx = 1

	var top := MeshInstance3D.new()
	top.name = "Floor"
	top.mesh = _bridge_top_mesh
	top.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	top.position = Vector3(0.0, 0.0, 0.0)
	top.material_override = _get_bridge_material(variant_idx, is_skip_warning)
	root.add_child(top)

	var beam := MeshInstance3D.new()
	beam.name = "BridgeBeam"
	beam.mesh = _bridge_beam_mesh
	var beam_x: float = 0.16 if cell.x == 0 else (-0.16 if cell.x == 3 else 0.0)
	beam.position = Vector3(beam_x, -0.09, 0.0)
	beam.material_override = _bridge_beam_mat
	root.add_child(beam)


static func _ensure_castle_prop_resources() -> void:
	if _castle_prop_shader == null and ResourceLoader.exists(CASTLE_PROP_SHADER_PATH):
		_castle_prop_shader = load(CASTLE_PROP_SHADER_PATH) as Shader
	if _brazier_light_shader == null and ResourceLoader.exists(BRAZIER_LIGHT_SHADER_PATH):
		_brazier_light_shader = load(BRAZIER_LIGHT_SHADER_PATH) as Shader
	if _castle_props_tex == null and ResourceLoader.exists(CASTLE_PROPS_TEX_PATH):
		_castle_props_tex = load(CASTLE_PROPS_TEX_PATH) as Texture2D
	if _castle_props_lut_tex == null:
		var img: Image = Image.create(CASTLE_PROPS_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(CASTLE_PROPS_LUT.size()):
			img.set_pixel(i, 0, Color(CASTLE_PROPS_LUT[i]))
		_castle_props_lut_tex = ImageTexture.create_from_image(img)
	if _castle_decor_tex == null and ResourceLoader.exists(CASTLE_DECOR_TEX_PATH):
		_castle_decor_tex = load(CASTLE_DECOR_TEX_PATH) as Texture2D
	if _castle_decor_lut_tex == null:
		var cd_img: Image = Image.create(CASTLE_DECOR_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(CASTLE_DECOR_LUT.size()):
			cd_img.set_pixel(i, 0, Color(CASTLE_DECOR_LUT[i]))
		_castle_decor_lut_tex = ImageTexture.create_from_image(cd_img)
	if _dungeon_props_tex == null and ResourceLoader.exists(DUNGEON_PROPS_TEX_PATH):
		_dungeon_props_tex = load(DUNGEON_PROPS_TEX_PATH) as Texture2D
	if _dungeon_props_lut_tex == null:
		var dp_img: Image = Image.create(DUNGEON_PROPS_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(DUNGEON_PROPS_LUT.size()):
			dp_img.set_pixel(i, 0, Color(DUNGEON_PROPS_LUT[i]))
		_dungeon_props_lut_tex = ImageTexture.create_from_image(dp_img)
	if _dungeon_decor_tex == null and ResourceLoader.exists(DUNGEON_DECOR_TEX_PATH):
		_dungeon_decor_tex = load(DUNGEON_DECOR_TEX_PATH) as Texture2D
	if _dungeon_decor_lut_tex == null:
		var dd_img: Image = Image.create(DUNGEON_DECOR_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(DUNGEON_DECOR_LUT.size()):
			dd_img.set_pixel(i, 0, Color(DUNGEON_DECOR_LUT[i]))
		_dungeon_decor_lut_tex = ImageTexture.create_from_image(dd_img)
	if _castle_decor_mesh == null:
		_castle_decor_mesh = QuadMesh.new()
		_castle_decor_mesh.size = Vector2(0.86, 1.72)
	if _castle_prop_mesh == null:
		var hw: float = 0.52
		var h: float = 2.08
		var verts := PackedVector3Array([
			Vector3(-hw, h, 0.0),
			Vector3(hw, h, 0.0),
			Vector3(hw, 0.0, 0.0),
			Vector3(-hw, 0.0, 0.0),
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
		_castle_prop_mesh = ArrayMesh.new()
		_castle_prop_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _spike_trap_mesh == null:
		_spike_trap_mesh = QuadMesh.new()
		_spike_trap_mesh.size = Vector2(0.96, 1.92)
	if _brazier_floor_light_mesh == null:
		_brazier_floor_light_mesh = QuadMesh.new()
		_brazier_floor_light_mesh.size = Vector2(1.75, 1.75)
	if _brazier_halo_mesh == null:
		_brazier_halo_mesh = QuadMesh.new()
		_brazier_halo_mesh.size = Vector2(0.90, 0.90)


static func get_castle_prop_spec(cell: Vector2i, seed_val: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(Vector3i(cell.x, cell.y, seed_val + 409)))
	var roll: float = rng.randf()
	var col: int = 0
	if roll < 0.55:
		col = rng.randi_range(0, 4) # Pillars / arch
	elif roll < 0.80:
		col = rng.randi_range(5, 6) # Braziers
	else:
		col = rng.randi_range(7, 8) # Armor stand / weapon rack
	return {
		"category": "castle_prop",
		"sprite": col,
		"phase": rng.randf(),
		"flip_x": rng.randf() < 0.5,
		"scale": rng.randf_range(0.94, 1.04),
	}


static func _get_castle_prop_material(col: int, mask_mode: int, phase: float, use_dungeon_palette: bool = false) -> ShaderMaterial:
	_ensure_castle_prop_resources()
	var phase_bucket: int = clampi(int(roundf(clampf(phase, 0.0, 1.0) * 10.0)), 0, 10)
	var key := Vector4i(col, mask_mode, phase_bucket, 1 if use_dungeon_palette else 0)
	if _castle_prop_mat_cache.has(key):
		return _castle_prop_mat_cache[key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = _castle_prop_shader
	mat.set_shader_parameter("u_props_tex", _castle_props_tex)
	mat.set_shader_parameter("u_palette_tex", _dungeon_props_lut_tex if use_dungeon_palette else _castle_props_lut_tex)
	mat.set_shader_parameter("u_palette_size", 8.0)
	mat.set_shader_parameter("u_atlas_cols", 10.0)
	mat.set_shader_parameter("u_sprite_col", float(col))
	mat.set_shader_parameter("u_mask_mode", float(mask_mode))
	mat.set_shader_parameter("u_phase", float(phase_bucket) * 0.1)
	_castle_prop_mat_cache[key] = mat
	return mat


static func _get_brazier_light_material(phase: float, intensity: float) -> ShaderMaterial:
	_ensure_castle_prop_resources()
	var phase_bucket: int = clampi(int(roundf(clampf(phase, 0.0, 1.0) * 10.0)), 0, 10)
	var key := Vector2i(phase_bucket, int(roundf(intensity * 100.0)))
	if _brazier_light_mat_cache.has(key):
		return _brazier_light_mat_cache[key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = _brazier_light_shader
	mat.set_shader_parameter("u_intensity", intensity)
	mat.set_shader_parameter("u_phase", float(phase_bucket) * 0.1)
	_brazier_light_mat_cache[key] = mat
	return mat


static func add_castle_prop_visuals(tree_root: Node3D, prop_spec: Dictionary, use_dungeon_palette: bool = false) -> void:
	_ensure_castle_prop_resources()
	var col: int = clampi(int(prop_spec.get("sprite", 0)), 0, 8)
	var phase: float = float(prop_spec.get("phase", 0.0))
	var is_brazier: bool = (col == 5 or col == 6)
	var mask_mode: int = 1 if is_brazier else 0

	var prop_mesh := MeshInstance3D.new()
	prop_mesh.name = "CastleProp"
	prop_mesh.mesh = _castle_prop_mesh
	prop_mesh.material_override = _get_castle_prop_material(col, mask_mode, phase, use_dungeon_palette)
	prop_mesh.position = Vector3(0.0, 0.0, PROP_CENTER_Z_OFFSET)
	prop_mesh.set_meta("prop_z_offset", PROP_CENTER_Z_OFFSET)
	prop_mesh.rotation_order = EULER_ORDER_YXZ
	prop_mesh.rotation_degrees = Vector3(CBForestVisuals.PROP_TILT_DEG, 0.0, 0.0)
	var s: float = float(prop_spec.get("scale", 1.0))
	var sx: float = -s if bool(prop_spec.get("flip_x", false)) else s
	prop_mesh.scale = Vector3(sx, s, s)
	tree_root.add_child(prop_mesh)

	if is_brazier:
		var floor_glow := MeshInstance3D.new()
		floor_glow.name = "BrazierFloorGlow"
		floor_glow.mesh = _brazier_floor_light_mesh
		floor_glow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		floor_glow.position = Vector3(0.0, 0.03, 0.0)
		floor_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		floor_glow.material_override = _get_brazier_light_material(phase, 0.34)
		tree_root.add_child(floor_glow)

		var halo := MeshInstance3D.new()
		halo.name = "BrazierHalo"
		halo.mesh = _brazier_halo_mesh
		halo.position = Vector3(0.0, 0.62, 0.04 + PROP_CENTER_Z_OFFSET)
		halo.set_meta("prop_z_offset", 0.04 + PROP_CENTER_Z_OFFSET)
		halo.rotation_degrees = Vector3(CBForestVisuals.PROP_TILT_DEG, 0.0, 0.0)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.material_override = _get_brazier_light_material(phase, 0.42)
		tree_root.add_child(halo)

		var embers: CPUParticles3D = create_brazier_ember_particles()
		embers.position.z = 0.02 + PROP_CENTER_Z_OFFSET
		embers.set_meta("prop_z_offset", 0.02 + PROP_CENTER_Z_OFFSET)
		tree_root.add_child(embers)


static func create_brazier_ember_particles() -> CPUParticles3D:
	if _ember_mesh == null:
		_ember_mesh = QuadMesh.new()
		_ember_mesh.size = Vector2(0.055, 0.055)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_ember_mesh.material = mat
	if _ember_grad == null:
		_ember_grad = Gradient.new()
		_ember_grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 1.0),
			Color("#DDD17B"),
			Color(0.867, 0.820, 0.482, 0.0),
		])
		_ember_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])

	var p := CPUParticles3D.new()
	p.name = "BrazierEmberParticles"
	p.mesh = _ember_mesh
	p.color_ramp = _ember_grad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.18, 0.14, 0.08)
	p.position = Vector3(0.0, 1.38, 0.02)
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 22.0
	p.gravity = Vector3(0.0, 0.22, 0.0)
	p.initial_velocity_min = 0.28
	p.initial_velocity_max = 0.56
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.25
	p.amount = 6
	p.lifetime = 1.35
	p.preprocess = 0.5
	p.emitting = true
	return p


static func add_spike_trap_visuals(root: Node3D) -> void:
	_ensure_castle_prop_resources()
	var trap_mesh := MeshInstance3D.new()
	trap_mesh.name = "SpikeTrapVisual"
	trap_mesh.mesh = _spike_trap_mesh
	trap_mesh.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	trap_mesh.position = Vector3(0.0, 0.02, 0.0)
	trap_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trap_mesh.material_override = _get_castle_prop_material(9, 2, 0.0)
	root.add_child(trap_mesh)


static func _get_castle_decor_material(col: int) -> ShaderMaterial:
	_ensure_castle_prop_resources()
	var clamped_col: int = clampi(col, 0, 5)
	if _castle_decor_mat_cache.has(clamped_col):
		return _castle_decor_mat_cache[clamped_col] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = _castle_prop_shader
	mat.set_shader_parameter("u_props_tex", _castle_decor_tex)
	mat.set_shader_parameter("u_palette_tex", _castle_decor_lut_tex)
	mat.set_shader_parameter("u_palette_size", 8.0)
	mat.set_shader_parameter("u_atlas_cols", 6.0)
	mat.set_shader_parameter("u_sprite_col", float(clamped_col))
	mat.set_shader_parameter("u_mask_mode", 0.0)
	mat.set_shader_parameter("u_phase", 0.0)
	_castle_decor_mat_cache[clamped_col] = mat
	return mat


static func add_castle_floor_decor(root: Node3D, cell: Vector2i, seed_val: int) -> void:
	_ensure_castle_prop_resources()
	if _castle_decor_tex == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(Vector3i(cell.x, cell.y, seed_val + 733)))
	if rng.randf() >= CASTLE_DECOR_CHANCE:
		return
	var col: int = rng.randi_range(0, 5)
	var decor_mesh := MeshInstance3D.new()
	decor_mesh.name = "CastleDecor"
	decor_mesh.mesh = _castle_decor_mesh
	decor_mesh.rotation_order = EULER_ORDER_YXZ
	var yaw: float = float(rng.randi_range(0, 3)) * 90.0
	decor_mesh.rotation_degrees = Vector3(-90.0, yaw, 0.0)
	decor_mesh.position = Vector3(rng.randf_range(-0.08, 0.08), 0.015, rng.randf_range(-0.08, 0.08))
	var s: float = rng.randf_range(0.88, 1.06)
	var sx: float = -s if rng.randf() < 0.5 else s
	decor_mesh.scale = Vector3(sx, s, s)
	decor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	decor_mesh.material_override = _get_castle_decor_material(col)
	root.add_child(decor_mesh)


static func get_dungeon_prop_spec(cell: Vector2i, seed_val: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(Vector3i(cell.x, cell.y, seed_val + 1103)))
	return {
		"category": "dungeon_prop",
		"sprite": rng.randi_range(0, 9),
		"phase": rng.randf(),
		"flip_x": rng.randf() < 0.5,
		"scale": rng.randf_range(0.94, 1.05),
	}


static func _get_dungeon_prop_material(col: int, phase: float) -> ShaderMaterial:
	_ensure_castle_prop_resources()
	var clamped_col: int = clampi(col, 0, 9)
	var phase_bucket: int = clampi(int(roundf(clampf(phase, 0.0, 1.0) * 10.0)), 0, 10)
	var key := Vector2i(clamped_col, phase_bucket)
	if _dungeon_prop_mat_cache.has(key):
		return _dungeon_prop_mat_cache[key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = _castle_prop_shader
	mat.set_shader_parameter("u_props_tex", _dungeon_props_tex)
	mat.set_shader_parameter("u_palette_tex", _dungeon_props_lut_tex)
	mat.set_shader_parameter("u_palette_size", 8.0)
	mat.set_shader_parameter("u_atlas_cols", 10.0)
	mat.set_shader_parameter("u_sprite_col", float(clamped_col))
	mat.set_shader_parameter("u_mask_mode", 0.0)
	mat.set_shader_parameter("u_phase", float(phase_bucket) * 0.1)
	_dungeon_prop_mat_cache[key] = mat
	return mat


static func add_dungeon_prop_visuals(tree_root: Node3D, prop_spec: Dictionary) -> void:
	_ensure_castle_prop_resources()
	var col: int = clampi(int(prop_spec.get("sprite", 0)), 0, 9)
	var phase: float = float(prop_spec.get("phase", 0.0))
	var prop_mesh := MeshInstance3D.new()
	prop_mesh.name = "DungeonProp"
	prop_mesh.mesh = _castle_prop_mesh
	prop_mesh.material_override = _get_dungeon_prop_material(col, phase)
	prop_mesh.position = Vector3(0.0, 0.0, PROP_CENTER_Z_OFFSET)
	prop_mesh.set_meta("prop_z_offset", PROP_CENTER_Z_OFFSET)
	prop_mesh.rotation_order = EULER_ORDER_YXZ
	prop_mesh.rotation_degrees = Vector3(CBForestVisuals.PROP_TILT_DEG, 0.0, 0.0)
	var s: float = float(prop_spec.get("scale", 1.0))
	var sx: float = -s if bool(prop_spec.get("flip_x", false)) else s
	prop_mesh.scale = Vector3(sx, s, s)
	tree_root.add_child(prop_mesh)


static func _get_dungeon_decor_material(col: int, has_flame: bool, phase: float) -> ShaderMaterial:
	_ensure_castle_prop_resources()
	var clamped_col: int = clampi(col, 0, 7)
	var phase_bucket: int = clampi(int(roundf(clampf(phase, 0.0, 1.0) * 10.0)), 0, 10)
	var key := Vector3i(clamped_col, 1 if has_flame else 0, phase_bucket)
	if _dungeon_decor_mat_cache.has(key):
		return _dungeon_decor_mat_cache[key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = _castle_prop_shader
	mat.set_shader_parameter("u_props_tex", _dungeon_decor_tex)
	mat.set_shader_parameter("u_palette_tex", _dungeon_decor_lut_tex)
	mat.set_shader_parameter("u_palette_size", 8.0)
	mat.set_shader_parameter("u_atlas_cols", 8.0)
	mat.set_shader_parameter("u_sprite_col", float(clamped_col))
	mat.set_shader_parameter("u_mask_mode", 1.0 if has_flame else 0.0)
	mat.set_shader_parameter("u_flame_y_max", 0.65)
	mat.set_shader_parameter("u_phase", float(phase_bucket) * 0.1)
	_dungeon_decor_mat_cache[key] = mat
	return mat


static func add_dungeon_floor_decor(root: Node3D, cell: Vector2i, seed_val: int) -> void:
	_ensure_castle_prop_resources()
	if _dungeon_decor_tex == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(Vector3i(cell.x, cell.y, seed_val + 1409)))
	if rng.randf() >= DUNGEON_DECOR_CHANCE:
		return
	var col: int = rng.randi_range(0, 7)
	var has_flame: bool = (col == 0 or col == 1 or col == 3)
	var phase: float = rng.randf()
	var decor_mesh := MeshInstance3D.new()
	decor_mesh.name = "DungeonDecor"
	decor_mesh.mesh = _castle_prop_mesh if has_flame else _castle_decor_mesh
	decor_mesh.rotation_order = EULER_ORDER_YXZ
	if has_flame:
		decor_mesh.set_meta("is_forest_decor", true)
		decor_mesh.rotation_degrees = Vector3(CBForestVisuals.PROP_TILT_DEG, 0.0, 0.0)
		decor_mesh.position = Vector3(rng.randf_range(-0.14, 0.14), 0.0, rng.randf_range(-0.14, 0.14))
		var cs: float = rng.randf_range(0.62, 0.78)
		var csx: float = -cs if rng.randf() < 0.5 else cs
		decor_mesh.scale = Vector3(csx, cs, cs)
	else:
		var yaw: float = float(rng.randi_range(0, 3)) * 90.0
		decor_mesh.rotation_degrees = Vector3(-90.0, yaw, 0.0)
		decor_mesh.position = Vector3(rng.randf_range(-0.08, 0.08), 0.015, rng.randf_range(-0.08, 0.08))
		var s: float = rng.randf_range(0.84, 1.04)
		var sx: float = -s if rng.randf() < 0.5 else s
		decor_mesh.scale = Vector3(sx, s, s)
	decor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	decor_mesh.material_override = _get_dungeon_decor_material(col, has_flame, phase)
	root.add_child(decor_mesh)

	if has_flame:
		var floor_glow := MeshInstance3D.new()
		floor_glow.name = "CandleFloorGlow"
		floor_glow.mesh = _brazier_floor_light_mesh
		floor_glow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		floor_glow.position = Vector3(decor_mesh.position.x, 0.03, decor_mesh.position.z)
		floor_glow.scale = Vector3(0.55, 0.55, 0.55)
		floor_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		floor_glow.material_override = _get_brazier_light_material(phase, 0.24)
		root.add_child(floor_glow)


static func _ensure_enemy_sprite_resources() -> void:
	if _enemy_shader == null and ResourceLoader.exists(ENEMY_SHADER_PATH):
		_enemy_shader = load(ENEMY_SHADER_PATH) as Shader
	if _enemies_tex == null and ResourceLoader.exists(ENEMIES_TEX_PATH):
		_enemies_tex = load(ENEMIES_TEX_PATH) as Texture2D
	if _enemies_lut_tex == null:
		var img: Image = Image.create(ENEMIES_LUT.size(), 1, false, Image.FORMAT_RGBA8)
		for i: int in range(ENEMIES_LUT.size()):
			img.set_pixel(i, 0, Color(ENEMIES_LUT[i]))
		_enemies_lut_tex = ImageTexture.create_from_image(img)
	if _enemy_quad_mesh == null:
		var hw: float = 0.52
		var h: float = 1.04
		var verts := PackedVector3Array([
			Vector3(-hw, h, 0.0),
			Vector3(hw, h, 0.0),
			Vector3(hw, 0.0, 0.0),
			Vector3(-hw, 0.0, 0.0),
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
		_enemy_quad_mesh = ArrayMesh.new()
		_enemy_quad_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


static func add_enemy_sprite_visuals(root: Node3D, col: int, phase: float = 0.0) -> void:
	_ensure_enemy_sprite_resources()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _enemy_quad_mesh
	body.rotation_order = EULER_ORDER_YXZ
	body.rotation_degrees = Vector3(CBForestVisuals.PROP_TILT_DEG, 0.0, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = _enemy_shader
	mat.set_shader_parameter("u_tex", _enemies_tex)
	mat.set_shader_parameter("u_palette_tex", _enemies_lut_tex)
	mat.set_shader_parameter("u_palette_size", 5.0)
	mat.set_shader_parameter("u_cols", 4.0)
	mat.set_shader_parameter("u_rows", 6.0)
	mat.set_shader_parameter("u_col", float(clampi(col, 0, 3)))
	mat.set_shader_parameter("u_fps", 7.0)
	mat.set_shader_parameter("u_phase", clampf(phase, 0.0, 1.0))
	body.material_override = mat
	root.add_child(body)
