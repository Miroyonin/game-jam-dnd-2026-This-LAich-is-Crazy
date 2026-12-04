class_name CBForestVisuals
extends RefCounted

## Shared gl_compatibility meshes, LUT texture, and cached ShaderMaterials for Forest biome tiles & props.

const TILE_SIZE: float = 1.0
const TILE_HEIGHT: float = 0.45
const PROP_WIDTH: float = 1.05
const PROP_HEIGHT: float = 2.10
const DECOR_SIZE: float = 0.52
const PROP_TILT_DEG: float = -32.0
const NEW_YEAR_TREE_CHANCE: float = 0.01
const ROCK_PROP_CHANCE: float = 0.30
const GRASS_DECOR_CHANCE: float = 0.85
const BRICK_DECOR_CHANCE: float = 0.25
const NOISE_FREQUENCY: float = 0.22
const BRICKS_NOISE_THRESHOLD: float = 0.54
const RELIEF_AMP: float = 0.04

const TILES_LUT_COLORS: Array[String] = ["000000ff", "000000ff", "010f11ff", "0e1914ff", "191919ff", "5ea060ff"]
const TILES_WINTER_LUT_COLORS: Array[String] = ["070b19", "070b19", "100c26", "1a223b", "3c474e", "3c474e"]
const TREES_LUT_COLORS: Array[String] = ["000000ff", "0f0b22ff", "1a2634ff", "1f473eff", "2f6e49ff", "72a854ff"]
const TREES_WINTER_LUT_COLORS: Array[String] = ["000000ff", "0f0b22ff", "1a2634ff", "1f473eff", "739798", "72a854ff"]
const ROCKS_LUT_COLORS: Array[String] = ["000000ff", "0f0b22ff", "231f3fff", "3d3f54ff", "5c6078ff", "8b92a8ff"]
const DECOR_GRASS_LUT_COLORS: Array[String] = ["000000ff", "0f0b22ff", "17232dff", "1e4439ff", "2c6a47ff", "6aa154ff"]
const DECOR_LILROCKS_LUT_COLORS: Array[String] = ["000000ff", "0f0b22ff", "231f3fff", "373a4eff", "545870ff", "7d8399ff"]

const FLOOR_SHADER_PATH: String = "res://shaders/cb_forest_floor_tile.gdshader"
const PROP_SHADER_PATH: String = "res://shaders/cb_forest_prop_crossed.gdshader"
const NY_CONFETTI_SHADER_PATH: String = "res://shaders/cb_ny_confetti_particle.gdshader"
const TILESET_TEX_PATH: String = "res://assets/forest/tileset_floor_forest_grayscale.png"
const PROPS_TEX_PATH: String = "res://assets/forest/props_atlas_forest_grayscale.png"
const GRASS_TEX_PATH: String = "res://assets/forest/grass_atlas_forest_grayscale.png"
const LILROCKS_TEX_PATH: String = "res://assets/forest/lilrocks_atlas_forest_grayscale.png"

static var _lut_textures: Dictionary = {}
static var _work_lut_img: Image = null
static var _winter_blend: float = 0.0
static var _winter_triggered: bool = false
static var _winter_tween: Tween = null
static var _floor_mesh: ArrayMesh = null
static var _prop_mesh: ArrayMesh = null
static var _decor_mesh: ArrayMesh = null
static var _leaf_mesh: QuadMesh = null
static var _leaf_grad: Gradient = null
static var _ny_leaf_mesh: QuadMesh = null
static var _ny_leaf_grad: Gradient = null
static var _ny_initial_grad: Gradient = null
static var _rock_chip_mesh: QuadMesh = null
static var _rock_chip_grad: Gradient = null
static var _lich_lift_mesh: QuadMesh = null
static var _lich_lift_grad: Gradient = null
static var _lich_lift_initial_grad: Gradient = null
static var _floor_shader: Shader = null
static var _prop_shader: Shader = null
static var _tileset_tex: Texture2D = null
static var _props_tex: Texture2D = null
static var _grass_tex: Texture2D = null
static var _lilrocks_tex: Texture2D = null
static var _floor_mat_cache: Dictionary = {}
static var _prop_mat_cache: Dictionary = {}
static var _noise_cache: Dictionary = {}


