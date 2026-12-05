class_name CBMainMenuUi
extends CanvasLayer

## Minimalist Start Menu overlay above the live 3D arena and below F5 debug overlay (layer = 5).
## Hosts CBMainMenuIntro on the right, slides it to center on Start, and runs the Lich invite dialog.

signal start_story_requested()
signal start_tutorial_requested()
signal continue_run_requested()
signal reset_saves_requested()
signal quit_requested()

const XP_WINDOW_TEX_PATH: String = "res://assets/ui/windows_xp_ui.png"
const XP_BUTTON_TEX_PATH: String = "res://assets/ui/windows_xp_button.png"
const SLIDEBAR_LEVER_TEX_PATH: String = "res://assets/ui/slidebar_lever.png"
const XP_PIXEL_SCALE: int = 3
const XP_FILL_COLOR: Color = Color("#f4eae0")

static var _xp_window_tex: ImageTexture = null
static var _xp_button_tex: ImageTexture = null
static var _slidebar_lever_tex: ImageTexture = null

var _root: Control = null
var _windows_container: Control = null
var _menu_window: Control = null
var _hero_window: Control = null
var _settings_window: Control = null
var _settings_title_lbl: Label = null
var _settings_font_btn: Button = null
var _settings_sound_btn: Button = null
var _settings_lang_btn: Button = null
var _settings_reset_btn: Button = null
var _settings_close_btn: Button = null
var _audio_window: Control = null
var _audio_title_lbl: Label = null
var _audio_rows: Array[Dictionary] = []
var _audio_close_btn: Button = null
var _achievements_window: Control = null
var _ach_title_lbl: Label = null
var _ach_count_lbl: Label = null
var _ach_list_box: VBoxContainer = null
var _ach_close_btn: Button = null
var _reset_confirm_armed: bool = false
var _selected_difficulty: String = "hard"
var _language_selected_this_session: bool = false
var _language_overlay: ColorRect = null
var _language_window: Control = null
var _lang_ru_btn: Button = null
var _lang_en_btn: Button = null
var _difficulty_overlay: ColorRect = null
var _difficulty_window: Control = null
var _diff_title_lbl: Label = null
var _diff_easy_btn: Button = null
var _diff_medium_btn: Button = null
var _diff_hard_btn: Button = null
var _diff_back_btn: Button = null
var _btn_by_action: Dictionary = {}
var _hero_content: Control = null
var _menu_panel: PanelContainer = null
var _vbox: VBoxContainer = null
var _title_lbl: Label = null
var _sub_lbl: Label = null
var _hint_lbl: Label = null
var _all_menu_buttons: Array[Button] = []
var _buttons: Array[Button] = []
var _action_ids: Array[String] = []
var _continue_button: Button = null
var _selected_idx: int = 0
var _active: bool = false
var _fade_tween: Tween = null
var _drag_window: Control = null
var _drag_offset: Vector2 = Vector2.ZERO
var _top_window_z: int = 6

var _intro_sprite: CBMainMenuIntro = null
var _invite_panel: Control = null
var _accept_btn: Button = null
var _decline_btn: Button = null
var _fade_black_rect: ColorRect = null

var _intro_running: bool = false
var _choice_locked: bool = false
var _intro_tween: Tween = null
var _glitch_tween: Tween = null
var _click_on_player: AudioStreamPlayer = null
var _click_off_player: AudioStreamPlayer = null
var _key_player: AudioStreamPlayer = null
var _key_streams: Array[AudioStream] = []
var _key_cursor: int = 0


func _ready() -> void:
	layer = 5
	ensure_ui()
	hide_menu(false)


func _input(event: InputEvent) -> void:
	if not _active or _intro_running or not is_inside_tree():
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_play_menu_click(mb.pressed)
	elif event is InputEventKey:
		var ek: InputEventKey = event as InputEventKey
		if ek.pressed and not ek.echo:
			var is_enter: bool = ek.keycode == KEY_ENTER or ek.keycode == KEY_KP_ENTER
			_play_menu_key(is_enter)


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
	bg_black.color = Color("#120d18")
	bg_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg_black)

	_windows_container = Control.new()
	_windows_container.name = "WindowsContainer"
	_windows_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_windows_container.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(_windows_container)

	var vp_size: Vector2 = _get_vp_size()
	var menu_win_size := Vector2(390.0, 536.0)
	var menu_win_pos := Vector2(maxf(24.0, vp_size.x * 0.06), maxf(24.0, (vp_size.y - menu_win_size.y) * 0.5))
	var menu_bundle: Dictionary = _create_xp_window("MenuWindow", "Подземелье.exe...", menu_win_pos, menu_win_size)
	_menu_window = menu_bundle["window"] as Control
	var menu_content: Control = menu_bundle["content"] as Control

	_menu_panel = PanelContainer.new()
	_menu_panel.name = "MenuPanel"
	_menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := StyleBoxEmpty.new()
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	_menu_panel.add_theme_stylebox_override("panel", style)
	menu_content.add_child(_menu_panel)

	_vbox = VBoxContainer.new()
	_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_vbox.add_theme_constant_override("separation", 10)
	_menu_panel.add_child(_vbox)

	_title_lbl = Label.new()
	_title_lbl.text = "Подземелье.exe..."
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 16)
	_title_lbl.add_theme_color_override("font_color", Color("#3b1c32"))
	_vbox.add_child(_title_lbl)

	var sep := HSeparator.new()
	_vbox.add_child(sep)

	_continue_button = _add_menu_button("ПРОДОЛЖИТЬ", "CONTINUE", false)
	_add_menu_button("НАЧАТЬ", "STORY", false)
	_add_menu_button("АРКАДА (недоступно)", "ARCADE", true)
	_add_menu_button("РИТМ (недоступно)", "RHYTHM", true)
	_add_menu_button("ДОСТИЖЕНИЯ", "ACHIEVEMENTS", false)
	_add_menu_button("НАСТРОЙКИ", "SETTINGS", false)
	_add_menu_button("ВЫХОД", "QUIT", false)

	_hint_lbl = Label.new()
	_hint_lbl.text = "W/S + Enter · Окна перетаскиваются"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.add_theme_font_size_override("font_size", 9)
	_hint_lbl.add_theme_color_override("font_color", Color("#6b5360"))
	_vbox.add_child(_hint_lbl)

	var hero_win_size := Vector2(540.0, 540.0)
	var hero_win_pos := Vector2(maxf(menu_win_pos.x + menu_win_size.x + 36.0, vp_size.x * 0.48), maxf(24.0, (vp_size.y - hero_win_size.y) * 0.5))
	var hero_bundle: Dictionary = _create_xp_window("HeroWindow", "Вебкамера", hero_win_pos, hero_win_size, Color.BLACK)
	_hero_window = hero_bundle["window"] as Control
	_hero_content = hero_bundle["content"] as Control
	_hero_content.clip_contents = true

	_intro_sprite = CBMainMenuIntro.new()
	_intro_sprite.name = "MenuIntroSprite"
	_intro_sprite.ensure_visuals()
	_intro_sprite.custom_minimum_size = Vector2.ZERO
	_intro_sprite.anchor_left = 0.0
	_intro_sprite.anchor_top = 0.0
	_intro_sprite.anchor_right = 1.0
	_intro_sprite.anchor_bottom = 1.0
	_intro_sprite.offset_left = 10.0
	_intro_sprite.offset_top = 10.0
	_intro_sprite.offset_right = -10.0
	_intro_sprite.offset_bottom = -10.0
	_intro_sprite.start_cycle_entered.connect(_on_intro_cycle_entered)
	_intro_sprite.intro_cutscene_finished.connect(_on_intro_cutscene_finished)
	_hero_content.add_child(_intro_sprite)

	_build_settings_window(vp_size)
	_build_audio_window(vp_size)
	_build_achievements_window(vp_size)
	_build_difficulty_overlay(vp_size)
	_build_language_overlay(vp_size)

	var inv_w: float = minf(660.0, vp_size.x * 0.56)
	var inv_h: float = 172.0
	var inv_pos := Vector2((vp_size.x - inv_w) * 0.5, vp_size.y * 0.72)
	var inv_bundle: Dictionary = _create_xp_window("LichInviteDialog", "Входящее сообщение...", inv_pos, Vector2(inv_w, inv_h), XP_FILL_COLOR, _root)
	_invite_panel = inv_bundle["window"] as Control
	_invite_panel.visible = false
	_invite_panel.z_index = 50
	_invite_panel.anchor_left = 0.5
	_invite_panel.anchor_right = 0.5
	_invite_panel.anchor_top = 0.72
	_invite_panel.anchor_bottom = 0.72
	_invite_panel.offset_left = -inv_w * 0.5
	_invite_panel.offset_right = inv_w * 0.5
	_invite_panel.offset_top = 0.0
	_invite_panel.offset_bottom = inv_h
	var inv_content: Control = inv_bundle["content"] as Control

	var inv_vbox := VBoxContainer.new()
	inv_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	inv_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	inv_vbox.add_theme_constant_override("separation", 14)
	inv_content.add_child(inv_vbox)

	var inv_label := Label.new()
	inv_label.name = "InviteText"
	inv_label.text = "Лич приглашает Вас в своё подземелье"
	inv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inv_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inv_label.add_theme_font_size_override("font_size", 13)
	inv_label.add_theme_color_override("font_color", Color("#3b1c32"))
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
	_style_xp_button(_accept_btn)
	_accept_btn.pressed.connect(_on_accept_invite_pressed)
	btn_row.add_child(_accept_btn)

	_decline_btn = Button.new()
	_decline_btn.name = "DeclineInviteBtn"
	_decline_btn.text = "Отклонить"
	_decline_btn.custom_minimum_size = Vector2(150.0, 38.0)
	_decline_btn.add_theme_font_size_override("font_size", 16)
	_style_xp_button(_decline_btn)
	_decline_btn.pressed.connect(_on_decline_invite_pressed)
	btn_row.add_child(_decline_btn)

	_fade_black_rect = ColorRect.new()
	_fade_black_rect.name = "IntroFadeBlack"
	_fade_black_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_black_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_black_rect.visible = false
	_fade_black_rect.z_index = 70
	_fade_black_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_black_rect)

	_position_intro_for_menu()
	_refresh_localized_texts()


