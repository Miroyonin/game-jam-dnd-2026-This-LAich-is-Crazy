class_name CBMainMenuUi
extends CanvasLayer

## Minimalist Start Menu overlay above the live 3D arena and below F5 debug overlay (layer = 5).
## Hosts CBMainMenuIntro on the right, slides it to center on Start, and runs the Lich invite dialog.

signal start_story_requested()
signal start_tutorial_requested()
signal continue_run_requested()
signal quit_requested()

var _root: Control = null
var _menu_panel: PanelContainer = null
var _vbox: VBoxContainer = null
var _buttons: Array[Button] = []
var _action_ids: Array[String] = []
var _continue_button: Button = null
var _selected_idx: int = 0
var _active: bool = false
var _fade_tween: Tween = null

var _intro_sprite: CBMainMenuIntro = null
var _invite_panel: PanelContainer = null
var _accept_btn: Button = null
var _decline_btn: Button = null
var _fade_black_rect: ColorRect = null

var _intro_running: bool = false
var _choice_locked: bool = false
var _intro_tween: Tween = null
var _glitch_tween: Tween = null


func _ready() -> void:
	layer = 5
	ensure_ui()
	hide_menu(false)


func _exit_tree() -> void:
	_kill_menu_tweens()


func _kill_menu_tweens() -> void:
	if _fade_tween != null and is_instance_valid(_fade_tween):
		_fade_tween.kill()
	_fade_tween = null
	if _intro_tween != null and is_instance_valid(_intro_tween):
		_intro_tween.kill()
	_intro_tween = null
	if _glitch_tween != null and is_instance_valid(_glitch_tween):
		_glitch_tween.kill()
	_glitch_tween = null


func ensure_ui() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.name = "MainMenuRoot"
	_root.theme = CBUiFonts.get_shared_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.resized.connect(_on_root_resized)
	add_child(_root)

	var bg_black := ColorRect.new()
	bg_black.name = "MenuBgBlack"
	bg_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_black.color = Color.BLACK
	bg_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg_black)

	_menu_panel = PanelContainer.new()
	_menu_panel.name = "MenuPanel"
	_menu_panel.anchor_left = 0.08
	_menu_panel.anchor_right = 0.40
	_menu_panel.anchor_top = 0.18
	_menu_panel.anchor_bottom = 0.84
	_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.09, 0.88)
	style.border_color = Color("#a25ddc")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_menu_panel.add_theme_stylebox_override("panel", style)
	_root.add_child(_menu_panel)

	_vbox = VBoxContainer.new()
	_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_vbox.add_theme_constant_override("separation", 12)
	_menu_panel.add_child(_vbox)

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

	_intro_sprite = CBMainMenuIntro.new()
	_intro_sprite.name = "MenuIntroSprite"
	_intro_sprite.z_index = 5
	_intro_sprite.start_cycle_entered.connect(_on_intro_cycle_entered)
	_intro_sprite.intro_cutscene_finished.connect(_on_intro_cutscene_finished)
	_root.add_child(_intro_sprite)

	_invite_panel = PanelContainer.new()
	_invite_panel.name = "LichInviteDialog"
	_invite_panel.visible = false
	_invite_panel.z_index = 20
	_invite_panel.anchor_left = 0.28
	_invite_panel.anchor_right = 0.72
	_invite_panel.anchor_top = 0.70
	_invite_panel.anchor_bottom = 0.90
	_invite_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var inv_style := StyleBoxFlat.new()
	inv_style.bg_color = Color(0.06, 0.04, 0.10, 0.94)
	inv_style.border_color = Color("#a25ddc")
	inv_style.set_border_width_all(2)
	inv_style.set_corner_radius_all(8)
	inv_style.content_margin_left = 20
	inv_style.content_margin_right = 20
	inv_style.content_margin_top = 14
	inv_style.content_margin_bottom = 14
	_invite_panel.add_theme_stylebox_override("panel", inv_style)
	_root.add_child(_invite_panel)

	var inv_vbox := VBoxContainer.new()
	inv_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	inv_vbox.add_theme_constant_override("separation", 12)
	_invite_panel.add_child(inv_vbox)

	var inv_label := Label.new()
	inv_label.name = "InviteText"
	inv_label.text = "Лич приглашает Вас в своё подземелье"
	inv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inv_label.add_theme_font_size_override("font_size", 18)
	inv_label.add_theme_color_override("font_color", Color("#f4f0ea"))
	inv_vbox.add_child(inv_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 24)
	inv_vbox.add_child(btn_row)

	_accept_btn = Button.new()
	_accept_btn.name = "AcceptInviteBtn"
	_accept_btn.text = "Принять"
	_accept_btn.custom_minimum_size = Vector2(150.0, 38.0)
	_accept_btn.add_theme_font_size_override("font_size", 16)
	_accept_btn.pressed.connect(_on_accept_invite_pressed)
	btn_row.add_child(_accept_btn)

	_decline_btn = Button.new()
	_decline_btn.name = "DeclineInviteBtn"
	_decline_btn.text = "Отклонить"
	_decline_btn.custom_minimum_size = Vector2(150.0, 38.0)
	_decline_btn.add_theme_font_size_override("font_size", 16)
	_decline_btn.pressed.connect(_on_decline_invite_pressed)
	btn_row.add_child(_decline_btn)

	_fade_black_rect = ColorRect.new()
	_fade_black_rect.name = "IntroFadeBlack"
	_fade_black_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_black_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_black_rect.visible = false
	_fade_black_rect.z_index = 40
	_fade_black_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_black_rect)

	_position_intro_for_menu()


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