static func _ensure_resources() -> void:
	if _floor_shader == null:
		_floor_shader = load(FLOOR_SHADER_PATH) as Shader
	if _prop_shader == null:
		_prop_shader = load(PROP_SHADER_PATH) as Shader
	if _tileset_tex == null:
		_tileset_tex = load(TILESET_TEX_PATH) as Texture2D
	if _props_tex == null:
		_props_tex = load(PROPS_TEX_PATH) as Texture2D
	if _grass_tex == null:
		_grass_tex = load(GRASS_TEX_PATH) as Texture2D
	if _lilrocks_tex == null:
		_lilrocks_tex = load(LILROCKS_TEX_PATH) as Texture2D


static func _get_lut_texture(category: String) -> ImageTexture:
	if _lut_textures.has(category):
		return _lut_textures[category] as ImageTexture

	var hex_list: Array[String] = _get_blended_hex_colors(category, _winter_blend)
	var img: Image = Image.create(hex_list.size(), 1, false, Image.FORMAT_RGBA8)
	for i: int in range(hex_list.size()):
		img.set_pixel(i, 0, Color(hex_list[i]))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_lut_textures[category] = tex
	return tex


static func _get_blended_hex_colors(category: String, t: float) -> Array[String]:
	if category == "rocks":
		return ROCKS_LUT_COLORS
	if category == "decor_grass":
		return DECOR_GRASS_LUT_COLORS
	if category == "decor_lilrocks":
		return DECOR_LILROCKS_LUT_COLORS
	if category == "trees":
		return TREES_WINTER_LUT_COLORS if t >= 0.999 else TREES_LUT_COLORS
	return TILES_WINTER_LUT_COLORS if t >= 0.999 else TILES_LUT_COLORS


static func set_winter_palette_blend(t: float) -> void:
	_winter_blend = clampf(t, 0.0, 1.0)
	if _work_lut_img == null:
		_work_lut_img = Image.create(6, 1, false, Image.FORMAT_RGBA8)

	if _lut_textures.has("tiles"):
		var tiles_tex: ImageTexture = _lut_textures["tiles"] as ImageTexture
		for i: int in range(6):
			_work_lut_img.set_pixel(i, 0, Color(TILES_LUT_COLORS[i]).lerp(Color(TILES_WINTER_LUT_COLORS[i]), _winter_blend))
		tiles_tex.update(_work_lut_img)

	if _lut_textures.has("trees"):
		var trees_tex: ImageTexture = _lut_textures["trees"] as ImageTexture
		for i: int in range(6):
			_work_lut_img.set_pixel(i, 0, Color(TREES_LUT_COLORS[i]).lerp(Color(TREES_WINTER_LUT_COLORS[i]), _winter_blend))
		trees_tex.update(_work_lut_img)

	if _leaf_grad != null:
		var winter_leaf := Color("#739798")
		var c0: Color = Color("#72a854").lerp(winter_leaf, _winter_blend)
		var c1: Color = Color("#2f6e49").lerp(winter_leaf, _winter_blend)
		var c2: Color = Color(c1.r, c1.g, c1.b, 0.0)
		_leaf_grad.colors = PackedColorArray([c0, c1, c2])


static func is_winter_active() -> bool:
	return _winter_triggered or _winter_blend > 0.01


