class_name CBPauseMenuUi
extends CanvasLayer

## Windows XP-styled Pause Menu (layer = 15, PROCESS_MODE_ALWAYS) with dimmed VHS tracking backdrop.

signal resume_requested()
signal main_menu_requested()
signal reset_saves_requested()

const XP_WINDOW_TEX_PATH: String = "res://assets/ui/windows_xp_ui.png"
const XP_BUTTON_TEX_PATH: String = "res://assets/ui/windows_xp_button.png"
const PAUSE_VHS_SHADER_PATH: String = "res://shaders/cb_pause_vhs_2d.gdshader"
const XP_PIXEL_SCALE: int = 3
const XP_FILL_COLOR: Color = Color("#f4eae0")
const WINDOW_SIZE_PIXEL: Vector2 = Vector2(440.0, 380.0)
const WINDOW_SIZE_SANS: Vector2 = Vector2(360.0, 360.0)

static var _xp_window_tex: ImageTexture = null
static var _xp_button_tex: ImageTexture = null

var _root: Control = null
var _vhs_backdrop: ColorRect = null
var _window: Control = null
var _main_page: VBoxContainer = null
var _settings_page: VBoxContainer = null
var _main_title_lbl: Label = null
var _settings_title_lbl: Label = null
var _hint_lbl: Label = null
var _all_buttons: Array[Button] = []
var _font_toggle_btn: Button = null
var _sound_toggle_btn: Button = null
var _reset_saves_btn: Button = null
var _resume_btn: Button = null
var _open_settings_btn: Button = null
var _main_menu_btn: Button = null
var _settings_back_btn: Button = null
var _reset_confirm_armed: bool = false
var _active: bool = false
var _drag_active: bool = false
var _drag_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_ui()
	hide_pause()


func ensure_ui() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.name = "PauseMenuRoot"
	_root.theme = CBUiFonts.get_shared_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.resized.connect(_center_window)
	add_child(_root)

	_vhs_backdrop = ColorRect.new()
	_vhs_backdrop.name = "VhsBackdrop"
	_vhs_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vhs_backdrop.color = Color(0.05, 0.03, 0.08, 0.72)
	_vhs_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(PAUSE_VHS_SHADER_PATH):
		var vhs_mat := ShaderMaterial.new()
		vhs_mat.shader = load(PAUSE_VHS_SHADER_PATH) as Shader
		_vhs_backdrop.material = vhs_mat
	_root.add_child(_vhs_backdrop)

	var content: Control = _create_xp_window("PauseWindow", "Пауза.exe", WINDOW_SIZE_PIXEL)

	var pad := PanelContainer.new()
	pad.name = "PauseContentPad"
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 18
	empty_sb.content_margin_right = 18
	empty_sb.content_margin_top = 12
	empty_sb.content_margin_bottom = 14
	pad.add_theme_stylebox_override("panel", empty_sb)
	content.add_child(pad)

	_main_page = VBoxContainer.new()
	_main_page.name = "MainPausePage"
	_main_page.alignment = BoxContainer.ALIGNMENT_CENTER
	_main_page.add_theme_constant_override("separation", 10)
	pad.add_child(_main_page)

	_main_title_lbl = Label.new()
	_main_title_lbl.text = "ПАУЗА"
	_main_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_title_lbl.add_theme_font_size_override("font_size", 16)
	_main_title_lbl.add_theme_color_override("font_color", Color("#3b1c32"))
	_main_page.add_child(_main_title_lbl)

	_main_page.add_child(HSeparator.new())

	_resume_btn = _add_xp_button(_main_page, CBLocale.pick("ПРОДОЛЖИТЬ", "RESUME"), func() -> void:
		resume_requested.emit()
	)
	_open_settings_btn = _add_xp_button(_main_page, CBLocale.pick("НАСТРОЙКИ", "SETTINGS"), func() -> void:
		_show_settings_page(true)
	)
	_main_menu_btn = _add_xp_button(_main_page, CBLocale.pick("ВЫХОД В МЕНЮ", "MAIN MENU"), func() -> void:
		main_menu_requested.emit()
	)

	_hint_lbl = Label.new()
	_hint_lbl.text = "ESC — вернуться в игру"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 10)
	_hint_lbl.add_theme_color_override("font_color", Color("#6b5360"))
	_main_page.add_child(_hint_lbl)

	_settings_page = VBoxContainer.new()
	_settings_page.name = "SettingsPausePage"
	_settings_page.visible = false
	_settings_page.alignment = BoxContainer.ALIGNMENT_CENTER
	_settings_page.add_theme_constant_override("separation", 10)
	pad.add_child(_settings_page)

	_settings_title_lbl = Label.new()
	_settings_title_lbl.text = "НАСТРОЙКИ"
	_settings_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_title_lbl.add_theme_font_size_override("font_size", 16)
	_settings_title_lbl.add_theme_color_override("font_color", Color("#3b1c32"))
	_settings_page.add_child(_settings_title_lbl)

	_settings_page.add_child(HSeparator.new())

	_font_toggle_btn = _add_xp_button(_settings_page, CBUiFonts.get_menu_toggle_label(), _on_toggle_font_pressed)
	_sound_toggle_btn = _add_xp_button(_settings_page, _get_sound_label(), _on_toggle_sound_pressed)
	_reset_saves_btn = _add_xp_button(_settings_page, CBLocale.pick("СБРОСИТЬ СОХРАНЕНИЕ", "RESET SAVE DATA"), _on_reset_saves_pressed)
	_settings_back_btn = _add_xp_button(_settings_page, CBLocale.pick("НАЗАД", "BACK"), func() -> void:
		_show_settings_page(false)
	)

	_center_window()


