class_name CBMainMenuUi
extends CanvasLayer

## Minimalist Start Menu overlay above the live 3D arena and below F5 debug overlay (layer = 5).

signal start_story_requested()
signal start_tutorial_requested()
signal continue_run_requested()
signal quit_requested()

var _root: Control = null
var _vbox: VBoxContainer = null
var _buttons: Array[Button] = []
var _action_ids: Array[String] = []
var _continue_button: Button = null
var _selected_idx: int = 0
var _active: bool = false
var _fade_tween: Tween = null


func _ready() -> void:
	layer = 5
	ensure_ui()
	hide_menu(false)


func _exit_tree() -> void:
	if _fade_tween != null and is_instance_valid(_fade_tween):
		_fade_tween.kill()
		_fade_tween = null


func ensure_ui() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.name = "MainMenuRoot"
	_root.theme = CBUiFonts.get_shared_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root)

	var panel := PanelContainer.new()
	panel.name = "MenuPanel"
	panel.anchor_left = 0.34
	panel.anchor_right = 0.66
	panel.anchor_top = 0.24
	panel.anchor_bottom = 0.84
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.09, 0.88)
	style.border_color = Color("#a25ddc")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	_root.add_child(panel)

	_vbox = VBoxContainer.new()
	_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_vbox.add_theme_constant_override("separation", 12)
	panel.add_child(_vbox)

	var title := Label.new()
	title.text = "ЖЕЛЕЗНЫЙ КОНТРАКТ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#f4b41b"))
	_vbox.add_child(title)

	var sub := Label.new()
	sub.text = "v1.15 · Дуэль у доски"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color("#cfc6b8"))
	_vbox.add_child(sub)

	var sep := HSeparator.new()
	_vbox.add_child(sep)

	_continue_button = _add_menu_button("ПРОДОЛЖИТЬ", "CONTINUE", false)
	_add_menu_button("НАЧАТЬ", "STORY", false)
	_add_menu_button("ОБУЧЕНИЕ", "TUTORIAL", false)
	_add_menu_button("АРКАДА  (скоро в v2.0)", "ARCADE", true)
	_add_menu_button("РИТМ  (скоро в v2.1)", "RHYTHM", true)
	_add_menu_button(CBUiFonts.get_menu_toggle_label(), "TOGGLE_FONT", false)
	_add_menu_button("ВЫХОД", "QUIT", false)

	var hint := Label.new()
	hint.text = "W / S + Enter или Клик"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("#948c84"))
	_vbox.add_child(hint)


func _add_menu_button(label_text: String, action_id: String, is_disabled: bool) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.disabled = is_disabled
	btn.custom_minimum_size = Vector2(0.0, 38.0)
	btn.add_theme_font_size_override("font_size", 16)
	if not is_disabled:
		var idx: int = _buttons.size()
		btn.pressed.connect(func() -> void:
			_trigger_action(action_id)
		)
		btn.mouse_entered.connect(func() -> void:
			_selected_idx = idx
			_refresh_selection()
		)
		_buttons.append(btn)
		_action_ids.append(action_id)
	_vbox.add_child(btn)
	return btn


func _has_active_run() -> bool:
	if Engine.is_editor_hint() or not is_inside_tree():
		return false
	var sm: Node = get_node_or_null("/root/SaveManager")
	return sm != null and sm.has_method("has_active_run") and bool(sm.has_active_run())


func _refresh_continue_visibility() -> void:
	if _continue_button == null:
		return
	var can_continue: bool = _has_active_run()
	_continue_button.visible = can_continue
	_continue_button.disabled = not can_continue


func _selectable_indices() -> Array[int]:
	var out: Array[int] = []
	for i: int in range(_buttons.size()):
		if _buttons[i].visible and not _buttons[i].disabled:
			out.append(i)
	return out


func show_menu() -> void:
	ensure_ui()
	if _fade_tween != null and is_instance_valid(_fade_tween):
		_fade_tween.kill()
		_fade_tween = null
	_active = true
	_refresh_continue_visibility()
	var visible_indices: Array[int] = _selectable_indices()
	_selected_idx = visible_indices[0] if not visible_indices.is_empty() else 0
	_root.visible = true
	_root.modulate.a = 1.0
	_refresh_selection()


func hide_menu(fade: bool = true) -> void:
	ensure_ui()
	_active = false
	if _fade_tween != null and is_instance_valid(_fade_tween):
		_fade_tween.kill()
		_fade_tween = null
	if not fade or not is_inside_tree():
		_root.visible = false
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(_root, "modulate:a", 0.0, 0.25)
	_fade_tween.tween_callback(func() -> void:
		if is_instance_valid(_root) and not _active:
			_root.visible = false
	)


func navigate(delta: int) -> void:
	if not _active:
		return
	var indices: Array[int] = _selectable_indices()
	if indices.is_empty():
		return
	var pos: int = indices.find(_selected_idx)
	if pos == -1:
		pos = 0
	else:
		pos = posmod(pos + delta, indices.size())
	_selected_idx = indices[pos]
	_refresh_selection()


func confirm_selected() -> void:
	if not _active or _buttons.is_empty():
		return
	var indices: Array[int] = _selectable_indices()
	if indices.is_empty():
		return
	if not indices.has(_selected_idx):
		_selected_idx = indices[0]
		_refresh_selection()
	_trigger_action(_action_ids[_selected_idx])


func _refresh_selection() -> void:
	for i: int in range(_buttons.size()):
		var b: Button = _buttons[i]
		b.modulate = Color("#f4b41b") if i == _selected_idx else Color("#cfc6b8")


func _trigger_action(action_id: String) -> void:
	if not _active:
		return
	match action_id:
		"CONTINUE":
			continue_run_requested.emit()
		"STORY":
			start_story_requested.emit()
		"TUTORIAL":
			start_tutorial_requested.emit()
		"TOGGLE_FONT":
			CBUiFonts.set_pixel_font_enabled(not CBUiFonts.is_pixel_font_enabled(), get_tree())
			for i: int in range(_action_ids.size()):
				if _action_ids[i] == "TOGGLE_FONT" and i < _buttons.size():
					_buttons[i].text = CBUiFonts.get_menu_toggle_label()
		"QUIT":
			quit_requested.emit()