static func trigger_winter_palette(host: Node, duration: float = 0.9) -> void:
	_winter_triggered = true
	if _winter_blend >= 0.999:
		return
	if _winter_tween != null and is_instance_valid(_winter_tween):
		_winter_tween.kill()
	if host == null or not host.is_inside_tree():
		set_winter_palette_blend(1.0)
		return
	_winter_tween = host.create_tween()
	_winter_tween.tween_method(set_winter_palette_blend, _winter_blend, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func reset_winter_palette() -> void:
	_winter_triggered = false
	if _winter_tween != null and is_instance_valid(_winter_tween):
		_winter_tween.kill()
	_winter_tween = null
	if _winter_blend > 0.0:
		set_winter_palette_blend(0.0)


static func get_floor_mesh() -> ArrayMesh:
	if _floor_mesh != null:
		return _floor_mesh
	_floor_mesh = _build_tile_box_mesh(TILE_SIZE, TILE_HEIGHT)
	return _floor_mesh


static func get_prop_mesh() -> ArrayMesh:
	if _prop_mesh != null:
		return _prop_mesh
	_prop_mesh = _build_isometric_prop_mesh(PROP_WIDTH, PROP_HEIGHT)
	return _prop_mesh


static func get_decor_mesh() -> ArrayMesh:
	if _decor_mesh != null:
		return _decor_mesh
	_decor_mesh = _build_isometric_prop_mesh(DECOR_SIZE, DECOR_SIZE)
	return _decor_mesh


static func get_floor_material(
	col: int,
	variation: int,
	rot_idx: int,
	is_skip_warning: bool = false
) -> ShaderMaterial:
	_ensure_resources()
	var clamped_col: int = clampi(col, 0, 8)
	var clamped_var: int = clampi(variation, 0, 1)
	var clamped_rot: int = clampi(rot_idx, 0, 3)
	var warn_flag: int = 1 if is_skip_warning else 0
	var key: Vector4i = Vector4i(clamped_col, clamped_var, clamped_rot, warn_flag)
	if _floor_mat_cache.has(key):
		return _floor_mat_cache[key] as ShaderMaterial

	var mat := ShaderMaterial.new()
	mat.shader = _floor_shader
	mat.set_shader_parameter("u_tileset_tex", _tileset_tex)
	mat.set_shader_parameter("u_palette_tex", _get_lut_texture("tiles"))
	mat.set_shader_parameter("u_palette_size", 6.0)
	mat.set_shader_parameter("u_tile_col", float(clamped_col))
	mat.set_shader_parameter("u_variation", float(clamped_var))
	mat.set_shader_parameter("u_rot_idx", float(clamped_rot))
	mat.set_shader_parameter("u_warn_tint", 0.55 if is_skip_warning else 0.0)
	_floor_mat_cache[key] = mat
	return mat


static func get_prop_material(
	sprite_col: int,
	wind_phase: float,
	wind_weight: float,
	category: String = "trees"
) -> ShaderMaterial:
	_ensure_resources()
	var clamped_col: int = clampi(sprite_col, 0, 9)
	var phase_bucket: int = clampi(int(roundf(clampf(wind_phase, 0.0, 1.0) * 10.0)), 0, 10)
	var weight_bucket: int = 1 if wind_weight > 0.5 else 0
	var key: String = "%s_%d_%d_%d" % [category, clamped_col, phase_bucket, weight_bucket]
	if _prop_mat_cache.has(key):
		return _prop_mat_cache[key] as ShaderMaterial

	var mat := ShaderMaterial.new()
	mat.shader = _prop_shader
	mat.set_shader_parameter("u_props_tex", _props_tex)
	mat.set_shader_parameter("u_palette_tex", _get_lut_texture(category))
	mat.set_shader_parameter("u_palette_size", 6.0)
	mat.set_shader_parameter("u_atlas_cols", 10.0)
	mat.set_shader_parameter("u_sprite_col", float(clamped_col))
	mat.set_shader_parameter("u_wind_phase", float(phase_bucket) * 0.1)
	mat.set_shader_parameter("u_wind_weight", 1.0 if weight_bucket == 1 else 0.0)
	_prop_mat_cache[key] = mat
	return mat


static func get_decor_material(
	sprite_col: int,
	wind_phase: float,
	is_grass: bool
) -> ShaderMaterial:
	_ensure_resources()
	var max_cols: int = 7 if is_grass else 4
	var clamped_col: int = clampi(sprite_col, 0, max_cols - 1)
	var phase_bucket: int = clampi(int(roundf(clampf(wind_phase, 0.0, 1.0) * 10.0)), 0, 10)
	var category: String = "decor_grass" if is_grass else "decor_lilrocks"
	var key: String = "%s_%d_%d" % [category, clamped_col, phase_bucket]
	if _prop_mat_cache.has(key):
		return _prop_mat_cache[key] as ShaderMaterial

	var mat := ShaderMaterial.new()
	mat.shader = _prop_shader
	mat.set_shader_parameter("u_props_tex", _grass_tex if is_grass else _lilrocks_tex)
	mat.set_shader_parameter("u_palette_tex", _get_lut_texture(category))
	mat.set_shader_parameter("u_palette_size", 6.0)
	mat.set_shader_parameter("u_atlas_cols", float(max_cols))
	mat.set_shader_parameter("u_sprite_col", float(clamped_col))
	mat.set_shader_parameter("u_wind_phase", float(phase_bucket) * 0.1)
	mat.set_shader_parameter("u_wind_weight", 0.7 if is_grass else 0.0)
	_prop_mat_cache[key] = mat
	return mat


static func get_cell_decor_specs(cell: Vector2i, variation: int, seed_val: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rng: RandomNumberGenerator = _make_cell_rng(cell, seed_val, 11)
	var chance: float = GRASS_DECOR_CHANCE if variation == 0 else BRICK_DECOR_CHANCE
	if rng.randf() > chance:
		return result

	var count: int = rng.randi_range(1, 2) if variation == 0 else 1
	for _i: int in range(count):
		var is_grass: bool = (variation == 0 and rng.randf() < 0.72) or (variation == 1 and rng.randf() < 0.25)
		var sprite_col: int = rng.randi_range(0, 6) if is_grass else rng.randi_range(0, 3)
		var edge_x: float = rng.randf_range(0.18, 0.34) * (-1.0 if rng.randf() < 0.5 else 1.0)
		var edge_z: float = rng.randf_range(0.18, 0.34) * (-1.0 if rng.randf() < 0.5 else 1.0)
		result.append({
			"is_grass": is_grass,
			"sprite": sprite_col,
			"phase": rng.randf(),
			"offset": Vector3(edge_x, 0.0, edge_z),
			"flip_x": rng.randf() < 0.5,
			"scale": rng.randf_range(0.75, 1.05),
		})
	return result


static func create_leaf_particles(is_burst: bool = false, is_new_year: bool = false) -> CPUParticles3D:
	if is_new_year:
		if _ny_leaf_mesh == null:
			_ny_leaf_mesh = QuadMesh.new()
			_ny_leaf_mesh.size = Vector2(0.095, 0.095)
			var ny_mat := ShaderMaterial.new()
			ny_mat.shader = load(NY_CONFETTI_SHADER_PATH) as Shader
			_ny_leaf_mesh.material = ny_mat
		if _ny_initial_grad == null:
			_ny_initial_grad = Gradient.new()
			_ny_initial_grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			_ny_initial_grad.colors = PackedColorArray([
				Color("#ffe038"),
				Color("#e63338"),
				Color("#73eff7"),
				Color("#d957d9"),
				Color("87c266ff"),
			])
			_ny_initial_grad.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
		if _ny_leaf_grad == null:
			_ny_leaf_grad = Gradient.new()
			_ny_leaf_grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.95), Color(1.0, 1.0, 1.0, 0.0)])
			_ny_leaf_grad.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	else:
		if _leaf_mesh == null:
			_leaf_mesh = QuadMesh.new()
			_leaf_mesh.size = Vector2(0.085, 0.085)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.vertex_color_use_as_albedo = true
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			_leaf_mesh.material = mat
		if _leaf_grad == null:
			_leaf_grad = Gradient.new()
			_leaf_grad.colors = PackedColorArray([Color("#72a854"), Color("#2f6e49"), Color(0.184, 0.431, 0.286, 0.0)])
			_leaf_grad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])

	var p := CPUParticles3D.new()
	p.mesh = _ny_leaf_mesh if is_new_year else _leaf_mesh
	p.color_ramp = _ny_leaf_grad if is_new_year else _leaf_grad
	if is_new_year:
		p.color_initial_ramp = _ny_initial_grad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.32, 0.28, 0.20)
	p.position = Vector3(0.0, 1.35, 0.0)
	p.direction = Vector3(-0.05, -1.0, 0.08)
	p.gravity = Vector3(-0.10, -0.10, 0.0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.25

	if is_burst:
		p.name = "BurstLeaves"
		p.amount = 8 if is_new_year else 5
		p.lifetime = 1.25
		p.one_shot = true
		p.explosiveness = 0.85
		p.spread = 36.0
		p.initial_velocity_min = 0.85
		p.initial_velocity_max = 1.65
	else:
		p.name = "AmbientLeaves"
		p.amount = 2 if is_new_year else 1
		p.lifetime = 2.3
		p.preprocess = 1.5
		p.spread = 12.0
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.3

	return p


static func create_rock_chip_particles(toward_player_dir: Vector3) -> CPUParticles3D:
	if _rock_chip_mesh == null:
		_rock_chip_mesh = QuadMesh.new()
		_rock_chip_mesh.size = Vector2(0.065, 0.065)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_rock_chip_mesh.material = mat
	if _rock_chip_grad == null:
		_rock_chip_grad = Gradient.new()
		_rock_chip_grad.colors = PackedColorArray([Color("282b52ff"), Color("434659ff"), Color(0.239, 0.247, 0.329, 0.0)])
		_rock_chip_grad.offsets = PackedFloat32Array([0.0, 0.60, 1.0])

	var dir: Vector3 = toward_player_dir.normalized() if toward_player_dir.length_squared() > 0.001 else Vector3(0.0, 0.5, 1.0)
	var p := CPUParticles3D.new()
	p.name = "RockChips"
	p.mesh = _rock_chip_mesh
	p.color_ramp = _rock_chip_grad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.16, 0.16, 0.16)
	p.position = Vector3(0.0, 0.45, 0.0)
	p.direction = -dir
	p.spread = 12.0
	p.gravity = Vector3(0.0, -4.5, 0.0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.4
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25
	p.amount = 3
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 0.90
	return p


static func create_lich_lift_particles() -> CPUParticles3D:
	if _lich_lift_mesh == null:
		_lich_lift_mesh = QuadMesh.new()
		_lich_lift_mesh.size = Vector2(0.075, 0.075)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_lich_lift_mesh.material = mat
	if _lich_lift_initial_grad == null:
		_lich_lift_initial_grad = Gradient.new()
		_lich_lift_initial_grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		_lich_lift_initial_grad.colors = PackedColorArray([
			Color("#b550ff"),
			Color("#d48aff"),
			Color("#8c3be0"),
			Color("#e9c4ff"),
		])
		_lich_lift_initial_grad.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	if _lich_lift_grad == null:
		_lich_lift_grad = Gradient.new()
		_lich_lift_grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.0),
			Color(1.0, 1.0, 1.0, 0.95),
			Color(1.0, 1.0, 1.0, 0.0),
		])
		_lich_lift_grad.offsets = PackedFloat32Array([0.0, 0.2, 1.0])

	var p := CPUParticles3D.new()
	p.name = "LichLiftParticles"
	p.mesh = _lich_lift_mesh
	p.color_initial_ramp = _lich_lift_initial_grad
	p.color_ramp = _lich_lift_grad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.36, 0.22, 0.22)
	p.position = Vector3(0.0, 0.35, 0.0)
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.gravity = Vector3(0.0, 0.95, 0.0)
	p.spread = 18.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.65
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -120.0
	p.angular_velocity_max = 120.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25
	p.amount = 6
	p.lifetime = 1.15
	p.preprocess = 0.45
	return p