func show_pause() -> void:
	ensure_ui()
	_active = true
	_drag_active = false
	_show_settings_page(false)
	_refresh_settings_labels()
	_apply_font_layout()
	visible = true
	_root.visible = true


func hide_pause() -> void:
	_active = false
	_drag_active = false
	visible = false
	if _root != null:
		_root.visible = false


func is_pause_open() -> bool:
	return _active


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.physical_keycode == KEY_ESCAPE and ke.is_pressed() and not ke.is_echo():
			get_viewport().set_input_as_handled()
			if _settings_page != null and _settings_page.visible:
				_show_settings_page(false)
			else:
				resume_requested.emit()


func _show_settings_page(show_settings: bool) -> void:
	_reset_confirm_armed = false
	if _main_page != null:
		_main_page.visible = not show_settings
	if _settings_page != null:
		_settings_page.visible = show_settings
	_refresh_settings_labels()


func _refresh_settings_labels() -> void:
	var en: bool = CBLocale.is_en()
	if _window != null:
		var win_title: Label = _window.find_child("TitleLabel", false, false) as Label
		if win_title != null:
			win_title.text = "Pause.exe" if en else "Пауза.exe"
	if _main_title_lbl != null:
		_main_title_lbl.text = "PAUSE" if en else "ПАУЗА"
	if _resume_btn != null:
		_resume_btn.text = "RESUME" if en else "ПРОДОЛЖИТЬ"
	if _open_settings_btn != null:
		_open_settings_btn.text = "SETTINGS" if en else "НАСТРОЙКИ"
	if _main_menu_btn != null:
		_main_menu_btn.text = "MAIN MENU" if en else "ВЫХОД В МЕНЮ"
	if _hint_lbl != null:
		_hint_lbl.text = "ESC — return to game" if en else "ESC — вернуться в игру"
	if _settings_title_lbl != null:
		_settings_title_lbl.text = "SETTINGS" if en else "НАСТРОЙКИ"
	if _settings_back_btn != null:
		_settings_back_btn.text = "BACK" if en else "НАЗАД"
	if _font_toggle_btn != null:
		_font_toggle_btn.text = CBUiFonts.get_menu_toggle_label()
	if _sound_toggle_btn != null:
		_sound_toggle_btn.text = _get_sound_label()
	if _reset_saves_btn != null:
		if _reset_confirm_armed:
			_reset_saves_btn.text = "CONFIRM RESET?" if en else "ТОЧНО СБРОСИТЬ?"
		else:
			_reset_saves_btn.text = "RESET SAVE DATA" if en else "СБРОСИТЬ СОХРАНЕНИЕ"


