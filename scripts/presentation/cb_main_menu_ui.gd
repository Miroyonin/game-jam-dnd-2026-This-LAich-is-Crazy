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
const XP_PIXEL_SCALE: int = 3
const XP_FILL_COLOR: Color = Color("#f4eae0")

static var _xp_window_tex: ImageTexture = null
static var _xp_button_tex: ImageTexture = null

var _root: Control = null
var _windows_container: Control = null
var _menu_window: Control = null
var _hero_window: Control = null
var _settings_window: Control = null
var _settings_title_lbl: Label = null
var _settings_font_btn: Button = null
var _settings_sound_btn: Button = null
var _settings_reset_btn: Button = null
var _settings_close_btn: Button = null
var _reset_confirm_armed: bool = false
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
	var menu_win_size := Vector2(390.0, 490.0)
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
	if _fade_black_rect != null:
		_fade_black_rect.visible = false
		_fade_black_rect.color.a = 0.0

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
		b.modulate = Color(1.08, 1.04, 0.94, 1.0) if i == _selected_idx else Color(0.88, 0.86, 0.92, 1.0)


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
	return "ЗВУК: ВЫКЛ" if AudioServer.is_bus_mute(0) else "ЗВУК: ВКЛ"


func _refresh_settings_labels() -> void:
	if _settings_font_btn != null:
		_settings_font_btn.text = CBUiFonts.get_menu_toggle_label()
	if _settings_sound_btn != null:
		_settings_sound_btn.text = _get_sound_label()
	if _settings_reset_btn != null:
		_settings_reset_btn.text = "ТОЧНО СБРОСИТЬ?" if _reset_confirm_armed else "СБРОСИТЬ СОХРАНЕНИЕ"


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
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_refresh_settings_labels()


func _on_settings_reset_pressed() -> void:
	if not _reset_confirm_armed:
		_reset_confirm_armed = true
		_refresh_settings_labels()
		return
	_reset_confirm_armed = false
	_refresh_settings_labels()
	if _settings_window != null:
		_settings_window.visible = false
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
		_settings_window.size = Vector2(430.0, 320.0) if is_px else Vector2(360.0, 300.0)
	if _settings_title_lbl != null:
		_settings_title_lbl.add_theme_font_size_override("font_size", 16 if is_px else 22)
	for sb: Button in [_settings_font_btn, _settings_sound_btn, _settings_reset_btn, _settings_close_btn]:
		if sb != null and is_instance_valid(sb):
			sb.add_theme_font_size_override("font_size", 12 if is_px else 16)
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