static func _ensure_unique_prop_mat(prop_mesh: MeshInstance3D) -> void:
	if prop_mesh == null:
		return
	if not prop_mesh.has_meta("base_prop_mat"):
		var base_mat: Material = prop_mesh.material_override
		prop_mesh.set_meta("base_prop_mat", base_mat)
		if base_mat is ShaderMaterial:
			prop_mesh.material_override = (base_mat as ShaderMaterial).duplicate()


static func _maybe_restore_base_prop_mat(prop_mesh: MeshInstance3D) -> void:
	if prop_mesh == null or not prop_mesh.has_meta("base_prop_mat"):
		return
	if prop_mesh.material_override is ShaderMaterial:
		var smat: ShaderMaterial = prop_mesh.material_override as ShaderMaterial
		var hold_raw: Variant = smat.get_shader_parameter("u_lich_hold")
		var occ_raw: Variant = smat.get_shader_parameter("u_occlude_fade")
		var elec_raw: Variant = smat.get_shader_parameter("u_electrified")
		var hold_v: float = float(hold_raw) if hold_raw != null else 0.0
		var occ_v: float = float(occ_raw) if occ_raw != null else 0.0
		var elec_v: float = float(elec_raw) if elec_raw != null else 0.0
		if hold_v > 0.001 or occ_v > 0.001 or elec_v > 0.001:
			return
	var orig_mat: Material = prop_mesh.get_meta("base_prop_mat") as Material
	prop_mesh.material_override = orig_mat
	prop_mesh.remove_meta("base_prop_mat")