func _on_root_resized() -> void:
	if not _intro_running:
		_position_intro_for_menu()


func _position_intro_for_menu() -> void:
	if _intro_sprite == null:
		return
	var vp_size: Vector2 = _get_vp_size()
	_intro_sprite.position = Vector2(vp_size.x * 0.70, vp_size.y * 0.50) - _intro_sprite.size * 0.5


func _get_vp_size() -> Vector2:
	if is_inside_tree() and get_viewport() != null:
		var s: Vector2 = get_viewport().get_visible_rect().size
		if s.x > 1.0 and s.y > 1.0:
			return s
	return Vector2(1280.0, 720.0)


func show_menu() -> void:
	ensure_ui()
	_kill_menu_tweens()
	_active = true
	_intro_running = false
	_choice_locked = false
	_refresh_continue_visibility()
	var visible_indices: Array[int] = _selectable_indices()
	_selected_idx = visible_indices[0] if not visible_indices.is_empty() else 0
	_root.visible = true
	_root.modulate.a = 1.0

	if _menu_panel != null:
		_menu_panel.anchor_left = 0.08
		_menu_panel.anchor_right = 0.40
		_menu_panel.anchor_top = 0.18
		_menu_panel.anchor_bottom = 0.84
		_menu_panel.offset_left = 0.0
		_menu_panel.offset_right = 0.0
		_menu_panel.offset_top = 0.0
		_menu_panel.offset_bottom = 0.0
		_menu_panel.modulate.a = 1.0
		_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	if _intro_sprite != null:
		_intro_sprite.visible = true
		_intro_sprite.modulate = Color.WHITE
		_intro_sprite.reset_to_menu()
		_position_intro_for_menu()

	if _invite_panel != null:
		_invite_panel.visible = false
	if _fade_black_rect != null:
		_fade_black_rect.visible = false
		_fade_black_rect.color.a = 0.0

	_refresh_selection()


func hide_menu(fade: bool = true) -> void:
	ensure_ui()
	_active = false
	_intro_running = false
	_choice_locked = false
	_kill_menu_tweens()
	if _invite_panel != null:
		_invite_panel.visible = false
	if _fade_black_rect != null:
		_fade_black_rect.visible = false
		_fade_black_rect.color.a = 0.0
	if not fade or not is_inside_tree():
		_root.visible = false
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(_root, "modulate:a", 0.0, 0.25)
	_fade_tween.tween_callback(Callable(self, "_on_hide_fade_done"))


func _on_hide_fade_done() -> void:
	if _root != null and is_instance_valid(_root) and not _active:
		_root.visible = false


func navigate(delta: int) -> void:
	if not _active or _intro_running:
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
	if not _active or _intro_running or _buttons.is_empty():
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
	if not _active or _intro_running:
		return
	match action_id:
		"CONTINUE":
			continue_run_requested.emit()
		"STORY":
			if not is_inside_tree() or DisplayServer.get_name() == "headless":
				start_story_requested.emit()
				return
			_start_intro_cutscene()
		"TUTORIAL":
			start_tutorial_requested.emit()
		"TOGGLE_FONT":
			CBUiFonts.set_pixel_font_enabled(not CBUiFonts.is_pixel_font_enabled(), get_tree())
			for i: int in range(_action_ids.size()):
				if _action_ids[i] == "TOGGLE_FONT" and i < _buttons.size():
					_buttons[i].text = CBUiFonts.get_menu_toggle_label()
		"QUIT":
			quit_requested.emit()