func _style_xp_button(btn: Button) -> void:
	btn.add_theme_color_override("font_color", Color("#fff4e4"))
	btn.add_theme_color_override("font_hover_color", Color("#ffe082"))
	btn.add_theme_color_override("font_focus_color", Color("#ffe082"))
	btn.add_theme_color_override("font_pressed_color", Color("#f4b41b"))
	btn.add_theme_color_override("font_disabled_color", Color("#8a7888"))
	btn.add_theme_color_override("font_outline_color", Color("#1e121e"))
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_stylebox_override("normal", _create_xp_button_style(Color(1.0, 1.0, 1.0, 1.0)))
	btn.add_theme_stylebox_override("hover", _create_xp_button_style(Color(1.15, 1.10, 1.22, 1.0)))
	btn.add_theme_stylebox_override("pressed", _create_xp_button_style(Color(0.84, 0.80, 0.90, 1.0)))
	btn.add_theme_stylebox_override("focus", _create_xp_button_style(Color(1.12, 1.08, 1.18, 1.0)))
	btn.add_theme_stylebox_override("disabled", _create_xp_button_style(Color(0.65, 0.62, 0.68, 0.75)))


func _add_menu_button(label_text: String, action_id: String, is_disabled: bool) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.disabled = is_disabled
	btn.custom_minimum_size = Vector2(0.0, 38.0)
	btn.add_theme_font_size_override("font_size", 12)
	_style_xp_button(btn)
	_all_menu_buttons.append(btn)
	_btn_by_action[action_id] = btn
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


func _create_xp_window(win_name: String, title_text: String, win_pos: Vector2, win_size: Vector2, fill_color: Color = XP_FILL_COLOR, parent_node: Control = null) -> Dictionary:
	var win := Control.new()
	win.name = win_name
	win.position = win_pos
	win.size = win_size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	var target_parent: Control = parent_node if parent_node != null else _windows_container
	if target_parent == null:
		target_parent = _root
	target_parent.add_child(win)
	if target_parent == _windows_container:
		win.gui_input.connect(_on_window_body_input.bind(win))

	var fill := ColorRect.new()
	fill.name = "WindowFill"
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.offset_left = 9.0
	fill.offset_right = -9.0
	fill.offset_top = 20.0
	fill.offset_bottom = -9.0
	fill.color = fill_color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(fill)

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
	win.add_child(frame)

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
	win.add_child(title_lbl)

	var content := Control.new()
	content.name = "WindowContent"
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 12.0
	content.offset_right = -12.0
	content.offset_top = 24.0
	content.offset_bottom = -12.0
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	win.add_child(content)

	var drag_bar := Control.new()
	drag_bar.name = "TitleDragBar"
	drag_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	drag_bar.offset_bottom = 24.0
	drag_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	drag_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	drag_bar.gui_input.connect(_on_window_drag_input.bind(win))
	win.add_child(drag_bar)

	return {"window": win, "content": content}


func _bring_window_to_front(win: Control) -> void:
	if win == null or _windows_container == null or win.get_parent() != _windows_container:
		return
	win.move_to_front()
	var z_step: int = 0
	for ch: Node in _windows_container.get_children():
		if ch is Control:
			(ch as Control).z_index = z_step
			z_step += 10


func _on_window_body_input(event: InputEvent, win: Control) -> void:
	if not _active or _intro_running or win == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_bring_window_to_front(win)