static func get_prop_mesh_node(tree_v: Node3D) -> MeshInstance3D:
	if tree_v == null or not is_instance_valid(tree_v):
		return null
	var prop_mesh: MeshInstance3D = tree_v.get_node_or_null("ForestProp") as MeshInstance3D
	if prop_mesh == null:
		prop_mesh = tree_v.get_node_or_null("CastleProp") as MeshInstance3D
	if prop_mesh == null:
		prop_mesh = tree_v.get_node_or_null("DungeonProp") as MeshInstance3D
	return prop_mesh


static func set_prop_lich_hold(tree_v: Node3D, active: bool, hold_value: float = 1.0) -> void:
	if tree_v == null or not is_instance_valid(tree_v):
		return
	var prop_mesh: MeshInstance3D = get_prop_mesh_node(tree_v)
	if prop_mesh != null:
		if active:
			_ensure_unique_prop_mat(prop_mesh)
			if prop_mesh.material_override is ShaderMaterial:
				(prop_mesh.material_override as ShaderMaterial).set_shader_parameter("u_lich_hold", hold_value)
		else:
			if prop_mesh.has_meta("base_prop_mat") and prop_mesh.material_override is ShaderMaterial:
				(prop_mesh.material_override as ShaderMaterial).set_shader_parameter("u_lich_hold", 0.0)
			_maybe_restore_base_prop_mat(prop_mesh)
	var lp: Node = tree_v.get_node_or_null("LichLiftParticles")
	if active:
		if lp == null:
			tree_v.add_child(create_lich_lift_particles())
		elif lp is CPUParticles3D:
			(lp as CPUParticles3D).emitting = true
	else:
		if lp != null and is_instance_valid(lp):
			if lp.get_parent() == tree_v:
				tree_v.remove_child(lp)
			lp.free()