func _get_sound_label() -> String:
	var muted: bool = AudioServer.is_bus_mute(0)
	if CBLocale.is_en():
		return "SOUND: OFF" if muted else "SOUND: ON"
	return "ЗВУК: ВЫКЛ" if muted else "ЗВУК: ВКЛ"


func _on_toggle_font_pressed() -> void:
	CBUiFonts.set_pixel_font_enabled(not CBUiFonts.is_pixel_font_enabled(), get_tree())
	_refresh_settings_labels()
	_apply_font_layout()


func _apply_font_layout() -> void:
	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	if _main_title_lbl != null:
		_main_title_lbl.add_theme_font_size_override("font_size", 16 if is_px else 22)
	if _settings_title_lbl != null:
		_settings_title_lbl.add_theme_font_size_override("font_size", 16 if is_px else 22)
	if _hint_lbl != null:
		_hint_lbl.add_theme_font_size_override("font_size", 10 if is_px else 12)
	for b: Button in _all_buttons:
		if b != null and is_instance_valid(b):
			b.add_theme_font_size_override("font_size", 12 if is_px else 16)
	_center_window()


func _on_toggle_sound_pressed() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_refresh_settings_labels()


func _on_reset_saves_pressed() -> void:
	if not _reset_confirm_armed:
		_reset_confirm_armed = true
		_refresh_settings_labels()
		return
	_reset_confirm_armed = false
	_refresh_settings_labels()
	reset_saves_requested.emit()


func _center_window() -> void:
	if _window == null:
		return
	var win_sz: Vector2 = WINDOW_SIZE_PIXEL if CBUiFonts.is_pixel_font_enabled() else WINDOW_SIZE_SANS
	var vp: Vector2 = _get_vp_size()
	_window.size = win_sz
	_window.position = Vector2(
		maxf(16.0, (vp.x - win_sz.x) * 0.5),
		maxf(16.0, (vp.y - win_sz.y) * 0.5)
	)


func _get_vp_size() -> Vector2:
	if is_inside_tree() and get_viewport() != null:
		var s: Vector2 = get_viewport().get_visible_rect().size
		if s.x > 1.0 and s.y > 1.0:
			return s
	return Vector2(1280.0, 720.0)


func _create_xp_window(win_name: String, title_text: String, win_size: Vector2) -> Control:
	_window = Control.new()
	_window.name = win_name
	_window.size = win_size
	_window.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_window)

	var fill := ColorRect.new()
	fill.name = "WindowFill"
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.offset_left = 9.0
	fill.offset_right = -9.0
	fill.offset_top = 20.0
	fill.offset_bottom = -9.0
	fill.color = XP_FILL_COLOR
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(fill)

	var frame := NinePatchRect.new()
	frame.name = "WindowFrame"
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.texture = _get_xp_upscaled_tex(XP_WINDOW_TEX_PATH, true)
	frame.patch_margin_left = 4 * XP_PIXEL_SCALE
	frame.patch_margin_top = 7 * XP_PIXEL_SCALE
	frame.patch_margin_right = 20 * XP_PIXEL_SCALE
	frame.patch_margin_bottom = 4 * XP_PIXEL_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(frame)

	var title_lbl := Label.new()
	title_lbl.name = "TitleLabel"
	title_lbl.text = title_text
	title_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title_lbl.offset_left = 12.0
	title_lbl.offset_top = 1.0
	title_lbl.offset_right = -64.0
	title_lbl.offset_bottom = 22.0
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", XP_FILL_COLOR)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(title_lbl)

	var content := Control.new()
	content.name = "WindowContent"
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 12.0
	content.offset_right = -12.0
	content.offset_top = 24.0
	content.offset_bottom = -12.0
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	_window.add_child(content)

	var drag_bar := Control.new()
	drag_bar.name = "TitleDragBar"
	drag_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	drag_bar.offset_bottom = 24.0
	drag_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	drag_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	drag_bar.gui_input.connect(_on_title_drag_input)
	_window.add_child(drag_bar)

	return content