func _on_window_drag_input(event: InputEvent, win: Control) -> void:
	if not _active or _intro_running or win == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag_window = win
				_drag_offset = mb.global_position - win.position
				_bring_window_to_front(win)
			elif _drag_window == win:
				_drag_window = null
	elif event is InputEventMouseMotion and _drag_window == win:
		var mm := event as InputEventMouseMotion
		var vp_size: Vector2 = _get_vp_size()
		var next_pos: Vector2 = mm.global_position - _drag_offset
		next_pos.x = clampf(next_pos.x, 0.0, maxf(0.0, vp_size.x - win.size.x))
		next_pos.y = clampf(next_pos.y, 0.0, maxf(0.0, vp_size.y - win.size.y))
		win.position = next_pos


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
	if _menu_window == null or _hero_window == null:
		return
	var vp_size: Vector2 = _get_vp_size()
	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	var menu_w: float = clampf(vp_size.x * 0.34, 410.0, 470.0) if is_px else clampf(vp_size.x * 0.27, 320.0, 360.0)
	var menu_h: float = clampf(vp_size.y * 0.70, 460.0, 520.0) if is_px else clampf(vp_size.y * 0.66, 430.0, 470.0)
	var menu_win_size := Vector2(menu_w, menu_h)
	var menu_win_pos := Vector2(maxf(20.0, vp_size.x * 0.045), maxf(20.0, (vp_size.y - menu_h) * 0.5))
	_menu_window.size = menu_win_size
	_menu_window.position = menu_win_pos

	var max_hero_w: float = maxf(360.0, vp_size.x - (menu_win_pos.x + menu_w + 48.0))
	var hero_w: float = minf(max_hero_w, clampf(vp_size.x * 0.54, 480.0, 680.0))
	var hero_h: float = clampf(vp_size.y * 0.86, 460.0, 620.0)
	var hero_win_size := Vector2(hero_w, hero_h)
	var hero_x: float = menu_win_pos.x + menu_w + maxf(28.0, (max_hero_w - hero_w) * 0.5)
	var hero_win_pos := Vector2(hero_x, maxf(18.0, (vp_size.y - hero_h) * 0.5))
	_hero_window.size = hero_win_size
	_hero_window.position = hero_win_pos


func _get_vp_size() -> Vector2:
	if is_inside_tree() and get_viewport() != null:
		var s: Vector2 = get_viewport().get_visible_rect().size
		if s.x > 1.0 and s.y > 1.0:
			return s
	return Vector2(1280.0, 720.0)


func _ensure_menu_audio() -> void:
	if _click_on_player != null:
		return
	_click_on_player = AudioStreamPlayer.new()
	_click_on_player.name = "MenuClickOn"
	_click_on_player.bus = &"SFX"
	_click_on_player.volume_db = -9.0
	_click_on_player.stream = _load_menu_audio("res://audio/sfx/mouse_click_on.wav")
	add_child(_click_on_player)

	_click_off_player = AudioStreamPlayer.new()
	_click_off_player.name = "MenuClickOff"
	_click_off_player.bus = &"SFX"
	_click_off_player.volume_db = -9.0
	_click_off_player.stream = _load_menu_audio("res://audio/sfx/mouse_click_off.wav")
	add_child(_click_off_player)

	_key_player = AudioStreamPlayer.new()
	_key_player.name = "MenuKeyPlayer"
	_key_player.bus = &"SFX"
	_key_player.volume_db = -18.0
	add_child(_key_player)

	_key_streams.clear()
	for idx: int in range(1, 21):
		var kp: String = "res://audio/sfx/keys/key_%02d.wav" % idx
		var ks: AudioStream = _load_menu_audio(kp)
		if ks != null:
			_key_streams.append(ks)


func _load_menu_audio(res_path: String) -> AudioStream:
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path)
		if res is AudioStream:
			return res as AudioStream
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if res_path.ends_with(".wav") and FileAccess.file_exists(abs_path):
		return AudioStreamWAV.load_from_file(abs_path)
	return null


func _play_menu_click(pressed_down: bool) -> void:
	_ensure_menu_audio()
	var pl: AudioStreamPlayer = _click_on_player if pressed_down else _click_off_player
	if pl != null and pl.stream != null and pl.is_inside_tree():
		pl.play()


func _play_menu_key(is_enter: bool) -> void:
	_ensure_menu_audio()
	if _key_player == null or not _key_player.is_inside_tree() or _key_streams.is_empty():
		return
	var stream: AudioStream = _key_streams[_key_cursor % _key_streams.size()]
	_key_cursor = (_key_cursor + 1) % _key_streams.size()
	_key_player.stream = stream
	_key_player.volume_db = -12.0 if is_enter else -18.0
	_key_player.play()


func _start_menu_music() -> void:
	if not is_inside_tree():
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	if am == null:
		return
	var stream: AudioStream = _load_menu_audio("res://audio/music/main_menu.wav")
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		if wav.loop_end <= 0:
			wav.loop_end = maxi(1, int(wav.get_length() * float(wav.mix_rate)))
	am.call("play_music", stream, 0.6)


func _stop_menu_music(fade_sec: float = 0.45) -> void:
	if not is_inside_tree():
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("stop_music", fade_sec)


func show_menu() -> void:
	ensure_ui()
	_ensure_menu_audio()
	_start_menu_music()
	_kill_menu_tweens()
	_active = true
	_intro_running = false
	_choice_locked = false
	_refresh_continue_visibility()
	var visible_indices: Array[int] = _selectable_indices()
	_selected_idx = visible_indices[0] if not visible_indices.is_empty() else 0
	_root.visible = true
	_root.modulate.a = 1.0

	if _menu_window != null:
		_menu_window.visible = true
		_menu_window.modulate.a = 1.0
		_menu_window.mouse_filter = Control.MOUSE_FILTER_STOP
	if _hero_window != null:
		_hero_window.visible = true
		_hero_window.modulate.a = 1.0
		_hero_window.mouse_filter = Control.MOUSE_FILTER_STOP
	if _settings_window != null:
		_settings_window.visible = false
	if _audio_window != null:
		_audio_window.visible = false
	if _achievements_window != null:
		_achievements_window.visible = false
	_bring_window_to_front(_hero_window)
	_bring_window_to_front(_menu_window)
	_drag_window = null
	_top_window_z = 10
	_apply_font_layout()
	_position_intro_for_menu()

	if _intro_sprite != null:
		_intro_sprite.visible = true
		_intro_sprite.modulate = Color.WHITE
		_intro_sprite.reset_to_menu()

	if _invite_panel != null:
		_invite_panel.visible = false
	if _difficulty_overlay != null:
		_difficulty_overlay.visible = false
	if _fade_black_rect != null:
		_fade_black_rect.visible = false
		_fade_black_rect.color.a = 0.0
	if _language_overlay != null:
		var need_lang: bool = not _language_selected_this_session and DisplayServer.get_name() != "headless"
		_language_overlay.visible = need_lang

	_refresh_localized_texts()
	_refresh_selection()


func hide_menu(fade: bool = true) -> void:
	ensure_ui()
	var was_open: bool = _active or _intro_running
	_active = false
	_intro_running = false
	_choice_locked = false
	if was_open:
		_stop_menu_music(0.35)
	_kill_menu_tweens()
	if _settings_window != null:
		_settings_window.visible = false
	if _audio_window != null:
		_audio_window.visible = false
	if _achievements_window != null:
		_achievements_window.visible = false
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
	if not _active or _intro_running or _is_modal_blocking():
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
	if not _active or _intro_running or _is_modal_blocking() or _buttons.is_empty():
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
		b.modulate = Color(1.08, 1.04, 0.94, 1.0) if i == _selected_idx else Color(0.88, 0.86, 0.92, 1.0)