static func set_prop_occlude_fade(tree_v: Node3D, fade_value: float) -> void:
	if tree_v == null or not is_instance_valid(tree_v):
		return
	var prop_mesh: MeshInstance3D = get_prop_mesh_node(tree_v)
	if prop_mesh == null:
		return
	var clamped: float = clampf(fade_value, 0.0, 1.0)
	if clamped > 0.001:
		_ensure_unique_prop_mat(prop_mesh)
		if prop_mesh.material_override is ShaderMaterial:
			(prop_mesh.material_override as ShaderMaterial).set_shader_parameter("u_occlude_fade", clamped)
	else:
		if prop_mesh.has_meta("base_prop_mat") and prop_mesh.material_override is ShaderMaterial:
			(prop_mesh.material_override as ShaderMaterial).set_shader_parameter("u_occlude_fade", 0.0)
		_maybe_restore_base_prop_mat(prop_mesh)


static func set_prop_lich_hold_value(tree_v: Node3D, hold_value: float) -> void:
	if tree_v == null or not is_instance_valid(tree_v):
		return
	var prop_mesh: MeshInstance3D = get_prop_mesh_node(tree_v)
	if prop_mesh != null and prop_mesh.has_meta("base_prop_mat") and prop_mesh.material_override is ShaderMaterial:
		(prop_mesh.material_override as ShaderMaterial).set_shader_parameter("u_lich_hold", clampf(hold_value, 0.0, 1.0))


static func stop_lich_lift_particles(tree_v: Node3D) -> void:
	if tree_v == null or not is_instance_valid(tree_v):
		return
	var lp: Node = tree_v.get_node_or_null("LichLiftParticles")
	if lp != null and is_instance_valid(lp) and lp is CPUParticles3D:
		(lp as CPUParticles3D).emitting = false