func _on_title_drag_input(event: InputEvent) -> void:
	if not _active or _window == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag_active = true
				_drag_offset = mb.global_position - _window.position
			else:
				_drag_active = false
	elif event is InputEventMouseMotion and _drag_active:
		var mm := event as InputEventMouseMotion
		var vp_size: Vector2 = _get_vp_size()
		var next_pos: Vector2 = mm.global_position - _drag_offset
		next_pos.x = clampf(next_pos.x, 0.0, maxf(0.0, vp_size.x - _window.size.x))
		next_pos.y = clampf(next_pos.y, 0.0, maxf(0.0, vp_size.y - _window.size.y))
		_window.position = next_pos


func _add_xp_button(parent: VBoxContainer, label_text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0.0, 38.0)
	btn.add_theme_font_size_override("font_size", 12)
	_style_xp_button(btn)
	btn.pressed.connect(callback)
	_all_buttons.append(btn)
	parent.add_child(btn)
	return btn


func _style_xp_button(btn: Button) -> void:
	btn.add_theme_color_override("font_color", Color("#fff4e4"))
	btn.add_theme_color_override("font_hover_color", Color("#ffe082"))
	btn.add_theme_color_override("font_focus_color", Color("#ffe082"))
	btn.add_theme_color_override("font_pressed_color", Color("#f4b41b"))
	btn.add_theme_color_override("font_outline_color", Color("#1e121e"))
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_stylebox_override("normal", _create_xp_button_style(Color(1.0, 1.0, 1.0, 1.0)))
	btn.add_theme_stylebox_override("hover", _create_xp_button_style(Color(1.15, 1.10, 1.22, 1.0)))
	btn.add_theme_stylebox_override("pressed", _create_xp_button_style(Color(0.84, 0.80, 0.90, 1.0)))
	btn.add_theme_stylebox_override("focus", _create_xp_button_style(Color(1.12, 1.08, 1.18, 1.0)))


func _create_xp_button_style(tint: Color) -> StyleBox:
	var tex: ImageTexture = _get_xp_upscaled_tex(XP_BUTTON_TEX_PATH, false)
	if tex == null:
		var fb := StyleBoxFlat.new()
		fb.bg_color = Color("#45283c") * tint
		return fb
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	var m: float = 2.0 * float(XP_PIXEL_SCALE)
	sb.texture_margin_left = m
	sb.texture_margin_top = m
	sb.texture_margin_right = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	sb.modulate_color = tint
	return sb


static func _get_xp_upscaled_tex(path: String, cache_is_window: bool) -> ImageTexture:
	if cache_is_window and _xp_window_tex != null:
		return _xp_window_tex
	if not cache_is_window and _xp_button_tex != null:
		return _xp_button_tex
	if not ResourceLoader.exists(path):
		return null
	var src_tex: Texture2D = load(path) as Texture2D
	if src_tex == null:
		return null
	var img: Image = src_tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	img.resize(img.get_width() * XP_PIXEL_SCALE, img.get_height() * XP_PIXEL_SCALE, Image.INTERPOLATE_NEAREST)
	var out_tex := ImageTexture.create_from_image(img)
	if cache_is_window:
		_xp_window_tex = out_tex
	else:
		_xp_button_tex = out_tex
	return out_tex