func _is_modal_blocking() -> bool:
	if _language_overlay != null and _language_overlay.visible:
		return true
	if _difficulty_overlay != null and _difficulty_overlay.visible:
		return true
	return false


func get_selected_difficulty() -> String:
	return _selected_difficulty


func _trigger_action(action_id: String) -> void:
	if not _active or _intro_running or _is_modal_blocking():
		return
	match action_id:
		"CONTINUE":
			continue_run_requested.emit()
		"STORY":
			if not is_inside_tree() or DisplayServer.get_name() == "headless":
				start_story_requested.emit()
				return
			_open_difficulty_overlay()
		"TUTORIAL":
			start_tutorial_requested.emit()
		"ACHIEVEMENTS":
			_toggle_achievements_window()
		"SETTINGS":
			_toggle_settings_window()
		"QUIT":
			quit_requested.emit()


func _build_settings_window(vp_size: Vector2) -> void:
	var set_size := Vector2(430.0, 270.0)
	var set_pos := Vector2(maxf(32.0, (vp_size.x - set_size.x) * 0.5), maxf(32.0, (vp_size.y - set_size.y) * 0.5))
	var set_bundle: Dictionary = _create_xp_window("SettingsWindow", "Настройки.exe", set_pos, set_size)
	_settings_window = set_bundle["window"] as Control
	_settings_window.visible = false
	var set_content: Control = set_bundle["content"] as Control

	var pad := PanelContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 18
	empty_sb.content_margin_right = 18
	empty_sb.content_margin_top = 12
	empty_sb.content_margin_bottom = 14
	pad.add_theme_stylebox_override("panel", empty_sb)
	set_content.add_child(pad)

	var svbox := VBoxContainer.new()
	svbox.alignment = BoxContainer.ALIGNMENT_CENTER
	svbox.add_theme_constant_override("separation", 10)
	pad.add_child(svbox)

	_settings_title_lbl = Label.new()
	_settings_title_lbl.text = "НАСТРОЙКИ"
	_settings_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_title_lbl.add_theme_font_size_override("font_size", 16)
	_settings_title_lbl.add_theme_color_override("font_color", Color("#3b1c32"))
	svbox.add_child(_settings_title_lbl)

	svbox.add_child(HSeparator.new())

	_settings_font_btn = _create_settings_button(CBUiFonts.get_menu_toggle_label(), _on_settings_font_pressed)
	svbox.add_child(_settings_font_btn)

	_settings_sound_btn = _create_settings_button(_get_sound_label(), _on_settings_sound_pressed)
	svbox.add_child(_settings_sound_btn)

	_settings_lang_btn = _create_settings_button(_get_lang_label(), _on_settings_lang_pressed)
	svbox.add_child(_settings_lang_btn)

	_settings_reset_btn = _create_settings_button("СБРОСИТЬ СОХРАНЕНИЕ", _on_settings_reset_pressed)
	svbox.add_child(_settings_reset_btn)

	_settings_close_btn = _create_settings_button("ЗАКРЫТЬ", func() -> void:
		_reset_confirm_armed = false
		_refresh_settings_labels()
		if _settings_window != null:
			_settings_window.visible = false
	)
	svbox.add_child(_settings_close_btn)


func _create_settings_button(label_text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0.0, 38.0)
	btn.add_theme_font_size_override("font_size", 12)
	_style_xp_button(btn)
	btn.pressed.connect(callback)
	return btn


func _get_sound_label() -> String:
	return "AUDIO CHANNELS..." if CBLocale.is_en() else "ГРОМКОСТЬ КАНАЛОВ..."


func _get_lang_label() -> String:
	return "LANGUAGE: ENGLISH" if CBLocale.is_en() else "ЯЗЫК: РУССКИЙ"


func _refresh_settings_labels() -> void:
	if _settings_title_lbl != null:
		_settings_title_lbl.text = CBLocale.pick("НАСТРОЙКИ", "SETTINGS")
	if _settings_font_btn != null:
		_settings_font_btn.text = CBUiFonts.get_menu_toggle_label()
	if _settings_sound_btn != null:
		_settings_sound_btn.text = _get_sound_label()
	if _settings_lang_btn != null:
		_settings_lang_btn.text = _get_lang_label()
	if _settings_reset_btn != null:
		if _reset_confirm_armed:
			_settings_reset_btn.text = CBLocale.pick("ТОЧНО СБРОСИТЬ?", "CONFIRM RESET?")
		else:
			_settings_reset_btn.text = CBLocale.pick("СБРОСИТЬ СОХРАНЕНИЕ", "RESET SAVE DATA")
	if _settings_close_btn != null:
		_settings_close_btn.text = CBLocale.pick("ЗАКРЫТЬ", "CLOSE")


func _toggle_settings_window() -> void:
	if _settings_window == null:
		return
	var opening: bool = not _settings_window.visible
	_reset_confirm_armed = false
	_settings_window.visible = opening
	if opening:
		_refresh_settings_labels()
		_apply_font_layout()
		var vp_size: Vector2 = _get_vp_size()
		_settings_window.position = Vector2(
			maxf(16.0, (vp_size.x - _settings_window.size.x) * 0.5),
			maxf(16.0, (vp_size.y - _settings_window.size.y) * 0.5)
		)
		_bring_window_to_front(_settings_window)


func _on_settings_font_pressed() -> void:
	CBUiFonts.set_pixel_font_enabled(not CBUiFonts.is_pixel_font_enabled(), get_tree())
	_refresh_settings_labels()
	_apply_font_layout()
	_position_intro_for_menu()


func _on_settings_sound_pressed() -> void:
	_toggle_audio_window()


func _on_settings_lang_pressed() -> void:
	var next_loc: String = "ru" if CBLocale.is_en() else "en"
	_apply_locale(next_loc)
	_refresh_localized_texts()


func _on_settings_reset_pressed() -> void:
	if not _reset_confirm_armed:
		_reset_confirm_armed = true
		_refresh_settings_labels()
		return
	_reset_confirm_armed = false
	_refresh_settings_labels()
	if _settings_window != null:
		_settings_window.visible = false
	if _audio_window != null:
		_audio_window.visible = false
	if _achievements_window != null:
		_achievements_window.visible = false
	reset_saves_requested.emit()


