class_name CBUiFonts
extends RefCounted

## Global UI font manager: defaults to PressStart2P and supports runtime switching to OpenSans.

const PIXEL_FONT_PATH: String = "res://assets/fonts/PressStart2P-Regular.ttf"
const SANS_FONT_PATH: String = "res://assets/fonts/OpenSans.ttf"

static var _use_pixel_font: bool = true
static var _pixel_font: Font = null
static var _sans_font: Font = null
static var _shared_theme: Theme = null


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
	return "ШРИФТ: PRESS START" if _use_pixel_font else "ШРИФТ: OPENSANS"