func _start_intro_cutscene() -> void:
	_intro_running = true
	_active = false
	_choice_locked = false
	if _menu_panel != null:
		_menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vp_size: Vector2 = _get_vp_size()
	var center_pos: Vector2 = vp_size * 0.5 - _intro_sprite.size * 0.5
	var menu_exit_x: float = -_menu_panel.size.x - 60.0 if _menu_panel != null else -460.0

	if _intro_tween != null and is_instance_valid(_intro_tween):
		_intro_tween.kill()
	_intro_tween = create_tween().set_parallel(true)
	if _menu_panel != null:
		_intro_tween.tween_property(_menu_panel, "position:x", menu_exit_x, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_intro_tween.tween_property(_menu_panel, "modulate:a", 0.0, 0.6)
	if _intro_sprite != null:
		_intro_tween.tween_property(_intro_sprite, "position", center_pos, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_intro_tween.chain().tween_callback(Callable(self, "_on_intro_centered"))


func _on_intro_centered() -> void:
	if _intro_sprite != null and _intro_running:
		_intro_sprite.request_start_sequence()


func _on_intro_cycle_entered() -> void:
	if not _intro_running or _invite_panel == null:
		return
	_choice_locked = false
	if _accept_btn != null:
		_accept_btn.disabled = false
	if _decline_btn != null:
		_decline_btn.disabled = false
		_decline_btn.text = "Отклонить"
		_decline_btn.modulate = Color.WHITE
	_invite_panel.visible = true
	_invite_panel.modulate.a = 0.0
	if _intro_tween != null and is_instance_valid(_intro_tween):
		_intro_tween.kill()
	_intro_tween = create_tween()
	_intro_tween.tween_property(_invite_panel, "modulate:a", 1.0, 0.25)


func _on_accept_invite_pressed() -> void:
	if _choice_locked or not _intro_running:
		return
	_choice_locked = true
	if _accept_btn != null:
		_accept_btn.disabled = true
	if _decline_btn != null:
		_decline_btn.disabled = true
	if _glitch_tween != null and is_instance_valid(_glitch_tween):
		_glitch_tween.kill()
	_glitch_tween = create_tween()
	_glitch_tween.tween_interval(0.30)
	_glitch_tween.tween_callback(Callable(self, "_proceed_after_invite_choice"))


func _on_decline_invite_pressed() -> void:
	if _choice_locked or not _intro_running or _decline_btn == null:
		return
	_choice_locked = true
	if _accept_btn != null:
		_accept_btn.disabled = true
	_decline_btn.disabled = true
	_play_decline_glitch()


func _play_decline_glitch() -> void:
	if _glitch_tween != null and is_instance_valid(_glitch_tween):
		_glitch_tween.kill()
	_glitch_tween = create_tween()
	_glitch_tween.tween_callback(Callable(self, "_glitch_step").bind("О_тк#л0н...", Color("#e6482e"), Vector2(-6.0, 2.0)))
	_glitch_tween.tween_interval(0.07)
	_glitch_tween.tween_callback(Callable(self, "_glitch_step").bind("П#и_нять?", Color("#a25ddc"), Vector2(7.0, -3.0)))
	_glitch_tween.tween_interval(0.07)
	_glitch_tween.tween_callback(Callable(self, "_glitch_step").bind("Пр$иня#ь", Color("#e6482e"), Vector2(-4.0, 1.0)))
	_glitch_tween.tween_interval(0.07)
	_glitch_tween.tween_callback(Callable(self, "_glitch_step").bind("Принять", Color("#f4b41b"), Vector2.ZERO))
	_glitch_tween.tween_interval(0.35)
	_glitch_tween.tween_callback(Callable(self, "_proceed_after_invite_choice"))


func _glitch_step(txt: String, col: Color, offset: Vector2) -> void:
	if _decline_btn == null or not is_instance_valid(_decline_btn):
		return
	_decline_btn.text = txt
	_decline_btn.modulate = col
	_decline_btn.position += offset
	if offset == Vector2.ZERO and _decline_btn.get_parent() is Container:
		(_decline_btn.get_parent() as Container).queue_sort()


func _proceed_after_invite_choice() -> void:
	if not _intro_running:
		return
	if _invite_panel != null:
		_invite_panel.visible = false
	if _intro_sprite != null:
		_intro_sprite.continue_after_choice()


func _on_intro_cutscene_finished() -> void:
	if not _intro_running:
		return
	if _fade_black_rect != null:
		_fade_black_rect.visible = true
		_fade_black_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	if _intro_tween != null and is_instance_valid(_intro_tween):
		_intro_tween.kill()
	_intro_tween = create_tween()
	if _fade_black_rect != null:
		_intro_tween.tween_property(_fade_black_rect, "color:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_intro_tween.tween_callback(Callable(self, "_on_intro_fade_finished"))


func _on_intro_fade_finished() -> void:
	_intro_running = false
	start_story_requested.emit()