func _apply_font_layout() -> void:
	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	if _title_lbl != null:
		_title_lbl.add_theme_font_size_override("font_size", 16 if is_px else 22)
	if _sub_lbl != null:
		_sub_lbl.add_theme_font_size_override("font_size", 10 if is_px else 13)
	if _hint_lbl != null:
		_hint_lbl.add_theme_font_size_override("font_size", 9 if is_px else 12)
	for b: Button in _all_menu_buttons:
		if b != null and is_instance_valid(b):
			b.add_theme_font_size_override("font_size", 12 if is_px else 16)
	if _settings_window != null:
		_settings_window.size = Vector2(430.0, 368.0) if is_px else Vector2(360.0, 348.0)
	if _settings_title_lbl != null:
		_settings_title_lbl.add_theme_font_size_override("font_size", 16 if is_px else 22)
	for sb: Button in [_settings_font_btn, _settings_sound_btn, _settings_lang_btn, _settings_reset_btn, _settings_close_btn, _audio_close_btn, _ach_close_btn]:
		if sb != null and is_instance_valid(sb):
			sb.add_theme_font_size_override("font_size", 12 if is_px else 16)
	if _audio_window != null:
		_audio_window.size = Vector2(460.0, 380.0) if is_px else Vector2(410.0, 355.0)
	if _audio_title_lbl != null:
		_audio_title_lbl.add_theme_font_size_override("font_size", 15 if is_px else 20)
	for row: Dictionary in _audio_rows:
		var nl: Label = row.get("name_lbl", null) as Label
		var pl: Label = row.get("pct_lbl", null) as Label
		if nl != null:
			nl.add_theme_font_size_override("font_size", 11 if is_px else 14)
		if pl != null:
			pl.add_theme_font_size_override("font_size", 11 if is_px else 14)
	if _achievements_window != null:
		_achievements_window.size = Vector2(540.0, 450.0) if is_px else Vector2(480.0, 420.0)
	if _ach_title_lbl != null:
		_ach_title_lbl.add_theme_font_size_override("font_size", 15 if is_px else 20)
	if _ach_count_lbl != null:
		_ach_count_lbl.add_theme_font_size_override("font_size", 11 if is_px else 14)
	if _difficulty_window != null:
		var dw_size: Vector2 = Vector2(580.0, 350.0) if is_px else Vector2(460.0, 320.0)
		_difficulty_window.size = dw_size
		_difficulty_window.offset_left = -dw_size.x * 0.5
		_difficulty_window.offset_right = dw_size.x * 0.5
		_difficulty_window.offset_top = -dw_size.y * 0.5
		_difficulty_window.offset_bottom = dw_size.y * 0.5
	if _diff_title_lbl != null:
		_diff_title_lbl.add_theme_font_size_override("font_size", 14 if is_px else 18)
	for db: Button in [_diff_easy_btn, _diff_medium_btn, _diff_hard_btn, _diff_back_btn]:
		if db != null and is_instance_valid(db):
			db.add_theme_font_size_override("font_size", 11 if is_px else 14)
	if _language_window != null:
		var lw_size: Vector2 = Vector2(540.0, 260.0) if is_px else Vector2(440.0, 230.0)
		_language_window.size = lw_size
		_language_window.offset_left = -lw_size.x * 0.5
		_language_window.offset_right = lw_size.x * 0.5
		_language_window.offset_top = -lw_size.y * 0.5
		_language_window.offset_bottom = lw_size.y * 0.5
		var lang_prompt: Label = _language_window.find_child("LangPromptLabel", true, false) as Label
		if lang_prompt != null:
			lang_prompt.add_theme_font_size_override("font_size", 12 if is_px else 16)
	for lb: Button in [_lang_ru_btn, _lang_en_btn]:
		if lb != null and is_instance_valid(lb):
			lb.add_theme_font_size_override("font_size", 13 if is_px else 17)
	if _invite_panel != null:
		var vp_size: Vector2 = _get_vp_size()
		var inv_w: float = minf(660.0, vp_size.x * 0.56) if is_px else minf(560.0, vp_size.x * 0.46)
		_invite_panel.offset_left = -inv_w * 0.5
		_invite_panel.offset_right = inv_w * 0.5
		var inv_txt: Label = _invite_panel.find_child("InviteText", true, false) as Label
		if inv_txt != null:
			inv_txt.add_theme_font_size_override("font_size", 13 if is_px else 18)


func _start_intro_cutscene() -> void:
	_intro_running = true
	_active = false
	_choice_locked = false
	_stop_menu_music(0.45)
	_drag_window = null
	if _settings_window != null:
		_settings_window.visible = false
	if _audio_window != null:
		_audio_window.visible = false
	if _achievements_window != null:
		_achievements_window.visible = false
	if _menu_window != null:
		_menu_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _hero_window != null:
		_bring_window_to_front(_hero_window)

	var vp_size: Vector2 = _get_vp_size()
	var menu_exit_x: float = -_menu_window.size.x - 60.0 if _menu_window != null else -460.0

	if _intro_tween != null and is_instance_valid(_intro_tween):
		_intro_tween.kill()
	_intro_tween = create_tween().set_parallel(true)
	if _menu_window != null:
		_intro_tween.tween_property(_menu_window, "position:x", menu_exit_x, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_intro_tween.tween_property(_menu_window, "modulate:a", 0.0, 0.45)
	if _hero_window != null:
		_intro_tween.tween_property(_hero_window, "position", Vector2.ZERO, 0.60).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_intro_tween.tween_property(_hero_window, "size", vp_size, 0.60).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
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
		_decline_btn.text = CBLocale.pick("Отклонить", "Decline")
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
	if CBLocale.is_en():
		_glitch_tween.tween_callback(Callable(self, "_glitch_step").bind("D_ec#l1n...", Color("#e6482e"), Vector2(-6.0, 2.0)))
		_glitch_tween.tween_interval(0.07)
		_glitch_tween.tween_callback(Callable(self, "_glitch_step").bind("A#c_ept?", Color("#a25ddc"), Vector2(7.0, -3.0)))
		_glitch_tween.tween_interval(0.07)
		_glitch_tween.tween_callback(Callable(self, "_glitch_step").bind("Ac$ep#t", Color("#e6482e"), Vector2(-4.0, 1.0)))
		_glitch_tween.tween_interval(0.07)
		_glitch_tween.tween_callback(Callable(self, "_glitch_step").bind("Accept", Color("#f4b41b"), Vector2.ZERO))
	else:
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


func _build_difficulty_overlay(vp_size: Vector2) -> void:
	_difficulty_overlay = ColorRect.new()
	_difficulty_overlay.name = "DifficultyOverlay"
	_difficulty_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_difficulty_overlay.color = Color(0.04, 0.02, 0.06, 0.68)
	_difficulty_overlay.visible = false
	_difficulty_overlay.z_index = 60
	_difficulty_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_difficulty_overlay)

	var win_size := Vector2(520.0, 340.0)
	var win_pos := Vector2(maxf(24.0, (vp_size.x - win_size.x) * 0.5), maxf(24.0, (vp_size.y - win_size.y) * 0.5))
	var bundle: Dictionary = _create_xp_window("DifficultyWindow", "Сложность.exe", win_pos, win_size, XP_FILL_COLOR, _difficulty_overlay)
	_difficulty_window = bundle["window"] as Control
	_difficulty_window.anchor_left = 0.5
	_difficulty_window.anchor_right = 0.5
	_difficulty_window.anchor_top = 0.5
	_difficulty_window.anchor_bottom = 0.5
	_difficulty_window.offset_left = -win_size.x * 0.5
	_difficulty_window.offset_right = win_size.x * 0.5
	_difficulty_window.offset_top = -win_size.y * 0.5
	_difficulty_window.offset_bottom = win_size.y * 0.5
	var content: Control = bundle["content"] as Control

	var pad := PanelContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 18
	empty_sb.content_margin_right = 18
	empty_sb.content_margin_top = 12
	empty_sb.content_margin_bottom = 14
	pad.add_theme_stylebox_override("panel", empty_sb)
	content.add_child(pad)

	var dvbox := VBoxContainer.new()
	dvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	dvbox.add_theme_constant_override("separation", 10)
	pad.add_child(dvbox)

	_diff_title_lbl = Label.new()
	_diff_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_title_lbl.add_theme_font_size_override("font_size", 14)
	_diff_title_lbl.add_theme_color_override("font_color", Color("#3b1c32"))
	dvbox.add_child(_diff_title_lbl)

	dvbox.add_child(HSeparator.new())

	_diff_easy_btn = _create_settings_button("", func() -> void: _select_difficulty_and_start("easy"))
	dvbox.add_child(_diff_easy_btn)

	_diff_medium_btn = _create_settings_button("", func() -> void: _select_difficulty_and_start("medium"))
	dvbox.add_child(_diff_medium_btn)

	_diff_hard_btn = _create_settings_button("", func() -> void: _select_difficulty_and_start("hard"))
	dvbox.add_child(_diff_hard_btn)

	_diff_back_btn = _create_settings_button("", func() -> void:
		if _difficulty_overlay != null:
			_difficulty_overlay.visible = false
	)
	dvbox.add_child(_diff_back_btn)