static func set_prop_electrified(tree_v: Node3D, active: bool, blink: bool = false) -> void:
	if tree_v == null or not is_instance_valid(tree_v):
		return
	var prop_mesh: MeshInstance3D = get_prop_mesh_node(tree_v)
	if prop_mesh == null:
		return
	if active:
		_ensure_unique_prop_mat(prop_mesh)
		if prop_mesh.material_override is ShaderMaterial:
			var smat := prop_mesh.material_override as ShaderMaterial
			smat.set_shader_parameter("u_electrified", 1.0)
			smat.set_shader_parameter("u_electrified_blink", 1.0 if blink else 0.0)
	else:
		if prop_mesh.has_meta("base_prop_mat") and prop_mesh.material_override is ShaderMaterial:
			var smat := prop_mesh.material_override as ShaderMaterial
			smat.set_shader_parameter("u_electrified", 0.0)
			smat.set_shader_parameter("u_electrified_blink", 0.0)
		_maybe_restore_base_prop_mat(prop_mesh)


static func get_prop_spec_key(spec: Dictionary) -> String:
	return "%s_%d_%d_%.2f" % [
		String(spec.get("category", "")),
		int(spec.get("sprite", 0)),
		1 if bool(spec.get("flip_x", false)) else 0,
		float(spec.get("scale", 1.0)),
	]


static func _get_noise(seed_val: int) -> FastNoiseLite:
	if _noise_cache.has(seed_val):
		return _noise_cache[seed_val] as FastNoiseLite
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = NOISE_FREQUENCY
	noise.fractal_octaves = 2
	_noise_cache[seed_val] = noise
	return noise


