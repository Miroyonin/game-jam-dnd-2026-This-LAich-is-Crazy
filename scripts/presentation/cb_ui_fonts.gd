class_name CBUiFonts
extends RefCounted

## Global UI font manager: defaults to PressStart2P and supports runtime switching to OpenSans.

const PIXEL_FONT_PATH: String = "res://assets/fonts/PressStart2P-Regular.ttf"
const SANS_FONT_PATH: String = "res://assets/fonts/OpenSans.ttf"
const DIALOG_PANEL_TEX_PATH: String = "res://assets/ui/dialog_panel.png"
const DIALOG_PANEL_PIXEL_SCALE: int = 3

static var _use_pixel_font: bool = true
static var _pixel_font: Font = null
static var _sans_font: Font = null
static var _shared_theme: Theme = null
static var _dialog_panel_tex: ImageTexture = null


static func _ensure_fonts() -> void:
	if _sans_font == null and ResourceLoader.exists(SANS_FONT_PATH):
		_sans_font = load(SANS_FONT_PATH) as Font
	if _pixel_font == null and ResourceLoader.exists(PIXEL_FONT_PATH):
		_pixel_font = load(PIXEL_FONT_PATH) as Font
		if _pixel_font is FontFile and _sans_font != null:
			(_pixel_font as FontFile).fallbacks = [_sans_font]


static func get_active_font() -> Font:
	_ensure_fonts()
	if _use_pixel_font and _pixel_font != null:
		return _pixel_font
	if _sans_font != null:
		return _sans_font
	return _pixel_font


static func get_shared_theme() -> Theme:
	if _shared_theme == null:
		_shared_theme = Theme.new()
	var f: Font = get_active_font()
	if f != null:
		_shared_theme.default_font = f
	return _shared_theme


static func is_pixel_font_enabled() -> bool:
	return _use_pixel_font


static func set_pixel_font_enabled(enabled: bool, tree: SceneTree = null) -> void:
	_use_pixel_font = enabled
	var th: Theme = get_shared_theme()
	if tree != null and tree.root != null:
		tree.root.theme = th


static func get_menu_toggle_label() -> String:
	if CBLocale.is_en():
		return "FONT: PRESS START" if _use_pixel_font else "FONT: OPENSANS"
	return "ШРИФТ: PRESS START" if _use_pixel_font else "ШРИФТ: OPENSANS"


static func _get_dialog_panel_tex() -> ImageTexture:
	if _dialog_panel_tex != null:
		return _dialog_panel_tex
	if not ResourceLoader.exists(DIALOG_PANEL_TEX_PATH):
		return null
	var src: Texture2D = load(DIALOG_PANEL_TEX_PATH) as Texture2D
	if src == null:
		return null
	var img: Image = src.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	img.resize(img.get_width() * DIALOG_PANEL_PIXEL_SCALE, img.get_height() * DIALOG_PANEL_PIXEL_SCALE, Image.INTERPOLATE_NEAREST)
	_dialog_panel_tex = ImageTexture.create_from_image(img)
	return _dialog_panel_tex


static func create_dialog_panel_style(margin_x: float = 18.0, margin_y: float = 14.0) -> StyleBox:
	var tex: ImageTexture = _get_dialog_panel_tex()
	if tex == null:
		var fb := StyleBoxFlat.new()
		fb.bg_color = Color(0.07, 0.05, 0.11, 0.94)
		fb.border_color = Color("#a25ddc")
		fb.set_border_width_all(2)
		fb.set_corner_radius_all(8)
		fb.content_margin_left = margin_x
		fb.content_margin_right = margin_x
		fb.content_margin_top = margin_y
		fb.content_margin_bottom = margin_y
		return fb
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	var m: float = 5.0 * float(DIALOG_PANEL_PIXEL_SCALE)
	sb.texture_margin_left = m
	sb.texture_margin_top = m
	sb.texture_margin_right = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = margin_x
	sb.content_margin_right = margin_x
	sb.content_margin_top = margin_y
	sb.content_margin_bottom = margin_y
	return sb