func _open_difficulty_overlay() -> void:
	if _difficulty_overlay == null:
		_selected_difficulty = "hard"
		_start_intro_cutscene()
		return
	_refresh_localized_texts()
	_apply_font_layout()
	_difficulty_overlay.visible = true


func _select_difficulty_and_start(difficulty_id: String) -> void:
	_selected_difficulty = difficulty_id
	if _difficulty_overlay != null:
		_difficulty_overlay.visible = false
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		start_story_requested.emit()
		return
	_start_intro_cutscene()


func _build_language_overlay(vp_size: Vector2) -> void:
	_language_overlay = ColorRect.new()
	_language_overlay.name = "LanguageOverlay"
	_language_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_language_overlay.color = Color(0.04, 0.02, 0.06, 0.78)
	_language_overlay.visible = false
	_language_overlay.z_index = 65
	_language_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_language_overlay)

	var win_size := Vector2(540.0, 260.0)
	var win_pos := Vector2(maxf(24.0, (vp_size.x - win_size.x) * 0.5), maxf(24.0, (vp_size.y - win_size.y) * 0.5))
	var bundle: Dictionary = _create_xp_window("LanguageWindow", "Language / Язык", win_pos, win_size, XP_FILL_COLOR, _language_overlay)
	_language_window = bundle["window"] as Control
	_language_window.anchor_left = 0.5
	_language_window.anchor_right = 0.5
	_language_window.anchor_top = 0.5
	_language_window.anchor_bottom = 0.5
	_language_window.offset_left = -win_size.x * 0.5
	_language_window.offset_right = win_size.x * 0.5
	_language_window.offset_top = -win_size.y * 0.5
	_language_window.offset_bottom = win_size.y * 0.5
	var content: Control = bundle["content"] as Control

	var pad := PanelContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 20
	empty_sb.content_margin_right = 20
	empty_sb.content_margin_top = 14
	empty_sb.content_margin_bottom = 14
	pad.add_theme_stylebox_override("panel", empty_sb)
	content.add_child(pad)

	var lvbox := VBoxContainer.new()
	lvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	lvbox.add_theme_constant_override("separation", 12)
	pad.add_child(lvbox)

	var prompt := Label.new()
	prompt.name = "LangPromptLabel"
	prompt.text = "Выберите язык / Choose Language"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 12)
	prompt.add_theme_color_override("font_color", Color("#3b1c32"))
	lvbox.add_child(prompt)

	lvbox.add_child(HSeparator.new())

	_lang_ru_btn = _create_settings_button("Русский", func() -> void: _on_language_chosen("ru"))
	lvbox.add_child(_lang_ru_btn)

	_lang_en_btn = _create_settings_button("English", func() -> void: _on_language_chosen("en"))
	lvbox.add_child(_lang_en_btn)


func _on_language_chosen(locale_code: String) -> void:
	_language_selected_this_session = true
	_apply_locale(locale_code)
	if _language_overlay != null:
		_language_overlay.visible = false
	_refresh_localized_texts()


func _apply_locale(locale_code: String) -> void:
	CBLocale.set_locale(locale_code)
	var sm: Node = get_tree().root.get_node_or_null("SaveManager") if is_inside_tree() else null
	if sm != null and sm.has_method("set_locale"):
		sm.call("set_locale", locale_code)
	else:
		TranslationServer.set_locale(locale_code)


func _refresh_localized_texts() -> void:
	var en: bool = CBLocale.is_en()
	if _menu_window != null:
		var t: Label = _menu_window.find_child("TitleLabel", false, false) as Label
		if t != null:
			t.text = "DUNGEON.EXE" if en else "Подземелье.exe..."
	if _hero_window != null:
		var t: Label = _hero_window.find_child("TitleLabel", false, false) as Label
		if t != null:
			t.text = "Webcam" if en else "Вебкамера"
	if _settings_window != null:
		var t: Label = _settings_window.find_child("TitleLabel", false, false) as Label
		if t != null:
			t.text = "Settings.exe" if en else "Настройки.exe"
	if _difficulty_window != null:
		var t: Label = _difficulty_window.find_child("TitleLabel", false, false) as Label
		if t != null:
			t.text = "Difficulty.exe" if en else "Сложность.exe"
	if _invite_panel != null:
		var t: Label = _invite_panel.find_child("TitleLabel", false, false) as Label
		if t != null:
			t.text = "Incoming message..." if en else "Входящее сообщение..."
		var inv_txt: Label = _invite_panel.find_child("InviteText", true, false) as Label
		if inv_txt != null:
			inv_txt.text = "The Lich invites you into his dungeon" if en else "Лич приглашает Вас в своё подземелье"
	if _accept_btn != null:
		_accept_btn.text = "Accept" if en else "Принять"
	if _decline_btn != null:
		_decline_btn.text = "Decline" if en else "Отклонить"
	if _title_lbl != null:
		_title_lbl.text = "DUNGEON.EXE" if en else "Подземелье.exe..."
	if _hint_lbl != null:
		_hint_lbl.text = "W/S + Enter · Windows are draggable" if en else "W/S + Enter · Окна перетаскиваются"
	var btn_map: Dictionary = {
		"CONTINUE": "CONTINUE" if en else "ПРОДОЛЖИТЬ",
		"STORY": "NEW GAME" if en else "НАЧАТЬ",
		"ARCADE": "ARCADE (unavailable)" if en else "АРКАДА (недоступно)",
		"RHYTHM": "RHYTHM (unavailable)" if en else "РИТМ (недоступно)",
		"ACHIEVEMENTS": "ACHIEVEMENTS" if en else "ДОСТИЖЕНИЯ",
		"SETTINGS": "SETTINGS" if en else "НАСТРОЙКИ",
		"QUIT": "QUIT" if en else "ВЫХОД",
	}
	for act_id: String in btn_map.keys():
		var b: Button = _btn_by_action.get(act_id, null) as Button
		if b != null:
			b.text = String(btn_map[act_id])
	if _diff_title_lbl != null:
		_diff_title_lbl.text = "CHOOSE DIFFICULTY" if en else "ВЫБЕРИТЕ СЛОЖНОСТЬ"
	if _diff_easy_btn != null:
		_diff_easy_btn.text = "EASY" if en else "ЛЁГКАЯ"
	if _diff_medium_btn != null:
		_diff_medium_btn.text = "MEDIUM" if en else "СРЕДНЯЯ"
	if _diff_hard_btn != null:
		_diff_hard_btn.text = "HARD" if en else "СЛОЖНАЯ"
	if _diff_back_btn != null:
		_diff_back_btn.text = "BACK" if en else "НАЗАД"
	_refresh_audio_labels()
	_refresh_achievements_list()
	_refresh_settings_labels()