static func _make_cell_rng(cell: Vector2i, seed_val: int, salt: int = 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val ^ (cell.x * 73856093) ^ (cell.y * 19349663) ^ (salt * 83492791)
	return rng


static func get_cell_variation(cell: Vector2i, seed_val: int) -> int:
	var noise: FastNoiseLite = _get_noise(seed_val)
	return 1 if noise.get_noise_2d(float(cell.x), float(cell.y)) > BRICKS_NOISE_THRESHOLD else 0


static func get_cell_neighbor_mask(cell: Vector2i, grid: Dictionary) -> int:
	var mask: int = 0
	if grid.has(cell + Vector2i(-1, 0)):
		mask |= 1
	if grid.has(cell + Vector2i(1, 0)):
		mask |= 2
	if grid.has(cell + Vector2i(0, -1)):
		mask |= 4
	if grid.has(cell + Vector2i(0, 1)):
		mask |= 8
	return mask


static func get_cell_relief_y(cell: Vector2i, seed_val: int, amp: float = RELIEF_AMP) -> float:
	return sin(float(cell.x) * 0.75 + float(seed_val) * 0.13) * cos(float(cell.y) * 0.75 + float(seed_val) * 0.29) * amp


static func get_cell_floor_spec(cell: Vector2i, grid: Dictionary, seed_val: int) -> Dictionary:
	var variation: int = get_cell_variation(cell, seed_val)
	var neighbor_mask: int = get_cell_neighbor_mask(cell, grid)
	var rng: RandomNumberGenerator = _make_cell_rng(cell, seed_val, 1)

	var col: int = _pick_deterministic_base_col(cell, variation, seed_val)
	if variation == 0:
		var border_col: int = _detect_border_col(cell, seed_val)
		if border_col >= 5:
			col = border_col

	return {
		"variation": variation,
		"col": col,
		"rot": rng.randi_range(0, 3),
		"neighbor_mask": neighbor_mask,
		"relief_y": get_cell_relief_y(cell, seed_val),
	}


static func get_cell_tree_prop_spec(cell: Vector2i, seed_val: int) -> Dictionary:
	var rng: RandomNumberGenerator = _make_cell_rng(cell, seed_val, 2)
	var is_rock: bool = rng.randf() < ROCK_PROP_CHANCE
	var sprite_col: int = 0
	var category: String = "trees"
	var wind: float = 1.0
	if is_rock:
		sprite_col = rng.randi_range(5, 9)
		category = "rocks"
		wind = 0.0
	else:
		if rng.randf() < NEW_YEAR_TREE_CHANCE:
			sprite_col = 4
		else:
			sprite_col = rng.randi_range(0, 3)
	return {
		"sprite": sprite_col,
		"category": category,
		"phase": rng.randf(),
		"wind": wind,
		"flip_x": rng.randf() < 0.5,
		"scale": rng.randf_range(0.92, 1.08),
	}


static func _detect_border_col(cell: Vector2i, seed_val: int) -> int:
	# Детерминированная проверка 4 соседей по полю шума:
	# не зависит от порядка добавления/удаления тайлов в скользящем окне.
	var check_order: Array[Array] = [
		[Vector2i(-1, 0), 5],
		[Vector2i(1, 0), 6],
		[Vector2i(0, -1), 7],
		[Vector2i(0, 1), 8],
	]
	for item: Array in check_order:
		var nb: Vector2i = cell + (item[0] as Vector2i)
		if get_cell_variation(nb, seed_val) == 1:
			return item[1] as int
	return -1


static func _pick_deterministic_base_col(cell: Vector2i, variation: int, seed_val: int) -> int:
	var rng: RandomNumberGenerator = _make_cell_rng(cell, seed_val, 3 + variation)
	var parity: int = posmod(cell.x + cell.y * 2, 5)
	if rng.randf() < 0.65:
		return parity
	return rng.randi_range(0, 4)


static func _build_tile_box_mesh(size: float, height: float) -> ArrayMesh:
	var hs: float = size * 0.5
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	_append_quad(verts, norms, uvs, indices,
		Vector3(-hs, 0.0, -hs), Vector3(hs, 0.0, -hs), Vector3(hs, 0.0, hs), Vector3(-hs, 0.0, hs),
		Vector3.UP)
	_append_quad(verts, norms, uvs, indices,
		Vector3(-hs, 0.0, hs), Vector3(hs, 0.0, hs), Vector3(hs, -height, hs), Vector3(-hs, -height, hs),
		Vector3.BACK)
	_append_quad(verts, norms, uvs, indices,
		Vector3(hs, 0.0, -hs), Vector3(-hs, 0.0, -hs), Vector3(-hs, -height, -hs), Vector3(hs, -height, -hs),
		Vector3.FORWARD)
	_append_quad(verts, norms, uvs, indices,
		Vector3(hs, 0.0, hs), Vector3(hs, 0.0, -hs), Vector3(hs, -height, -hs), Vector3(hs, -height, hs),
		Vector3.RIGHT)
	_append_quad(verts, norms, uvs, indices,
		Vector3(-hs, 0.0, -hs), Vector3(-hs, 0.0, hs), Vector3(-hs, -height, hs), Vector3(-hs, -height, -hs),
		Vector3.LEFT)
	_append_quad(verts, norms, uvs, indices,
		Vector3(-hs, -height, hs), Vector3(hs, -height, hs), Vector3(hs, -height, -hs), Vector3(-hs, -height, -hs),
		Vector3.DOWN)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _build_isometric_prop_mesh(width: float, height: float) -> ArrayMesh:
	var hw: float = width * 0.5
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	_append_quad(verts, norms, uvs, indices,
		Vector3(-hw, height, 0.0), Vector3(hw, height, 0.0),
		Vector3(hw, 0.0, 0.0), Vector3(-hw, 0.0, 0.0),
		Vector3.BACK)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _append_quad(
	verts: PackedVector3Array,
	norms: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	normal: Vector3
) -> void:
	var base: int = verts.size()
	verts.append(p0)
	verts.append(p1)
	verts.append(p2)
	verts.append(p3)
	for _i: int in range(4):
		norms.append(normal)
	uvs.append(Vector2(0.0, 0.0))
	uvs.append(Vector2(1.0, 0.0))
	uvs.append(Vector2(1.0, 1.0))
	uvs.append(Vector2(0.0, 1.0))
	indices.append(base)
	indices.append(base + 1)
	indices.append(base + 2)
	indices.append(base)
	indices.append(base + 2)
	indices.append(base + 3)
