class_name PaletteManagerAutoload
extends Node

signal palette_changed(accent_color: Color, normal_dimmed_color: Color, char_row: int, accent_row: int, bg_row: int)

@export_group("LUT Configuration")
@export var lut_texture: Texture2D : set = _set_lut_texture
@export var accent_start_column: int = 5
@export var bg_start_column: int = 9
@export_range(0.0, 1.0) var base_dim_amount: float = 0.6

var char_palette: int = 0
var accent_palette: int = 0
var bg_palette: int = 0

var current_accent_color: Color = Color.WHITE
var current_normal_color: Color = Color.DARK_GRAY

var _lut_image: Image


func _ready() -> void:
	_update_image_cache()
	if lut_texture:
		randomize_palettes()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			randomize_palettes()
			get_viewport().set_input_as_handled()


func _set_lut_texture(val: Texture2D) -> void:
	lut_texture = val
	_update_image_cache()


func _update_image_cache() -> void:
	if lut_texture:
		_lut_image = lut_texture.get_image()
		if _lut_image and _lut_image.is_compressed():
			_lut_image.decompress()


func get_color_at(col: int, row: int) -> Color:
	if not _lut_image:
		_update_image_cache()
	if not _lut_image:
		return Color.MAGENTA

	var clamped_x: int = clampi(col, 0, _lut_image.get_width() - 1)
	var clamped_y: int = clampi(row, 0, _lut_image.get_height() - 1)
	return _lut_image.get_pixel(clamped_x, clamped_y)


func randomize_palettes() -> void:
	if not _lut_image:
		_update_image_cache()
	if not _lut_image or _lut_image.get_height() <= 1:
		return

	var total_rows: int = _lut_image.get_height()
	set_palettes(
		randi_range(0, total_rows - 1),
		randi_range(0, total_rows - 1),
		randi_range(0, total_rows - 1)
	)


func set_palettes(char_row: int, accent_row: int, bg_row: int) -> void:
	char_palette = char_row
	accent_palette = accent_row
	bg_palette = bg_row

	# Мгновенная передача в GPU для всех шейдеров проекта (2D и 3D)
	RenderingServer.global_shader_parameter_set("global_char_palette", char_palette)
	RenderingServer.global_shader_parameter_set("global_accent_palette", accent_palette)
	RenderingServer.global_shader_parameter_set("global_bg_palette", bg_palette)

	current_accent_color = get_color_at(accent_start_column, accent_palette)
	current_normal_color = get_color_at(0, char_palette).darkened(base_dim_amount)

	palette_changed.emit(current_accent_color, current_normal_color, char_palette, accent_palette, bg_palette)


## Универсальное применение к 2D (CanvasItem) и 3D (GeometryInstance3D) объектам с поддержкой GL Compatibility
func apply_to_object(
	target: Node,
	override_char: int = -1,
	override_accent: int = -1,
	override_bg: int = -1
) -> void:
	if not is_instance_valid(target):
		return

	var c_row: int = override_char if override_char >= 0 else char_palette
	var a_row: int = override_accent if override_accent >= 0 else accent_palette
	var b_row: int = override_bg if override_bg >= 0 else bg_palette

	apply_shader_params(target, c_row, a_row, b_row)

	if target.has_method("_on_palette_changed"):
		target.call("_on_palette_changed", current_accent_color, current_normal_color, c_row, a_row, b_row)


## Передача индексов строк палитры напрямую в ShaderMaterial узла (безопасно для GL Compatibility)
func apply_shader_params(target: Node, c_row: int, a_row: int, b_row: int) -> void:
	if target is CanvasItem:
		var ci: CanvasItem = target as CanvasItem
		_set_material_palette_params(ci.material, c_row, a_row, b_row)
	elif target is GeometryInstance3D:
		var gi: GeometryInstance3D = target as GeometryInstance3D
		_set_material_palette_params(gi.material_override, c_row, a_row, b_row)
		_set_material_palette_params(gi.material_overlay, c_row, a_row, b_row)
		if gi is MeshInstance3D:
			var mi: MeshInstance3D = gi as MeshInstance3D
			var surf_count: int = mi.get_surface_override_material_count()
			for i in range(surf_count):
				var surf_mat: Material = mi.get_surface_override_material(i)
				if not surf_mat and mi.mesh:
					surf_mat = mi.mesh.surface_get_material(i)
				_set_material_palette_params(surf_mat, c_row, a_row, b_row)


func _set_material_palette_params(mat: Material, c_row: int, a_row: int, b_row: int) -> void:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat as ShaderMaterial
		sm.set_shader_parameter("char_palette", c_row)
		sm.set_shader_parameter("accent_palette", a_row)
		sm.set_shader_parameter("bg_palette", b_row)