static func _get_slidebar_lever_tex() -> ImageTexture:
	if _slidebar_lever_tex != null:
		return _slidebar_lever_tex
	if not ResourceLoader.exists(SLIDEBAR_LEVER_TEX_PATH):
		return null
	var src_tex: Texture2D = load(SLIDEBAR_LEVER_TEX_PATH) as Texture2D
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
	_slidebar_lever_tex = ImageTexture.create_from_image(img)
	return _slidebar_lever_tex


func _get_bus_display_name(bus_name: String) -> String:
	var en: bool = CBLocale.is_en()
	match bus_name:
		"Master":
			return "MASTER VOLUME" if en else "ОБЩАЯ ГРОМКОСТЬ"
		"Music":
			return "MUSIC" if en else "МУЗЫКА"
		"SFX":
			return "EFFECTS" if en else "ЭФФЕКТЫ"
		"Voice":
			return "LICH VOICE" if en else "ГОЛОС ЛИЧА"
		_:
			return bus_name.to_upper()


func _read_bus_volume(bus_name: String) -> float:
	var am: Node = get_tree().root.get_node_or_null("AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("get_bus_volume"):
		return clampf(float(am.call("get_bus_volume", bus_name)), 0.0, 1.0)
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return 1.0
	if AudioServer.is_bus_mute(idx):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.0, 1.0)


func _write_bus_volume(bus_name: String, linear_val: float) -> void:
	var am: Node = get_tree().root.get_node_or_null("AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("set_bus_volume"):
		am.call("set_bus_volume", bus_name, linear_val)
		return
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		var v: float = clampf(linear_val, 0.0, 1.0)
		AudioServer.set_bus_mute(idx, v <= 0.001)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
	var sm: Node = get_tree().root.get_node_or_null("SaveManager") if is_inside_tree() else null
	if sm != null and sm.has_method("set_bus_volume_setting"):
		sm.call("set_bus_volume_setting", bus_name, linear_val)


func _build_audio_window(vp_size: Vector2) -> void:
	var win_size := Vector2(460.0, 380.0)
	var win_pos := Vector2(maxf(32.0, (vp_size.x - win_size.x) * 0.5 + 36.0), maxf(32.0, (vp_size.y - win_size.y) * 0.5 + 24.0))
	var bundle: Dictionary = _create_xp_window("AudioSettingsWindow", "Звук.exe", win_pos, win_size)
	_audio_window = bundle["window"] as Control
	_audio_window.visible = false
	var content: Control = bundle["content"] as Control

	var pad := PanelContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 18
	empty_sb.content_margin_right = 18
	empty_sb.content_margin_top = 12
	empty_sb.content_margin_bottom = 14
	pad.add_theme_stylebox_override("panel", empty_sb)
	content.add_child(pad)

	var avbox := VBoxContainer.new()
	avbox.alignment = BoxContainer.ALIGNMENT_CENTER
	avbox.add_theme_constant_override("separation", 10)
	pad.add_child(avbox)

	_audio_title_lbl = Label.new()
	_audio_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_audio_title_lbl.add_theme_font_size_override("font_size", 15)
	_audio_title_lbl.add_theme_color_override("font_color", Color("#3b1c32"))
	avbox.add_child(_audio_title_lbl)

	avbox.add_child(HSeparator.new())

	var lever_tex: ImageTexture = _get_slidebar_lever_tex()
	var track_sb := StyleBoxFlat.new()
	track_sb.bg_color = Color("#3b2738")
	track_sb.border_color = Color("#1e121e")
	track_sb.set_border_width_all(2)
	track_sb.set_corner_radius_all(3)
	track_sb.content_margin_top = 4
	track_sb.content_margin_bottom = 4

	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color("#d99a18")
	fill_sb.set_corner_radius_all(3)
	fill_sb.content_margin_top = 4
	fill_sb.content_margin_bottom = 4

	var fill_hl_sb := fill_sb.duplicate() as StyleBoxFlat
	fill_hl_sb.bg_color = Color("#f4b41b")

	_audio_rows.clear()
	var bus_count: int = AudioServer.bus_count
	for i: int in range(bus_count):
		var bus_name: String = String(AudioServer.get_bus_name(i))
		var row_box := VBoxContainer.new()
		row_box.add_theme_constant_override("separation", 4)
		avbox.add_child(row_box)

		var top_line := HBoxContainer.new()
		row_box.add_child(top_line)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.add_theme_color_override("font_color", Color("#3b1c32"))
		top_line.add_child(name_lbl)

		var pct_lbl := Label.new()
		pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct_lbl.custom_minimum_size = Vector2(54.0, 0.0)
		pct_lbl.add_theme_font_size_override("font_size", 11)
		pct_lbl.add_theme_color_override("font_color", Color("#6b3256"))
		top_line.add_child(pct_lbl)

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.custom_minimum_size = Vector2(0.0, 26.0)
		slider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slider.add_theme_stylebox_override("slider", track_sb)
		slider.add_theme_stylebox_override("grabber_area", fill_sb)
		slider.add_theme_stylebox_override("grabber_area_highlight", fill_hl_sb)
		if lever_tex != null:
			slider.add_theme_icon_override("grabber", lever_tex)
			slider.add_theme_icon_override("grabber_highlight", lever_tex)
			slider.add_theme_icon_override("grabber_disabled", lever_tex)
		var init_val: float = _read_bus_volume(bus_name)
		slider.set_value_no_signal(init_val)
		pct_lbl.text = "%d%%" % int(round(init_val * 100.0))
		slider.value_changed.connect(func(v: float) -> void:
			_write_bus_volume(bus_name, v)
			pct_lbl.text = "%d%%" % int(round(v * 100.0))
		)
		row_box.add_child(slider)

		_audio_rows.append({
			"bus_name": bus_name,
			"name_lbl": name_lbl,
			"pct_lbl": pct_lbl,
			"slider": slider,
		})

	_audio_close_btn = _create_settings_button("ЗАКРЫТЬ", func() -> void:
		if _audio_window != null:
			_audio_window.visible = false
	)
	avbox.add_child(_audio_close_btn)


func _refresh_audio_labels() -> void:
	var en: bool = CBLocale.is_en()
	if _audio_window != null:
		var t: Label = _audio_window.find_child("TitleLabel", false, false) as Label
		if t != null:
			t.text = "Audio.exe" if en else "Звук.exe"
	if _audio_title_lbl != null:
		_audio_title_lbl.text = "AUDIO CHANNELS" if en else "ГРОМКОСТЬ КАНАЛОВ"
	if _audio_close_btn != null:
		_audio_close_btn.text = "CLOSE" if en else "ЗАКРЫТЬ"
	for row: Dictionary in _audio_rows:
		var bname: String = String(row.get("bus_name", ""))
		var nl: Label = row.get("name_lbl", null) as Label
		var pl: Label = row.get("pct_lbl", null) as Label
		var sl: HSlider = row.get("slider", null) as HSlider
		if nl != null:
			nl.text = _get_bus_display_name(bname)
		if sl != null:
			var v: float = _read_bus_volume(bname)
			sl.set_value_no_signal(v)
			if pl != null:
				pl.text = "%d%%" % int(round(v * 100.0))


func _toggle_audio_window() -> void:
	if _audio_window == null:
		return
	var opening: bool = not _audio_window.visible
	_audio_window.visible = opening
	if opening:
		_refresh_audio_labels()
		_apply_font_layout()
		var vp_size: Vector2 = _get_vp_size()
		_audio_window.position = Vector2(
			maxf(16.0, (vp_size.x - _audio_window.size.x) * 0.5 + 32.0),
			maxf(16.0, (vp_size.y - _audio_window.size.y) * 0.5 + 24.0)
		)
		_bring_window_to_front(_audio_window)


func _build_achievements_window(vp_size: Vector2) -> void:
	var win_size := Vector2(540.0, 450.0)
	var win_pos := Vector2(maxf(32.0, (vp_size.x - win_size.x) * 0.5), maxf(32.0, (vp_size.y - win_size.y) * 0.5))
	var bundle: Dictionary = _create_xp_window("AchievementsWindow", "Достижения.exe", win_pos, win_size)
	_achievements_window = bundle["window"] as Control
	_achievements_window.visible = false
	var content: Control = bundle["content"] as Control

	var pad := PanelContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 16
	empty_sb.content_margin_right = 16
	empty_sb.content_margin_top = 12
	empty_sb.content_margin_bottom = 12
	pad.add_theme_stylebox_override("panel", empty_sb)
	content.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	pad.add_child(vbox)

	_ach_title_lbl = Label.new()
	_ach_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ach_title_lbl.add_theme_font_size_override("font_size", 15)
	_ach_title_lbl.add_theme_color_override("font_color", Color("#3b1c32"))
	vbox.add_child(_ach_title_lbl)

	_ach_count_lbl = Label.new()
	_ach_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ach_count_lbl.add_theme_font_size_override("font_size", 11)
	_ach_count_lbl.add_theme_color_override("font_color", Color("#6b3256"))
	vbox.add_child(_ach_count_lbl)

	vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_ach_list_box = VBoxContainer.new()
	_ach_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ach_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_ach_list_box)

	_ach_close_btn = _create_settings_button("ЗАКРЫТЬ", func() -> void:
		if _achievements_window != null:
			_achievements_window.visible = false
	)
	vbox.add_child(_ach_close_btn)


func _refresh_achievements_list() -> void:
	var en: bool = CBLocale.is_en()
	if _achievements_window != null:
		var t: Label = _achievements_window.find_child("TitleLabel", false, false) as Label
		if t != null:
			t.text = "Achievements.exe" if en else "Достижения.exe"
	if _ach_title_lbl != null:
		_ach_title_lbl.text = "ACHIEVEMENTS" if en else "ДОСТИЖЕНИЯ"
	if _ach_close_btn != null:
		_ach_close_btn.text = "CLOSE" if en else "ЗАКРЫТЬ"
	if _ach_list_box == null:
		return

	for ch: Node in _ach_list_box.get_children():
		_ach_list_box.remove_child(ch)
		ch.free()

	var items: Array[Dictionary] = []
	var sm: Node = get_tree().root.get_node_or_null("SaveManager") if is_inside_tree() else null
	if sm != null and sm.has_method("get_achievements_view_list"):
		var raw: Variant = sm.call("get_achievements_view_list")
		if raw is Array:
			for v: Variant in (raw as Array):
				if v is Dictionary:
					items.append(v as Dictionary)
	else:
		items = CBAchievementCatalog.build_view_list(null, CBLocale.current())

	var unlocked_cnt: int = 0
	for entry: Dictionary in items:
		if bool(entry.get("unlocked", false)):
			unlocked_cnt += 1
	if _ach_count_lbl != null:
		_ach_count_lbl.text = ("UNLOCKED: %d / %d" if en else "ОТКРЫТО: %d / %d") % [unlocked_cnt, items.size()]

	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	for entry: Dictionary in items:
		var is_unlocked: bool = bool(entry.get("unlocked", false))
		var is_hidden: bool = bool(entry.get("hidden", false))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#fff6e3") if is_unlocked else Color("#e3d6c9")
		sb.border_color = Color("#c88a12") if is_unlocked else Color("#9e8b7e")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", sb)

		var row_v := VBoxContainer.new()
		row_v.add_theme_constant_override("separation", 4)
		card.add_child(row_v)

		var title_lbl := Label.new()
		var raw_title: String = String(entry.get("title", ""))
		var raw_desc: String = String(entry.get("desc", ""))
		if not is_unlocked and is_hidden:
			title_lbl.text = "[?] " + ("Hidden achievement" if en else "Скрытое достижение")
			raw_desc = "???"
		else:
			title_lbl.text = ("[✓] " if is_unlocked else "[ ] ") + raw_title
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_font_size_override("font_size", 11 if is_px else 15)
		title_lbl.add_theme_color_override("font_color", Color("#2a1426") if is_unlocked else Color("#6e5a68"))
		row_v.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = raw_desc
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 9 if is_px else 12)
		desc_lbl.add_theme_color_override("font_color", Color("#4e364a") if is_unlocked else Color("#7d6a76"))
		row_v.add_child(desc_lbl)

		_ach_list_box.add_child(card)


func _toggle_achievements_window() -> void:
	if _achievements_window == null:
		return
	var opening: bool = not _achievements_window.visible
	_achievements_window.visible = opening
	if opening:
		_refresh_achievements_list()
		_apply_font_layout()
		var vp_size: Vector2 = _get_vp_size()
		_achievements_window.position = Vector2(
			maxf(16.0, (vp_size.x - _achievements_window.size.x) * 0.5),
			maxf(16.0, (vp_size.y - _achievements_window.size.y) * 0.5)
		)
		_bring_window_to_front(_achievements_window)
