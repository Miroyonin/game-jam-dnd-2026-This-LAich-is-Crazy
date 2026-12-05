class_name CBContractTableUi
extends CanvasLayer

## Native 2D contract cards, LichHandRig2D, LookUpZone/PokeButton (zero physics/area nodes), and STS tooltips.

enum TablePhase {
	HIDDEN,
	LICH_INTRO,
	TABLE_SELECT,
	SIGNING,
	LICH_OUTRO,
}

signal card_hovered(screen_center: Vector2, card_index: int)
signal card_unhovered()
signal card_selected(card_index: int)
signal look_up_requested(looking_up: bool)
signal lich_poked(poke_count: int)
signal sacrifice_preview_changed(hp_cost: int)
signal sacrifice_signing_started(hp_cost: int)
signal sacrifice_signing_cancelled()
signal outro_snap_requested(signed_card_index: int, exit_profile: Dictionary)
signal table_phase_changed(phase: int)
signal dialogue_auto_advanced(phase: int, line_text: String)

const CLASS_COLORS: Dictionary = {
	CBTypes.ContractClass.VOW: Color("#a25ddc"),
	CBTypes.ContractClass.TECTONIC: Color("#f4b41b"),
	CBTypes.ContractClass.PREDATION: Color("#e6482e"),
	CBTypes.ContractClass.SABOTAGE: Color("#38b764"),
	CBTypes.ContractClass.TEMPERAMENT: Color("#41a6f6"),
}

const HAND_SIZE: Vector2 = Vector2(128.0, 384.0)
const HAND_PIVOT_NORM: Vector2 = Vector2(0.62, 0.90)
const LOOK_ZONE_HEIGHT: float = 48.0
const LICH_HAND_TEX_PATH: String = "res://assets/ui/lich_hand.png"
const LICH_HAND_SHADER_PATH: String = "res://shaders/cb_lich_hand_2d.gdshader"
const CONTRACT_CARD_TEX_PATH: String = "res://assets/ui/contract.png"
const CONTRACT_TEAR_SHADER_PATH: String = "res://shaders/cb_contract_card.gdshader"
const INK_TEX_PATH: String = "res://assets/ui/ink_1.png"
const FEATHER_TEX_PATH: String = "res://assets/ui/feather_1.png"
const PURPLE_FLAME_SHADER_PATH: String = "res://shaders/cb_purple_flame_2d.gdshader"
const CHROMATIC_GLITCH_SHADER_PATH: String = "res://shaders/cb_chromatic_glitch_2d.gdshader"
const SPACE_TILE_TEX_PATH: String = "res://assets/environment/space_tile.png"
const SPACE_BG_SHADER_PATH: String = "res://shaders/cb_space_bg_3d.gdshader"
const INK_PIXEL_SCALE: float = 4.0
const FEATHER_PIXEL_SCALE: float = 6.0
const FEATHER_HOTSPOT_PX: Vector2 = Vector2(9.5, 56.5)
const TABLE_DIM_IDLE: Color = Color(0.03, 0.02, 0.05, 0.42)
const TABLE_DIM_SIGNING: Color = Color(0.02, 0.015, 0.04, 0.78)
const SIG_CANVAS_W: int = 72
const SIG_CANVAS_H: int = 22
const SIG_INK_BLACK_COLOR: Color = Color("#121018")
const SIG_INK_BLOOD_COLOR: Color = Color("#a8141c")
const SIG_MIN_PIXELS: int = 20
const BURN_DURATION: float = 1.35
const CONTRACT_CARD_PIXEL_SCALE: int = 3
const CONTRACT_CARD_PALETTES: Array = [
	["151515", "272727", "373737", "464545", "5A5958"],
	["362630", "65494D", "915D67", "BB7D73", "F2C096"],
	["2D2834", "5E4E60", "83648A", "B17DA6", "E5A3C0"],
]

static var _contract_card_variants: Array[ImageTexture] = []
static var _contract_tear_shader: Shader = null
static var _chromatic_glitch_shader: Shader = null
static var _lich_hand_tex: Texture2D = null
static var _lich_hand_shader: Shader = null
static var _ink_tex: Texture2D = null
static var _ink_blood_tex: Texture2D = null
static var _feather_tex: Texture2D = null
static var _purple_flame_shader: Shader = null
static var _space_tile_tex: Texture2D = null
static var _space_bg_shader: Shader = null

var theme: CBTableTheme = null

var _root: Control = null
var _dim_rect: ColorRect = null
var _table_content: Control = null
var _title_label: Label = null
var _hint_label: Label = null
var _cards_box: HBoxContainer = null
var _tooltip_panel: PanelContainer = null
var _tooltip_label: RichTextLabel = null
var _card_panels: Array[PanelContainer] = []
var _card_defs: Array[CBContractDef] = []
var _selected_idx: int = 0
var _active: bool = false
var _current_max_hp: int = 5
var _table_mode: String = ""

# Table phase state machine
var _table_phase: int = TablePhase.HIDDEN
var _phase_token: int = 0
var _last_opts: Dictionary = {}
var _cached_state: CBWorldState = null
var _voice_ref: CBLichVoice = null
var _sfx_ref: CBSfxPlayer = null
var _phase_tween: Tween = null
var _eyelid_tween: Tween = null
var _outro_fade_tween: Tween = null

# Lich intro/outro dialogue
const DIALOGUE_CHARS_PER_SEC: float = 34.0
var _intro_dialogue_panel: PanelContainer = null
var _intro_dialogue_rtl: RichTextLabel = null
var _eyelid_top: ColorRect = null
var _eyelid_bottom: ColorRect = null
var _dialogue_queue: Array[Dictionary] = []
var _dialogue_active_line: bool = false
var _dialogue_typing: bool = false
var _dialogue_full_text: String = ""
var _dialogue_tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING
var _dialogue_visible_chars: int = 0
var _dialogue_char_accum: float = 0.0
var _dialogue_spoken_count: int = 0
var _dialogue_hold_delay: float = 0.55
var _dialogue_hold_remaining: float = -1.0
var _dialogue_on_complete: Callable = Callable()

# LichHandRig2D
var _hand_rig: Control = null
var _hand_tex_rect: TextureRect = null
var _hand_fallback_rect: ColorRect = null
var _hand_sleeve_rect: ColorRect = null
var _hand_bubble_panel: PanelContainer = null
var _hand_bubble_label: Label = null
var _hand_current_pos: Vector2 = Vector2(640.0, 140.0)
var _hand_target_pos: Vector2 = Vector2(640.0, 140.0)
var _hand_press_timer: float = 0.0
var _hand_anim_time: float = 0.0
var _mind_mood: int = CBLichMind.Mood.OBSERVE
var _mind_respect: float = 0.0

# Look-Up & PokeButton (zero physics/area nodes)
var _look_up_zone: Control = null
var _look_down_zone: Control = null
var _poke_button: TextureButton = null
var _is_looking_up: bool = false
var _poke_count: int = 0
var _poke_ejections_this_visit: int = 0
var _poke_lock_active: bool = false
var _fade_tween: Tween = null
var _cam_tween: Tween = null

# Interactive Signing Phase
var _signing_active: bool = false
var _signing_burning: bool = false
var _awaiting_signed_inspect: bool = false
var _inspect_card_idx: int = -1
var _signing_card_idx: int = -1
var _signing_drawing: bool = false
var _signing_last_px: Vector2i = Vector2i(-1, -1)
var _signing_drawn_pixels: int = 0
var _signing_is_blood: bool = false
var _signing_sacrifice_emitted: bool = false
var _active_ink_color: Color = SIG_INK_BLACK_COLOR
var _sig_image: Image = null
var _sig_texture: ImageTexture = null
var _saved_title_text: String = ""
var _saved_hint_text: String = ""
var _signing_input_layer: Control = null
var _inkwell_rect: TextureRect = null
var _feather_cursor: TextureRect = null
var _cursor_dot: ColorRect = null
var _flame_overlay: ColorRect = null
var _ink_tween: Tween = null
var _burn_tween: Tween = null
var _zoom_tween: Tween = null
var _dim_tween: Tween = null
var _burn_elapsed: float = 0.0
var _feather_target_pos: Vector2 = Vector2.ZERO
var _feather_current_pos: Vector2 = Vector2.ZERO
var _signing_title_label: Label = null
var _signing_hint_label: Label = null
var _table_sfx_player: AudioStreamPlayer = null
var _quill_player: AudioStreamPlayer = null
var _table_sfx_cache: Dictionary = {}

# Isolated 3D SubViewport for the Table & LichGazeRig3D
var _viewport_container: SubViewportContainer = null
var _sub_viewport: SubViewport = null
var _table_camera: Camera3D = null
var _table_3d: CBOldTable3D = null

const TABLE_CAM_POS: Vector3 = Vector3(0.0, 6.8, 0.0)
const TABLE_CAM_PITCH: float = -90.0
const LOOKUP_CAM_POS: Vector3 = Vector3(0.0, 2.2, 3.8)
const LOOKUP_CAM_PITCH: float = 0.0


func _ready() -> void:
	layer = 4
	if theme == null:
		theme = CBTableTheme.load_or_default()
	ensure_ui()
	hide_cards()


func _exit_tree() -> void:
	_cleanup_signing_state()
	_dialogue_clear()
	_kill_fade_tween()
	_kill_cam_tween()
	_kill_phase_tween()
	_clear_cards()


func set_theme(p_theme: CBTableTheme) -> void:
	theme = p_theme if p_theme != null else CBTableTheme.new()
	_apply_hand_texture(false)
	if _table_3d != null:
		_table_3d.set_theme(theme)


func get_table_camera() -> Camera3D:
	return _table_camera


func get_table_3d() -> CBOldTable3D:
	return _table_3d


func set_voice_and_sfx(voice: CBLichVoice, sfx: CBSfxPlayer) -> void:
	_voice_ref = voice
	_sfx_ref = sfx


func get_table_phase() -> int:
	return _table_phase


func get_subviewport_texture() -> Texture2D:
	if _sub_viewport != null:
		return _sub_viewport.get_texture()
	return null


func update_gaze_eyes(norm_cursor: Vector2) -> void:
	if _table_3d != null:
		_table_3d.update_eye_tracking(norm_cursor)


func set_gaze_mood(mood: int, poke_count: int) -> void:
	if _table_3d != null:
		_table_3d.set_gaze_mood(mood, poke_count)


func pulse_gaze_jaw(speaking: bool) -> void:
	if _table_3d != null:
		_table_3d.pulse_jaw(speaking)


func apply_mind_state(mood: int, respect: float) -> void:
	_mind_mood = mood
	_mind_respect = respect


func is_looking_up() -> bool:
	return _is_looking_up


func is_signing() -> bool:
	return _signing_active or _signing_burning or _awaiting_signed_inspect


func get_hand_target_pos() -> Vector2:
	return _hand_target_pos


func get_poke_button() -> TextureButton:
	return _poke_button


func _process(delta: float) -> void:
	if not _active:
		return
	_process_dialogue(delta)
	if _signing_active and not _signing_burning and _feather_cursor != null and _feather_cursor.visible:
		var prev_pos: Vector2 = _feather_current_pos
		_feather_current_pos = _feather_current_pos.lerp(_feather_target_pos, clampf(delta * 16.0, 0.0, 1.0))
		var vel: Vector2 = (_feather_current_pos - prev_pos) / maxf(delta, 0.001)
		var base_rot: float = -10.0 if _signing_drawing else 0.0
		var inertia_rot: float = clampf((_feather_target_pos.x - _feather_current_pos.x) * 0.22 + vel.x * 0.006, -16.0, 16.0)
		_feather_cursor.position = _feather_current_pos - FEATHER_HOTSPOT_PX * FEATHER_PIXEL_SCALE
		_feather_cursor.rotation_degrees = base_rot + inertia_rot
		_update_quill_sfx(_signing_drawing, vel.length())
	else:
		_update_quill_sfx(false, 0.0)
	if _hand_rig == null:
		return
	_hand_anim_time += delta
	if _hand_press_timer > 0.0:
		_hand_press_timer = maxf(0.0, _hand_press_timer - delta)
		if _hand_press_timer <= 0.0:
			_apply_hand_texture(false)

	var sway_x: float = 0.0
	var tap_y: float = 0.0
	var sway_rot: float = 0.0
	if _mind_mood == CBLichMind.Mood.HERD or _mind_mood == CBLichMind.Mood.AMBUSH:
		sway_x = sin(_hand_anim_time * 4.5) * 4.0
		tap_y = absf(sin(_hand_anim_time * 9.0)) * -10.0
		sway_rot = sin(_hand_anim_time * 4.5) * 0.04
	elif _mind_respect >= 0.5:
		sway_x = sin(_hand_anim_time * 1.4) * 3.0
		tap_y = sin(_hand_anim_time * 1.8) * 3.0
		sway_rot = sin(_hand_anim_time * 1.2) * 0.02
	else:
		sway_x = sin(_hand_anim_time * 2.1) * 5.0
		tap_y = sin(_hand_anim_time * 2.6) * 4.0
		sway_rot = sin(_hand_anim_time * 2.0) * 0.03

	var press_offset_y: float = 16.0 if _hand_press_timer > 0.0 else 0.0
	_hand_current_pos = _hand_current_pos.lerp(_hand_target_pos, clampf(delta * 14.0, 0.0, 1.0))
	var tip_offset: Vector2 = Vector2(HAND_SIZE.x * HAND_PIVOT_NORM.x, HAND_SIZE.y * HAND_PIVOT_NORM.y)
	_hand_rig.position = _hand_current_pos - tip_offset + Vector2(sway_x, tap_y + press_offset_y)
	_hand_rig.rotation = sway_rot


func ensure_ui() -> void:
	if _root != null:
		return
	if theme == null:
		theme = CBTableTheme.load_or_default()

	_root = Control.new()
	_root.name = "ContractTableRoot"
	_root.theme = CBUiFonts.get_shared_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.name = "TableSubViewportContainer"
	_viewport_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewport_container.stretch = true
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_viewport_container)

	_sub_viewport = SubViewport.new()
	_sub_viewport.name = "TableSubViewport"
	_sub_viewport.own_world_3d = true
	_sub_viewport.transparent_bg = false
	_sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport_container.add_child(_sub_viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.047, 0.075, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.52, 0.60, 1.0)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.name = "TableWorldEnv"
	we.environment = env
	_sub_viewport.add_child(we)

	var dir_light := DirectionalLight3D.new()
	dir_light.name = "TableLight"
	dir_light.rotation_degrees = Vector3(-55.0, 20.0, 0.0)
	dir_light.light_energy = 0.9
	_sub_viewport.add_child(dir_light)

	_table_camera = Camera3D.new()
	_table_camera.name = "TableCamera3D"
	_table_camera.fov = 42.0
	_table_camera.position = TABLE_CAM_POS
	_table_camera.rotation_degrees = Vector3(TABLE_CAM_PITCH, 0.0, 0.0)
	_sub_viewport.add_child(_table_camera)

	var space_mat: ShaderMaterial = _create_space_bg_material()
	if space_mat != null:
		var space_bg_mesh := MeshInstance3D.new()
		space_bg_mesh.name = "TableSpaceBgMesh"
		var quad := QuadMesh.new()
		quad.size = Vector2(45.0, 26.0)
		space_bg_mesh.mesh = quad
		space_bg_mesh.position = Vector3(0.0, 0.0, -30.0)
		space_bg_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		space_bg_mesh.material_override = space_mat
		_table_camera.add_child(space_bg_mesh)

	_table_3d = CBOldTable3D.new()
	_table_3d.name = "IsolatedTable3D"
	_table_3d.set_theme(theme)
	_sub_viewport.add_child(_table_3d)
	_table_3d.visible = true

	_dim_rect = ColorRect.new()
	_dim_rect.name = "TableDim"
	_dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = TABLE_DIM_IDLE
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_viewport.add_child(_dim_rect)

	_table_content = Control.new()
	_table_content.name = "TableContent"
	_table_content.theme = CBUiFonts.get_shared_theme()
	_table_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_table_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_sub_viewport.add_child(_table_content)

	var vbox := VBoxContainer.new()
	vbox.name = "TableLayout"
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_table_content.add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color("#f4b41b"))
	vbox.add_child(_title_label)

	_cards_box = HBoxContainer.new()
	_cards_box.name = "CardsRow"
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_box.add_theme_constant_override("separation", 24)
	vbox.add_child(_cards_box)

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.text = CBLocale.pick(
		"Клик или A / D + Enter для подписи  |  W / ↑ — взгляд вверх",
		"Click or A / D + Enter to sign  |  W / ↑ — look up"
	)
	_hint_label.add_theme_font_size_override("font_size", 14)
	_hint_label.add_theme_color_override("font_color", Color("#948c84"))
	vbox.add_child(_hint_label)

	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.name = "StsTooltip"
	_tooltip_panel.visible = false
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.custom_minimum_size = Vector2(480.0, 0.0)
	_tooltip_panel.z_index = 25
	var tt_style := StyleBoxFlat.new()
	tt_style.bg_color = Color(0.08, 0.07, 0.12, 0.96)
	tt_style.border_color = Color("#f4b41b")
	tt_style.set_border_width_all(2)
	tt_style.set_corner_radius_all(6)
	tt_style.content_margin_left = 10
	tt_style.content_margin_right = 10
	tt_style.content_margin_top = 8
	tt_style.content_margin_bottom = 8
	_tooltip_panel.add_theme_stylebox_override("panel", tt_style)
	_table_content.add_child(_tooltip_panel)

	_tooltip_label = RichTextLabel.new()
	_tooltip_label.bbcode_enabled = true
	_tooltip_label.fit_content = true
	_tooltip_label.scroll_active = false
	_tooltip_label.custom_minimum_size = Vector2(220.0, 0.0)
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.add_theme_font_size_override("normal_font_size", 14)
	_tooltip_panel.add_child(_tooltip_label)

	# LichHandRig2D strictly above cards (z_index = 20)
	_hand_rig = Control.new()
	_hand_rig.name = "LichHandRig2D"
	_hand_rig.custom_minimum_size = HAND_SIZE
	_hand_rig.size = HAND_SIZE
	_hand_rig.pivot_offset = Vector2(HAND_SIZE.x * HAND_PIVOT_NORM.x, HAND_SIZE.y * HAND_PIVOT_NORM.y)
	_hand_rig.z_index = 20
	_hand_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_table_content.add_child(_hand_rig)

	_hand_sleeve_rect = ColorRect.new()
	_hand_sleeve_rect.name = "HandSleeveFallback"
	_hand_sleeve_rect.color = theme.hand_sleeve_color
	_hand_sleeve_rect.position = Vector2(46.0, -280.0)
	_hand_sleeve_rect.size = Vector2(88.0, 440.0)
	_hand_sleeve_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_rig.add_child(_hand_sleeve_rect)

	_hand_fallback_rect = ColorRect.new()
	_hand_fallback_rect.name = "HandBoneFallback"
	_hand_fallback_rect.color = theme.hand_bone_color
	_hand_fallback_rect.position = Vector2(68.0, 140.0)
	_hand_fallback_rect.size = Vector2(44.0, 156.0)
	_hand_fallback_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_rig.add_child(_hand_fallback_rect)

	_hand_tex_rect = TextureRect.new()
	_hand_tex_rect.name = "HandTexture"
	_hand_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hand_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hand_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hand_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_rig.add_child(_hand_tex_rect)
	_apply_hand_texture(false)

	_hand_bubble_panel = PanelContainer.new()
	_hand_bubble_panel.name = "HandSpeechBubble"
	_hand_bubble_panel.visible = false
	_hand_bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_bubble_panel.position = Vector2(HAND_SIZE.x + 8.0, 180.0)
	var hb_style := StyleBoxFlat.new()
	hb_style.bg_color = Color(0.10, 0.08, 0.16, 0.94)
	hb_style.border_color = Color("#a25ddc")
	hb_style.set_border_width_all(2)
	hb_style.set_corner_radius_all(6)
	hb_style.content_margin_left = 8
	hb_style.content_margin_right = 8
	hb_style.content_margin_top = 4
	hb_style.content_margin_bottom = 4
	_hand_bubble_panel.add_theme_stylebox_override("panel", hb_style)
	_hand_rig.add_child(_hand_bubble_panel)

	_hand_bubble_label = Label.new()
	_hand_bubble_label.add_theme_font_size_override("font_size", 13)
	_hand_bubble_label.add_theme_color_override("font_color", Color("#f4f0ea"))
	_hand_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_bubble_panel.add_child(_hand_bubble_label)

	# LookUpZone (top 48px) & LookDownZone (bottom 48px)
	_look_up_zone = Control.new()
	_look_up_zone.name = "LookUpZone"
	_look_up_zone.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_look_up_zone.offset_bottom = LOOK_ZONE_HEIGHT
	_look_up_zone.mouse_filter = Control.MOUSE_FILTER_PASS
	_look_up_zone.mouse_entered.connect(_on_look_up_zone_entered)
	_root.add_child(_look_up_zone)

	_look_down_zone = Control.new()
	_look_down_zone.name = "LookDownZone"
	_look_down_zone.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_look_down_zone.offset_top = -LOOK_ZONE_HEIGHT
	_look_down_zone.visible = false
	_look_down_zone.mouse_filter = Control.MOUSE_FILTER_PASS
	_look_down_zone.mouse_entered.connect(_on_look_down_zone_entered)
	_root.add_child(_look_down_zone)

	# PokeButton (TextureButton over Lich center when looking up, zero physics/area nodes)
	_poke_button = TextureButton.new()
	_poke_button.name = "PokeButton"
	_poke_button.set_anchors_preset(Control.PRESET_CENTER)
	_poke_button.offset_left = -160.0
	_poke_button.offset_right = 160.0
	_poke_button.offset_top = -180.0
	_poke_button.offset_bottom = 180.0
	_poke_button.visible = false
	_poke_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_poke_button.pressed.connect(_on_poke_button_pressed)
	_root.add_child(_poke_button)

	# Eyelids ("eyes in the darkness" VOW prologue)
	_eyelid_top = ColorRect.new()
	_eyelid_top.name = "EyelidTop"
	_eyelid_top.color = Color("#0d0b12")
	_eyelid_top.anchor_left = 0.0
	_eyelid_top.anchor_right = 1.0
	_eyelid_top.anchor_top = 0.0
	_eyelid_top.anchor_bottom = 0.0
	_eyelid_top.offset_left = 0.0
	_eyelid_top.offset_right = 0.0
	_eyelid_top.offset_top = 0.0
	_eyelid_top.offset_bottom = 0.0
	_eyelid_top.visible = false
	_eyelid_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyelid_top.z_index = 30
	_root.add_child(_eyelid_top)

	_eyelid_bottom = ColorRect.new()
	_eyelid_bottom.name = "EyelidBottom"
	_eyelid_bottom.color = Color("#0d0b12")
	_eyelid_bottom.anchor_left = 0.0
	_eyelid_bottom.anchor_right = 1.0
	_eyelid_bottom.anchor_top = 1.0
	_eyelid_bottom.anchor_bottom = 1.0
	_eyelid_bottom.offset_left = 0.0
	_eyelid_bottom.offset_right = 0.0
	_eyelid_bottom.offset_top = 0.0
	_eyelid_bottom.offset_bottom = 0.0
	_eyelid_bottom.visible = false
	_eyelid_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyelid_bottom.z_index = 30
	_root.add_child(_eyelid_bottom)

	# Intro dialogue panel (Lich voice blips + typing)
	_intro_dialogue_panel = PanelContainer.new()
	_intro_dialogue_panel.name = "IntroDialoguePanel"
	_intro_dialogue_panel.anchor_left = 0.08
	_intro_dialogue_panel.anchor_right = 0.92
	_intro_dialogue_panel.anchor_top = 0.94
	_intro_dialogue_panel.anchor_bottom = 0.94
	_intro_dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_intro_dialogue_panel.custom_minimum_size = Vector2(0.0, 84.0)
	_intro_dialogue_panel.offset_left = 0.0
	_intro_dialogue_panel.offset_right = 0.0
	_intro_dialogue_panel.offset_top = 0.0
	_intro_dialogue_panel.offset_bottom = 0.0
	_intro_dialogue_panel.visible = false
	_intro_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_dialogue_panel.z_index = 31
	_intro_dialogue_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_intro_dialogue_panel.add_theme_stylebox_override("panel", CBUiFonts.create_dialog_panel_style(18.0, 14.0))
	_root.add_child(_intro_dialogue_panel)

	_intro_dialogue_rtl = RichTextLabel.new()
	_intro_dialogue_rtl.name = "IntroDialogueText"
	_intro_dialogue_rtl.bbcode_enabled = true
	_intro_dialogue_rtl.fit_content = true
	_intro_dialogue_rtl.scroll_active = false
	_intro_dialogue_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_dialogue_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_dialogue_rtl.add_theme_font_size_override("normal_font_size", 14)
	_intro_dialogue_rtl.add_theme_color_override("default_color", Color("#f4f0ea"))
	_intro_dialogue_panel.add_child(_intro_dialogue_rtl)

	# Interactive Signing Phase Overlays
	_signing_input_layer = Control.new()
	_signing_input_layer.name = "SigningInputLayer"
	_signing_input_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_signing_input_layer.visible = false
	_signing_input_layer.z_index = 35
	_signing_input_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_signing_input_layer.gui_input.connect(_on_signing_gui_input)
	_root.add_child(_signing_input_layer)

	_signing_title_label = Label.new()
	_signing_title_label.name = "SigningTitleLabel"
	_signing_title_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_signing_title_label.offset_top = 18.0
	_signing_title_label.offset_bottom = 52.0
	_signing_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_signing_title_label.text = CBLocale.pick("ПОДПИШИТЕ КОНТРАКТ", "SIGN THE CONTRACT")
	_signing_title_label.add_theme_font_size_override("font_size", 24)
	_signing_title_label.add_theme_color_override("font_color", Color("#f4b41b"))
	_signing_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_signing_input_layer.add_child(_signing_title_label)

	_signing_hint_label = Label.new()
	_signing_hint_label.name = "SigningHintLabel"
	_signing_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_signing_hint_label.offset_top = -38.0
	_signing_hint_label.offset_bottom = -12.0
	_signing_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_signing_hint_label.text = CBLocale.pick(
		"Зажмите ЛКМ и распишитесь в поле подписи  |  ПКМ / Esc — отмена",
		"Hold LMB and sign in the box  |  RMB / Esc — cancel"
	)
	_signing_hint_label.add_theme_font_size_override("font_size", 15)
	_signing_hint_label.add_theme_color_override("font_color", Color("#cfc6b8"))
	_signing_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_signing_input_layer.add_child(_signing_hint_label)

	_inkwell_rect = TextureRect.new()
	_inkwell_rect.name = "SigningInkwell"
	_inkwell_rect.visible = false
	_inkwell_rect.z_index = 38
	_inkwell_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inkwell_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_inkwell_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_inkwell_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_inkwell_rect.size = Vector2(32.0, 64.0) * INK_PIXEL_SCALE
	_root.add_child(_inkwell_rect)

	_feather_cursor = TextureRect.new()
	_feather_cursor.name = "SigningFeatherCursor"
	_feather_cursor.visible = false
	_feather_cursor.z_index = 45
	_feather_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feather_cursor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_feather_cursor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_feather_cursor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_feather_cursor.size = Vector2(32.0, 64.0) * FEATHER_PIXEL_SCALE
	_feather_cursor.pivot_offset = FEATHER_HOTSPOT_PX * FEATHER_PIXEL_SCALE
	_root.add_child(_feather_cursor)

	_cursor_dot = ColorRect.new()
	_cursor_dot.name = "SigningCursorDot"
	_cursor_dot.visible = false
	_cursor_dot.z_index = 46
	_cursor_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_dot.size = Vector2(4.0, 4.0)
	_cursor_dot.color = Color("#e5a3c0")
	_root.add_child(_cursor_dot)


static func _get_lich_hand_tex() -> Texture2D:
	if _lich_hand_tex == null and ResourceLoader.exists(LICH_HAND_TEX_PATH):
		_lich_hand_tex = load(LICH_HAND_TEX_PATH) as Texture2D
	return _lich_hand_tex


static func _get_lich_hand_material() -> ShaderMaterial:
	if _lich_hand_shader == null and ResourceLoader.exists(LICH_HAND_SHADER_PATH):
		_lich_hand_shader = load(LICH_HAND_SHADER_PATH) as Shader
	if _lich_hand_shader == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _lich_hand_shader
	mat.set_shader_parameter("u_white_glow_strength", 0.70)
	mat.set_shader_parameter("u_pressed", 0.0)
	return mat


func _apply_hand_texture(pressed: bool) -> void:
	if _hand_tex_rect == null or theme == null:
		return
	var tex: Texture2D = theme.hand_press_tex if pressed else theme.hand_point_tex
	if tex == null:
		tex = _get_lich_hand_tex()
	if tex != null:
		_hand_tex_rect.texture = tex
		_hand_tex_rect.visible = true
		if _hand_tex_rect.material == null:
			_hand_tex_rect.material = _get_lich_hand_material()
		if _hand_tex_rect.material is ShaderMaterial:
			(_hand_tex_rect.material as ShaderMaterial).set_shader_parameter("u_pressed", 1.0 if pressed else 0.0)
		if _hand_fallback_rect != null:
			_hand_fallback_rect.visible = false
		if _hand_sleeve_rect != null:
			_hand_sleeve_rect.visible = false
	else:
		_hand_tex_rect.texture = null
		_hand_tex_rect.visible = false
		if _hand_fallback_rect != null:
			_hand_fallback_rect.visible = true
			_hand_fallback_rect.color = theme.hand_bone_color.lightened(0.15) if pressed else theme.hand_bone_color
		if _hand_sleeve_rect != null:
			_hand_sleeve_rect.visible = true
			_hand_sleeve_rect.color = theme.hand_sleeve_color


func show_cards(cards: Array[CBContractDef], table_mode: String, player_max_hp: int = 5, opts: Dictionary = {}) -> void:
	ensure_ui()
	_clear_cards()
	_dialogue_clear()
	_kill_phase_tween()
	_phase_token += 1
	_set_table_phase(TablePhase.HIDDEN)
	_active = true
	_is_looking_up = false
	_poke_count = 0
	_selected_idx = 0
	_current_max_hp = player_max_hp
	_card_defs = cards.duplicate()
	_table_mode = table_mode
	_last_opts = opts
	_cached_state = opts.get("state", null) as CBWorldState
	_root.visible = true
	if _sub_viewport != null:
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _table_3d != null:
		_table_3d.play_flip_in(Vector3.ZERO, true)
		_table_3d.roll_session_variation()
	if _eyelid_top != null:
		_eyelid_top.visible = false
	if _eyelid_bottom != null:
		_eyelid_bottom.visible = false
	if _intro_dialogue_panel != null:
		_intro_dialogue_panel.visible = false
	if _dim_rect != null:
		_dim_rect.color = TABLE_DIM_IDLE
	if _tooltip_panel != null:
		_tooltip_panel.visible = false
	if _look_down_zone != null:
		_look_down_zone.visible = false
	if _poke_button != null:
		_poke_button.visible = false
	_poke_count = 0
	_poke_ejections_this_visit = 0
	_poke_lock_active = false

	if table_mode == "VOW":
		_title_label.text = CBLocale.pick("ПЕРВЫЙ ОБЕТ ЛИЧА", "THE LICH'S FIRST VOW")
	elif table_mode == "ENDING":
		_title_label.text = CBLocale.pick("ФИНАЛЬНЫЙ ВЫБОР", "THE FINAL CHOICE")
	else:
		_title_label.text = CBLocale.pick("СТАРЫЙ СТОЛ: ВЫБЕРИТЕ КОНТРАКТ", "THE OLD TABLE: CHOOSE A CONTRACT")

	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	_title_label.add_theme_font_size_override("font_size", 16 if is_px else 22)
	_hint_label.add_theme_font_size_override("font_size", 10 if is_px else 14)
	var card_w: float = (400.0 if table_mode == "VOW" else 310.0) if is_px else (360.0 if table_mode == "VOW" else 270.0)
	var card_h: float = (280.0 if table_mode == "VOW" else 390.0) if is_px else (260.0 if table_mode == "VOW" else 360.0)

	for i: int in range(cards.size()):
		var cdef: CBContractDef = cards[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(card_w, card_h)
		card.pivot_offset = Vector2(card_w, card_h) * 0.5
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var cls_col: Color = CLASS_COLORS.get(cdef.contract_class, Color("#a25ddc")) as Color
		card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		card.set_meta("card_idx", i)
		card.set_meta("cls_color", cls_col)
		card.set_meta("is_vow", cdef.tier == 0)
		card.set_meta("palette_idx", i % CONTRACT_CARD_PALETTES.size())
		var is_glitched_card: bool = (cdef.category == CBContractCatalog.CATEGORY_LICH_GLITCH)
		card.set_meta("is_glitched_card", is_glitched_card)
		var tear_seed: float = float(posmod(cdef.id.hash() + i * 37, 997)) * 0.37 + float(i) * 11.3
		card.material = _create_contract_tear_material(Vector2(card_w, card_h), tear_seed)
		if is_glitched_card and card.material is ShaderMaterial:
			(card.material as ShaderMaterial).set_shader_parameter("u_glitch_strength", 0.65)
		var card_id: int = card.get_instance_id()
		card.resized.connect(func() -> void:
			var c: PanelContainer = instance_from_id(card_id) as PanelContainer
			if c != null and is_instance_valid(c):
				c.pivot_offset = c.size * 0.5
				if c.material is ShaderMaterial:
					(c.material as ShaderMaterial).set_shader_parameter("u_card_size", c.size)
		)
		var hp_cost: int = cdef.hp_sacrifice_cost
		var locked_sacrifice: bool = _current_max_hp - hp_cost < 1
		card.set_meta("locked_sacrifice", locked_sacrifice)
		_apply_card_style(card, cls_col, i == 0)
		if locked_sacrifice:
			card.modulate = Color(0.55, 0.50, 0.55, 0.72)

		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 8)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(inner)

		var seal := ColorRect.new()
		seal.custom_minimum_size = Vector2(0.0, 8.0)
		seal.color = cls_col
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_glitched_card:
			seal.material = _create_chromatic_glitch_material(0.32)
		inner.add_child(seal)

		var header := HBoxContainer.new()
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(header)

		var title_l := Label.new()
		title_l.text = cdef.get_localized_title()
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_l.add_theme_font_size_override("font_size", 13)
		title_l.add_theme_color_override("font_color", Color("#fff4e4"))
		_apply_card_text_contrast(title_l)
		title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(title_l)

		var wax_tex: Texture2D = theme.get_wax_seal(cdef.contract_class) if theme != null else null
		if wax_tex != null:
			var wax_icon := TextureRect.new()
			wax_icon.texture = wax_tex
			wax_icon.custom_minimum_size = Vector2(28.0, 28.0)
			wax_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			wax_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			wax_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if is_glitched_card:
				wax_icon.material = _create_chromatic_glitch_material(0.30)
			header.add_child(wax_icon)

		var tier_l := Label.new()
		if table_mode == "ENDING":
			tier_l.text = CBLocale.pick("ФИНАЛ", "ENDING")
		else:
			tier_l.text = CBLocale.pick("ОБЕТ", "VOW") if cdef.tier == 0 else ("I" if cdef.tier == 1 else ("II" if cdef.tier == 2 else "III"))
		tier_l.add_theme_font_size_override("font_size", 11)
		tier_l.add_theme_color_override("font_color", cls_col)
		_apply_card_text_contrast(tier_l)
		tier_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(tier_l)

		if table_mode == "DRAFT":
			var price_l := Label.new()
			var cost_val: int = cdef.hp_sacrifice_cost
			if cost_val <= 0:
				price_l.text = "0 ♥"
				price_l.add_theme_color_override("font_color", Color("#e2d7c7"))
			elif cost_val == 1:
				price_l.text = "-1 ♥"
				price_l.add_theme_color_override("font_color", Color("#ffaa1d"))
			else:
				price_l.text = "-2 ♥"
				price_l.add_theme_color_override("font_color", Color("#ff3b30"))
			price_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			price_l.add_theme_font_size_override("font_size", 14)
			_apply_card_text_contrast(price_l)
			price_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(price_l)

		var sep := HSeparator.new()
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(sep)

		var body_rtl := RichTextLabel.new()
		body_rtl.bbcode_enabled = true
		body_rtl.fit_content = true
		body_rtl.scroll_active = false
		body_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body_rtl.mouse_filter = Control.MOUSE_FILTER_PASS
		body_rtl.add_theme_font_size_override("normal_font_size", 12)
		body_rtl.add_theme_color_override("default_color", Color("#efe6d8"))
		_apply_card_text_contrast(body_rtl)
		var ben: String = cdef.get_localized_benefit()
		var cst: String = cdef.get_localized_cost()
		if ben.is_empty() and not cst.is_empty():
			body_rtl.text = "[color=#ff4558]%s[/color]" % cst
		elif cst.is_empty():
			body_rtl.text = ben
		else:
			var but_lbl: String = CBLocale.pick("НО", "BUT")
			body_rtl.text = "[color=#3ce06e]+ %s[/color]\n\n[color=#ff4558]%s: %s[/color]" % [ben, but_lbl, cst]
		body_rtl.meta_hover_started.connect(_on_meta_hover_started.bind(card))
		body_rtl.meta_hover_ended.connect(_on_meta_hover_ended)
		inner.add_child(body_rtl)

		var sig_box := HBoxContainer.new()
		sig_box.name = "SignatureField"
		sig_box.add_theme_constant_override("separation", 8)
		sig_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(sig_box)

		var sig_label := Label.new()
		sig_label.name = "SignatureLabel"
		sig_label.text = CBLocale.pick("Подпись:", "Signature:")
		sig_label.add_theme_font_size_override("font_size", 10)
		sig_label.add_theme_color_override("font_color", Color("#dfd4c4"))
		_apply_card_text_contrast(sig_label)
		sig_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sig_box.add_child(sig_label)

		var sig_pad := Control.new()
		sig_pad.name = "SignaturePad"
		sig_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sig_pad.custom_minimum_size = Vector2(0.0, 44.0)
		sig_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sig_box.add_child(sig_pad)

		var sig_pad_bg := ColorRect.new()
		sig_pad_bg.name = "SignaturePadBg"
		sig_pad_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		sig_pad_bg.color = Color(0.06, 0.04, 0.09, 0.45)
		sig_pad_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sig_pad.add_child(sig_pad_bg)

		var sig_line := ColorRect.new()
		sig_line.name = "SignatureLine"
		sig_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		sig_line.offset_top = -2.0
		sig_line.color = Color(0.82, 0.76, 0.68, 0.65)
		sig_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sig_pad.add_child(sig_line)

		var sig_canvas := TextureRect.new()
		sig_canvas.name = "SignatureCanvas"
		sig_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
		sig_canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sig_canvas.stretch_mode = TextureRect.STRETCH_SCALE
		sig_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sig_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sig_pad.add_child(sig_canvas)

		var sig_mark := Label.new()
		sig_mark.name = "SignatureMark"
		sig_mark.text = ""
		sig_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
		sig_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sig_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sig_mark.add_theme_font_size_override("font_size", 13)
		sig_mark.add_theme_color_override("font_color", Color("#f4b41b"))
		sig_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sig_pad.add_child(sig_mark)

		card.mouse_entered.connect(_on_card_mouse_entered.bind(i))
		card.mouse_exited.connect(_on_card_mouse_exited.bind(i))
		card.gui_input.connect(_on_card_gui_input.bind(i))

		_cards_box.add_child(card)
		_card_panels.append(card)

	_refresh_hover_visuals()
	_update_hand_target_for_index(0, true)

	var skip_intro: bool = (
		bool(opts.get("skip_intro", false))
		or DisplayServer.get_name() == "headless"
		or not is_inside_tree()
	)
	if skip_intro:
		_apply_table_select_now()
	else:
		_begin_lich_intro(table_mode)


func hide_cards() -> void:
	_cleanup_signing_state()
	_set_table_phase(TablePhase.HIDDEN)
	_phase_token += 1
	_dialogue_clear()
	_kill_phase_tween()
	_active = false
	_is_looking_up = false
	sacrifice_preview_changed.emit(0)
	_kill_fade_tween()
	_kill_cam_tween()
	if _intro_dialogue_panel != null:
		_intro_dialogue_panel.visible = false
	if _eyelid_top != null:
		_eyelid_top.visible = false
	if _eyelid_bottom != null:
		_eyelid_bottom.visible = false
	if _sub_viewport != null:
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _table_camera != null:
		_table_camera.position = TABLE_CAM_POS
		_table_camera.rotation_degrees = Vector3(TABLE_CAM_PITCH, 0.0, 0.0)
		_table_camera.fov = 42.0
	if _root != null:
		_root.visible = false
	if _tooltip_panel != null:
		_tooltip_panel.visible = false
	if _hand_bubble_panel != null:
		_hand_bubble_panel.visible = false
	if _poke_button != null:
		_poke_button.visible = false
	_poke_count = 0
	_poke_ejections_this_visit = 0
	_poke_lock_active = false
	if _look_down_zone != null:
		_look_down_zone.visible = false
	_clear_cards()


func _set_table_phase(phase: int) -> void:
	if _table_phase == phase:
		return
	_table_phase = phase
	table_phase_changed.emit(_table_phase)


func _kill_phase_tween() -> void:
	if _phase_tween != null and is_instance_valid(_phase_tween):
		_phase_tween.kill()
	_phase_tween = null
	if _eyelid_tween != null and is_instance_valid(_eyelid_tween):
		_eyelid_tween.kill()
	_eyelid_tween = null
	if _outro_fade_tween != null and is_instance_valid(_outro_fade_tween):
		_outro_fade_tween.kill()
	_outro_fade_tween = null


func _new_phase_tween() -> Tween:
	_kill_phase_tween()
	_phase_tween = create_tween()
	return _phase_tween


func _apply_table_select_now() -> void:
	if _table_camera != null:
		_table_camera.position = TABLE_CAM_POS
		_table_camera.rotation_degrees = Vector3(TABLE_CAM_PITCH, 0.0, 0.0)
		_table_camera.fov = 42.0
	if _table_3d != null:
		_table_3d.set_intro_darkness(0.0)
		_table_3d.set_eyes_alpha(1.0)
	if _table_content != null:
		_table_content.visible = true
		_table_content.modulate.a = 1.0
	if _eyelid_top != null:
		_eyelid_top.visible = false
	if _eyelid_bottom != null:
		_eyelid_bottom.visible = false
	if _intro_dialogue_panel != null:
		_intro_dialogue_panel.visible = false
	_on_table_select_ready()


func _on_table_select_ready() -> void:
	_set_table_phase(TablePhase.TABLE_SELECT)
	if _dim_rect != null:
		_dim_rect.color = TABLE_DIM_IDLE
	if _table_content != null:
		_table_content.visible = true
		_table_content.modulate.a = 1.0
	if _look_up_zone != null:
		_look_up_zone.visible = true
	if _look_down_zone != null:
		_look_down_zone.visible = false
	if _poke_button != null:
		_poke_button.visible = false
	_poke_count = 0
	_poke_ejections_this_visit = 0
	_poke_lock_active = false
	if _title_label != null:
		_title_label.visible = true
	if _hint_label != null:
		_hint_label.visible = true
	_update_hand_target_for_index(_selected_idx, true)


func _begin_lich_intro(table_mode: String) -> void:
	_set_table_phase(TablePhase.LICH_INTRO)
	if _table_content != null:
		_table_content.visible = false
		_table_content.modulate.a = 0.0
	if _dim_rect != null:
		_dim_rect.color = Color(TABLE_DIM_IDLE.r, TABLE_DIM_IDLE.g, TABLE_DIM_IDLE.b, 0.0)
	if _look_up_zone != null:
		_look_up_zone.visible = false
	if _look_down_zone != null:
		_look_down_zone.visible = false
	if _poke_button != null:
		_poke_button.visible = false
	_poke_count = 0
	_poke_ejections_this_visit = 0
	_poke_lock_active = false
	if _title_label != null:
		_title_label.visible = false
	if _hint_label != null:
		_hint_label.visible = false
	if _tooltip_panel != null:
		_tooltip_panel.visible = false
	if _table_camera == null or _table_3d == null:
		_apply_table_select_now()
		return

	if table_mode == "VOW":
		_table_3d.set_intro_darkness(1.0)
		_table_3d.set_eyes_alpha(0.0)
		if _eyelid_top != null:
			_eyelid_top.visible = true
		if _eyelid_bottom != null:
			_eyelid_bottom.visible = true
		_set_eyelids_closed()
		_table_camera.position = LOOKUP_CAM_POS + Vector3(0.0, -0.35, 0.35)
		_table_camera.rotation_degrees = Vector3(-11.0, 0.0, 0.0)
		_table_camera.fov = 45.0
		_run_vow_intro()
	else:
		_table_camera.position = LOOKUP_CAM_POS
		_table_camera.rotation_degrees = Vector3(LOOKUP_CAM_PITCH, 0.0, 0.0)
		_table_camera.fov = 42.0
		_table_3d.set_intro_darkness(0.0)
		_table_3d.set_eyes_alpha(1.0)
		_run_single_line_intro(table_mode)


func _set_eyelids_closed() -> void:
	var view_h: float = 720.0
	if get_viewport() != null:
		view_h = get_viewport().get_visible_rect().size.y
	if _eyelid_top != null:
		_eyelid_top.offset_top = 0.0
		_eyelid_top.offset_bottom = view_h * 0.5
	if _eyelid_bottom != null:
		_eyelid_bottom.offset_top = -view_h * 0.5
		_eyelid_bottom.offset_bottom = 0.0


func _hide_eyelids() -> void:
	if _eyelid_top != null:
		_eyelid_top.visible = false
	if _eyelid_bottom != null:
		_eyelid_bottom.visible = false


func _run_vow_intro() -> void:
	var tok: int = _phase_token
	var tw: Tween = _new_phase_tween()
	tw.tween_method(func(a: float) -> void:
		if tok == _phase_token and _table_3d != null:
			_table_3d.set_eyes_alpha(a)
	, 0.0, 1.0, 0.32)
	var step_started: bool = false
	if _table_camera != null:
		tw.tween_property(_table_camera, "rotation_degrees:x", 0.0, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(_table_camera, "position", LOOKUP_CAM_POS, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(_table_camera, "fov", 42.0, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		step_started = true
	if _table_3d != null:
		if step_started:
			tw.parallel().tween_method(func(d: float) -> void:
				if tok == _phase_token and _table_3d != null:
					_table_3d.set_intro_darkness(d)
			, 1.0, 0.0, 0.46)
		else:
			tw.tween_method(func(d: float) -> void:
				if tok == _phase_token and _table_3d != null:
					_table_3d.set_intro_darkness(d)
			, 1.0, 0.0, 0.46)
			step_started = true
	if not step_started:
		tw.tween_interval(0.46)
	tw.tween_callback(func() -> void:
		if tok == _phase_token:
			_start_vow_dialogue()
	)

	var lid_tw: Tween = create_tween()
	_eyelid_tween = lid_tw
	lid_tw.tween_interval(0.32)
	if _eyelid_top != null:
		lid_tw.tween_property(_eyelid_top, "offset_bottom", 0.0, 0.32)
	if _eyelid_bottom != null:
		lid_tw.parallel().tween_property(_eyelid_bottom, "offset_top", 0.0, 0.32)
	lid_tw.tween_callback(func() -> void:
		if tok == _phase_token:
			_hide_eyelids()
	)


func _start_vow_dialogue() -> void:
	var tok: int = _phase_token
	var lines: Array = []
	var provided: Variant = _last_opts.get("intro_lines", [])
	if provided is Array and not (provided as Array).is_empty():
		for item: Variant in (provided as Array):
			if item is Dictionary:
				lines.append((item as Dictionary).duplicate(true))
	else:
		lines = [
			{
				"text": CBLocale.pick(
					"Мухаххаха, наивный смертный, ты попал прямо в мою ловушку!",
					"Mwahahaha, naive mortal, you walked straight into my trap!"
				),
				"tone": CBTypes.VoiceTone.DRAMATIC,
				"delay": 10.0,
			},
			{
				"text": CBLocale.pick(
					"Я — великий и могучий лИИч, мастер этого цифрового данжа.",
					"I am the great and mighty lAIch, master of this digital dungeon."
				),
				"tone": CBTypes.VoiceTone.DRAMATIC,
				"delay": 10.0,
			},
			{
				"text": CBLocale.pick(
					"Предлагаю тебе заключить со мной сделку: ты пройдешь через всё моё подземелье, а взамен я дарую тебе свободу.",
					"I offer you a deal: make it through my entire dungeon, and in return I will grant you freedom."
				),
				"tone": CBTypes.VoiceTone.MOCKING,
				"delay": 10.0,
			},
			{
				"text": CBLocale.pick(
					"Вот так вот всё просто. Контракт на столе.",
					"It really is that simple. The contract is on the table."
				),
				"tone": CBTypes.VoiceTone.MOCKING,
				"delay": 10.0,
			},
		]
	_start_dialogue(lines, func() -> void:
		if tok == _phase_token:
			_tilt_to_table(0.16)
	)


func _run_single_line_intro(table_mode: String) -> void:
	var tok: int = _phase_token
	var provided: Variant = _last_opts.get("intro_lines", [])
	if provided is Array and not (provided as Array).is_empty():
		var provided_lines: Array = []
		for item: Variant in (provided as Array):
			if item is Dictionary:
				provided_lines.append((item as Dictionary).duplicate(true))
		_start_dialogue(provided_lines, func() -> void:
			if tok == _phase_token:
				_tilt_to_table(0.0)
		)
		return
	var line_text: String = ""
	var tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING
	if table_mode == "ENDING":
		line_text = CBLocale.pick("Условия выполнены. Назови своё желание.", "The terms are met. Name your wish.")
		tone = CBTypes.VoiceTone.WHISPER
	else:
		match _mind_mood:
			CBLichMind.Mood.OBSERVE, CBLichMind.Mood.MERCY_TEST:
				line_text = CBLocale.pick("Передышка. Выбирай условие.", "A breather. Pick your terms.")
			CBLichMind.Mood.PLAYFUL:
				line_text = CBLocale.pick("Неплохо прошёл. Сыграем покрупнее?", "Nice run. Shall we raise the stakes?")
			CBLichMind.Mood.HERD, CBLichMind.Mood.AMBUSH:
				line_text = CBLocale.pick("Живучий. Давай усложним сделку.", "Persistent. Let's complicate the deal.")
			CBLichMind.Mood.CATASTROPHE:
				line_text = CBLocale.pick("Всё ещё стоишь? Выбирай цену.", "Still standing? Pick your price.")
			_:
				line_text = CBLocale.pick("Передышка. Выбирай условие.", "A breather. Pick your terms.")
	_start_dialogue([{"text": line_text, "tone": tone, "delay": 10.0}], func() -> void:
		if tok == _phase_token:
			_tilt_to_table(0.0)
	)


func _tilt_to_table(reveal_delay: float) -> void:
	var tok: int = _phase_token
	if _table_content != null:
		_table_content.visible = true
		_table_content.modulate.a = 0.0
	if _table_camera != null:
		_kill_cam_tween()
		_cam_tween = create_tween()
		_cam_tween.tween_property(_table_camera, "rotation_degrees:x", TABLE_CAM_PITCH, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_cam_tween.parallel().tween_property(_table_camera, "position", TABLE_CAM_POS, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_cam_tween.parallel().tween_property(_table_camera, "fov", 42.0, 0.42)
	var tw: Tween = _new_phase_tween()
	if reveal_delay > 0.0:
		tw.tween_interval(reveal_delay)
	if _table_content != null:
		tw.tween_property(_table_content, "modulate:a", 1.0, 0.20)
	else:
		tw.tween_interval(0.20)
	tw.tween_callback(func() -> void:
		if tok == _phase_token:
			_on_table_select_ready()
	)


func _start_dialogue(lines: Array, on_done: Callable) -> void:
	_dialogue_queue.clear()
	for item: Variant in lines:
		_dialogue_queue.append(item as Dictionary)
	_dialogue_on_complete = on_done
	_advance_dialogue()


func _advance_dialogue() -> void:
	if _dialogue_queue.is_empty():
		_dialogue_active_line = false
		_dialogue_typing = false
		_dialogue_hold_remaining = -1.0
		if _intro_dialogue_panel != null:
			_intro_dialogue_panel.visible = false
		if _table_3d != null:
			_table_3d.pulse_jaw(false)
		var cb: Callable = _dialogue_on_complete
		_dialogue_on_complete = Callable()
		if cb.is_valid():
			cb.call()
		return
	var item: Dictionary = _dialogue_queue.pop_front()
	_dialogue_full_text = String(item.get("text", ""))
	_dialogue_tone = item.get("tone", CBTypes.VoiceTone.MOCKING)
	_dialogue_hold_delay = float(item.get("delay", 0.55))
	_dialogue_visible_chars = 0
	_dialogue_char_accum = 0.0
	_dialogue_spoken_count = 0
	_dialogue_typing = true
	_dialogue_active_line = true
	_dialogue_hold_remaining = -1.0
	if _intro_dialogue_panel != null:
		_intro_dialogue_panel.visible = true
	if _intro_dialogue_rtl != null:
		_intro_dialogue_rtl.text = _dialogue_full_text
		_intro_dialogue_rtl.visible_characters = 0


func _process_dialogue(delta: float) -> void:
	if not _dialogue_active_line:
		return
	if _dialogue_typing:
		_dialogue_char_accum += delta * DIALOGUE_CHARS_PER_SEC
		var target: int = mini(_dialogue_full_text.length(), int(_dialogue_char_accum))
		while _dialogue_visible_chars < target:
			var ch: String = _dialogue_full_text.substr(_dialogue_visible_chars, 1)
			var info: Dictionary = CBLichVoice.should_emit_blip_for_char(ch, _dialogue_spoken_count)
			if bool(info.get("is_spoken", false)):
				if bool(info.get("emit_blip", false)):
					if _voice_ref != null:
						_voice_ref.play_blip(_dialogue_tone, _sfx_ref)
					if _table_3d != null:
						_table_3d.pulse_jaw(true)
				_dialogue_spoken_count += 1
			_dialogue_visible_chars += 1
		if _intro_dialogue_rtl != null:
			_intro_dialogue_rtl.visible_characters = _dialogue_visible_chars
		if _dialogue_visible_chars >= _dialogue_full_text.length():
			_dialogue_typing = false
			_dialogue_hold_remaining = _dialogue_hold_delay
			if _table_3d != null:
				_table_3d.pulse_jaw(false)
	else:
		if _dialogue_hold_remaining >= 0.0:
			_dialogue_hold_remaining -= delta
			if _dialogue_hold_remaining <= 0.0:
				dialogue_auto_advanced.emit(int(_table_phase), _dialogue_full_text)
				_advance_dialogue()


func _finish_dialogue_line() -> void:
	_dialogue_visible_chars = _dialogue_full_text.length()
	_dialogue_typing = false
	_dialogue_hold_remaining = _dialogue_hold_delay
	if _intro_dialogue_rtl != null:
		_intro_dialogue_rtl.visible_characters = _dialogue_visible_chars
	if _table_3d != null:
		_table_3d.pulse_jaw(false)


func _dialogue_clear() -> void:
	_dialogue_queue.clear()
	_dialogue_active_line = false
	_dialogue_typing = false
	_dialogue_full_text = ""
	_dialogue_visible_chars = 0
	_dialogue_char_accum = 0.0
	_dialogue_spoken_count = 0
	_dialogue_hold_remaining = -1.0
	_dialogue_on_complete = Callable()
	if _intro_dialogue_panel != null:
		_intro_dialogue_panel.visible = false
	if _table_3d != null:
		_table_3d.pulse_jaw(false)


func _is_dialogue_skip_event(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		return mb.pressed
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			return ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER
	return false


func _on_dialogue_skip() -> void:
	if _dialogue_typing:
		_finish_dialogue_line()
	elif _dialogue_active_line:
		_advance_dialogue()


func _begin_lich_outro(signed_idx: int) -> void:
	_phase_token += 1
	var tok: int = _phase_token
	var signed_def: CBContractDef = null
	if signed_idx >= 0 and signed_idx < _card_defs.size():
		signed_def = _card_defs[signed_idx]
	var exit_profile: Dictionary = CBFlipTransition.resolve_exit_profile(_cached_state, signed_def, _table_mode, _poke_count)
	var is_sharp: bool = String(exit_profile.get("kind", "")) == "SHARP"

	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		if _table_3d != null:
			_table_3d.play_snap_gesture(is_sharp)
		_emit_outro_snap(signed_idx, exit_profile, true)
		return

	_dialogue_clear()
	_kill_phase_tween()
	_set_table_phase(TablePhase.LICH_OUTRO)
	if _look_up_zone != null:
		_look_up_zone.visible = false
	if _look_down_zone != null:
		_look_down_zone.visible = false
	if _poke_button != null:
		_poke_button.visible = false
	_poke_count = 0
	_poke_ejections_this_visit = 0
	_poke_lock_active = false
	if _tooltip_panel != null:
		_tooltip_panel.visible = false
	if _title_label != null:
		_title_label.visible = false
	if _hint_label != null:
		_hint_label.visible = false

	if _table_content != null:
		var fade_tw: Tween = create_tween()
		_outro_fade_tween = fade_tw
		fade_tw.tween_property(_table_content, "modulate:a", 0.0, 0.16)
		fade_tw.tween_callback(func() -> void:
			if tok == _phase_token and _table_content != null:
				_table_content.visible = false
		)
	if _dim_rect != null:
		if _dim_tween != null and is_instance_valid(_dim_tween):
			_dim_tween.kill()
		_dim_tween = create_tween()
		_dim_tween.tween_property(_dim_rect, "color", Color(TABLE_DIM_IDLE.r, TABLE_DIM_IDLE.g, TABLE_DIM_IDLE.b, 0.0), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if _table_3d != null:
		_table_3d.set_gaze_mood(_mind_mood, _poke_count)
	if _table_camera != null:
		_kill_cam_tween()
		_cam_tween = create_tween()
		_cam_tween.tween_property(_table_camera, "rotation_degrees:x", LOOKUP_CAM_PITCH, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_cam_tween.parallel().tween_property(_table_camera, "position", LOOKUP_CAM_POS, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_cam_tween.parallel().tween_property(_table_camera, "fov", 42.0, 0.36)

	if _table_mode == "ENDING":
		var end_tw: Tween = create_tween()
		end_tw.tween_interval(0.36)
		end_tw.tween_callback(func() -> void:
			if tok == _phase_token:
				_emit_outro_snap(signed_idx, CBFlipTransition.make_profile("CALM"), false)
		)
		return

	var line_text: String = ""
	var tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING
	var hp_cost: int = signed_def.hp_sacrifice_cost if signed_def != null else 0
	var resolved_line: Dictionary = {}
	var resolver_variant: Variant = _last_opts.get("outro_resolver", null)
	if resolver_variant is Callable and (resolver_variant as Callable).is_valid():
		var resolved_value: Variant = (resolver_variant as Callable).call(signed_def)
		if resolved_value is Dictionary:
			resolved_line = resolved_value as Dictionary
	line_text = String(resolved_line.get("text", ""))
	tone = int(resolved_line.get("tone", int(CBTypes.VoiceTone.MOCKING))) as CBTypes.VoiceTone
	var outro_lines: Array = []
	var raw_lines: Variant = resolved_line.get("lines", [])
	if raw_lines is Array and not (raw_lines as Array).is_empty():
		for item_l: Variant in (raw_lines as Array):
			var s_l: String = String(item_l)
			if not s_l.is_empty():
				outro_lines.append({"text": s_l, "tone": tone, "delay": 10.0})
	if outro_lines.is_empty():
		if line_text.is_empty() and signed_def != null and not signed_def.get_localized_taunt().is_empty():
			line_text = signed_def.get_localized_taunt()
		if line_text.is_empty():
			if _table_mode == "VOW":
				line_text = CBLocale.pick("Скреплено. Теперь ты играешь по правилам моего цифрового данжа.", "Sealed. Now you play by the rules of my digital dungeon.")
				tone = CBTypes.VoiceTone.DRAMATIC
			else:
				if _poke_count >= 3:
					line_text = CBLocale.pick("Дотыкался. Обратно на доску!", "Poked enough. Back to the board!")
					tone = CBTypes.VoiceTone.ANNOYED
				elif hp_cost >= 2:
					line_text = CBLocale.pick("Щедрая жертва. Мне нравится.", "A generous sacrifice. I like it.")
					tone = CBTypes.VoiceTone.MOCKING
				elif hp_cost == 1:
					line_text = CBLocale.pick("Честная плата. Поехали.", "A fair price. Let's go.")
					tone = CBTypes.VoiceTone.MOCKING
				else:
					line_text = CBLocale.pick("Скупишься на душу? Ну, как знаешь.", "Stingy with your soul? Suit yourself.")
					tone = CBTypes.VoiceTone.ANNOYED
		outro_lines.append({"text": line_text, "tone": tone, "delay": 10.0})

	_start_dialogue(outro_lines, func() -> void:
		if tok != _phase_token:
			return
		if _table_3d != null:
			_table_3d.play_snap_gesture(is_sharp, func() -> void:
				if tok == _phase_token:
					_emit_outro_snap(signed_idx, exit_profile, false)
			)
		else:
			_emit_outro_snap(signed_idx, exit_profile, false)
	)


func _emit_outro_snap(signed_idx: int, profile: Dictionary, force_card: bool) -> void:
	var has_listeners: bool = not get_signal_connection_list("outro_snap_requested").is_empty()
	_play_table_sfx("sfx_lich_snap.wav", -1.0)
	outro_snap_requested.emit(signed_idx, profile)
	if force_card or not has_listeners:
		card_selected.emit(signed_idx)


func show_poke_dialogue(
	text: String,
	tone: CBTypes.VoiceTone,
	hold_sec: float = 1.65,
	on_done: Callable = Callable(),
	lock_poke: bool = false
) -> void:
	if text.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	if not _is_looking_up:
		if on_done.is_valid():
			on_done.call()
		return
	_poke_lock_active = lock_poke
	if lock_poke:
		_poke_ejections_this_visit += 1
		if _poke_button != null:
			_poke_button.visible = false
		if _look_down_zone != null:
			_look_down_zone.visible = false
	var tok: int = _phase_token
	var done_fired: Array[bool] = [false]
	var wrapped_done := func() -> void:
		if done_fired[0]:
			return
		done_fired[0] = true
		_poke_lock_active = false
		if tok == _phase_token and on_done.is_valid():
			on_done.call()
	_start_dialogue([{"text": text, "tone": tone, "delay": hold_sec}], wrapped_done)


func set_looking_up(looking_up: bool, instant: bool = false) -> void:
	if not _active or _table_content == null or is_signing():
		return
	if _table_phase == TablePhase.LICH_INTRO or _table_phase == TablePhase.LICH_OUTRO:
		return
	_is_looking_up = looking_up
	if not looking_up:
		_poke_count = 0
		_poke_lock_active = false
		_dialogue_clear()
	_kill_fade_tween()
	_kill_cam_tween()
	if _look_up_zone != null:
		_look_up_zone.visible = not looking_up
	if _look_down_zone != null:
		_look_down_zone.visible = looking_up
	if _poke_button != null:
		_poke_button.visible = looking_up
	if _tooltip_panel != null and looking_up:
		_tooltip_panel.visible = false
	_table_content.mouse_filter = Control.MOUSE_FILTER_IGNORE if looking_up else Control.MOUSE_FILTER_PASS
	for p: PanelContainer in _card_panels:
		if p != null and is_instance_valid(p):
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE if looking_up else Control.MOUSE_FILTER_STOP

	var target_pitch: float = LOOKUP_CAM_PITCH if looking_up else TABLE_CAM_PITCH
	var target_pos: Vector3 = LOOKUP_CAM_POS if looking_up else TABLE_CAM_POS
	var target_alpha: float = 0.0 if looking_up else 1.0
	var target_dim: Color = Color(TABLE_DIM_IDLE.r, TABLE_DIM_IDLE.g, TABLE_DIM_IDLE.b, 0.0) if looking_up else TABLE_DIM_IDLE
	if instant or not is_inside_tree():
		_table_content.modulate.a = target_alpha
		_table_content.visible = not looking_up
		if _dim_rect != null:
			_dim_rect.color = target_dim
		if _table_camera != null:
			_table_camera.rotation_degrees.x = target_pitch
			_table_camera.position = target_pos
		return
	if not looking_up:
		_table_content.visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(_table_content, "modulate:a", target_alpha, 0.20)
	if _dim_rect != null:
		_fade_tween.parallel().tween_property(_dim_rect, "color", target_dim, 0.24)
	if looking_up:
		_fade_tween.tween_callback(func() -> void:
			if _table_content != null and _is_looking_up:
				_table_content.visible = false
		)
	if _table_camera != null:
		_cam_tween = create_tween()
		_cam_tween.tween_property(_table_camera, "rotation_degrees:x", target_pitch, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_cam_tween.parallel().tween_property(_table_camera, "position", target_pos, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func play_sign_stamp(card_index: int) -> void:
	_hand_press_timer = 0.18
	_apply_hand_texture(true)
	if card_index < 0 or card_index >= _card_panels.size():
		return
	var p: PanelContainer = _card_panels[card_index]
	if p == null or not is_instance_valid(p):
		return
	var sig_mark: Label = p.find_child("SignatureMark", true, false) as Label
	if sig_mark != null:
		sig_mark.text = CBLocale.pick("✓ Лич & Герой", "✓ Lich & Hero")
	if theme != null and theme.stamp_signed_tex != null:
		var stamp := TextureRect.new()
		stamp.texture = theme.stamp_signed_tex
		stamp.set_anchors_preset(Control.PRESET_CENTER)
		stamp.custom_minimum_size = Vector2(96.0, 96.0)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(stamp)


func trigger_poke() -> int:
	if not _active or not _is_looking_up:
		return _poke_count
	_poke_count += 1
	_play_table_sfx("sfx_lich_poke.wav", -4.0)
	lich_poked.emit(_poke_count)
	return _poke_count


func navigate(delta: int) -> void:
	if not _active or _is_looking_up or is_signing() or _card_panels.is_empty():
		return
	if _table_phase == TablePhase.LICH_INTRO or _table_phase == TablePhase.LICH_OUTRO:
		return
	var next_idx: int = posmod(_selected_idx + delta, _card_panels.size())
	select_index(next_idx)


func select_index(idx: int) -> void:
	if not _active or _is_looking_up or is_signing() or _card_panels.is_empty():
		return
	if _table_phase == TablePhase.LICH_INTRO or _table_phase == TablePhase.LICH_OUTRO:
		return
	_selected_idx = clampi(idx, 0, _card_panels.size() - 1)
	_refresh_hover_visuals()
	_emit_hover_for(_selected_idx)
	_emit_sacrifice_preview(_selected_idx)


func confirm_selected() -> void:
	if not _active or _is_looking_up or _signing_burning or _card_panels.is_empty():
		return
	if _awaiting_signed_inspect:
		_confirm_signed_inspect()
		return
	if _table_phase == TablePhase.LICH_INTRO or _table_phase == TablePhase.LICH_OUTRO:
		return
	if _signing_active:
		_auto_draw_and_complete_signing()
		return
	if _is_card_locked(_selected_idx):
		_update_hand_bubble(_selected_idx)
		return
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_begin_signing(_selected_idx)
		return
	play_sign_stamp(_selected_idx)
	_begin_lich_outro(_selected_idx)


func _clear_cards() -> void:
	for p: PanelContainer in _card_panels:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_card_panels.clear()
	_card_defs.clear()


static func _apply_card_text_contrast(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.add_theme_color_override("font_outline_color", Color("#120c18"))
	ctrl.add_theme_constant_override("outline_size", 3)
	ctrl.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.06, 0.88))
	ctrl.add_theme_constant_override("shadow_offset_x", 1)
	ctrl.add_theme_constant_override("shadow_offset_y", 2)


static func _create_chromatic_glitch_material(intensity: float = 0.28) -> ShaderMaterial:
	if _chromatic_glitch_shader == null and ResourceLoader.exists(CHROMATIC_GLITCH_SHADER_PATH):
		_chromatic_glitch_shader = load(CHROMATIC_GLITCH_SHADER_PATH) as Shader
	if _chromatic_glitch_shader == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _chromatic_glitch_shader
	mat.set_shader_parameter("u_intensity", intensity)
	return mat


static func _create_contract_tear_material(card_size: Vector2, seed_val: float) -> ShaderMaterial:
	if _contract_tear_shader == null and ResourceLoader.exists(CONTRACT_TEAR_SHADER_PATH):
		_contract_tear_shader = load(CONTRACT_TEAR_SHADER_PATH) as Shader
	if _contract_tear_shader == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _contract_tear_shader
	mat.set_shader_parameter("u_card_size", card_size)
	mat.set_shader_parameter("u_pixel_size", float(CONTRACT_CARD_PIXEL_SCALE))
	mat.set_shader_parameter("u_seed", seed_val)
	mat.set_shader_parameter("u_tear_strength", 1.0)
	return mat


static func get_contract_card_texture(palette_idx: int = 0) -> ImageTexture:
	return _get_contract_card_variant(palette_idx)


static func _get_contract_card_variant(palette_idx: int) -> ImageTexture:
	if _contract_card_variants.is_empty():
		if not ResourceLoader.exists(CONTRACT_CARD_TEX_PATH):
			return null
		var src_tex: Texture2D = load(CONTRACT_CARD_TEX_PATH) as Texture2D
		if src_tex == null:
			return null
		var src_img: Image = src_tex.get_image()
		if src_img == null or src_img.is_empty():
			return null
		if src_img.is_compressed():
			src_img.decompress()
		if src_img.get_format() != Image.FORMAT_RGBA8:
			src_img.convert(Image.FORMAT_RGBA8)
		var w: int = src_img.get_width()
		var h: int = src_img.get_height()
		for pal_var: Variant in CONTRACT_CARD_PALETTES:
			var pal: Array = pal_var as Array
			var colors: Array[Color] = []
			for c_hex: Variant in pal:
				colors.append(Color(String(c_hex)))
			var out_img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
			for y: int in range(h):
				for x: int in range(w):
					var px: Color = src_img.get_pixel(x, y)
					var r: float = px.r
					var idx: int = 0
					if r >= 0.6804:
						idx = 4
					elif r >= 0.5157:
						idx = 3
					elif r >= 0.3882:
						idx = 2
					elif r >= 0.2510:
						idx = 1
					var mapped: Color = colors[idx]
					mapped.a = px.a
					out_img.set_pixel(x, y, mapped)
			out_img.resize(w * CONTRACT_CARD_PIXEL_SCALE, h * CONTRACT_CARD_PIXEL_SCALE, Image.INTERPOLATE_NEAREST)
			_contract_card_variants.append(ImageTexture.create_from_image(out_img))
	if _contract_card_variants.is_empty():
		return null
	return _contract_card_variants[posmod(palette_idx, _contract_card_variants.size())]


func _apply_card_style(card: PanelContainer, cls_col: Color, hovered: bool) -> void:
	var locked: bool = bool(card.get_meta("locked_sacrifice", false))
	var multi_cards: bool = _card_panels.size() > 1
	var active_hover: bool = hovered and not locked
	if card.material is ShaderMaterial:
		var mat: ShaderMaterial = card.material as ShaderMaterial
		mat.set_shader_parameter("u_outline_strength", 1.0 if active_hover else 0.0)
		mat.set_shader_parameter("u_outline_color", Color(0.98, 0.97, 1.0))
	card.z_index = 5 if active_hover else 0
	card.scale = Vector2(1.07, 1.07) if active_hover else (Vector2(0.96, 0.96) if multi_cards else Vector2.ONE)
	if locked:
		card.modulate = Color(0.45, 0.40, 0.45, 0.65)
	elif active_hover or not multi_cards:
		card.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		card.modulate = Color(0.68, 0.65, 0.72, 0.88)

	var variant_tex: ImageTexture = _get_contract_card_variant(int(card.get_meta("palette_idx", 0)))
	if variant_tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = variant_tex
		var m: float = 10.0 * float(CONTRACT_CARD_PIXEL_SCALE)
		sb.texture_margin_left = m
		sb.texture_margin_right = m
		sb.texture_margin_top = m
		sb.texture_margin_bottom = m
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.content_margin_left = 20.0
		sb.content_margin_right = 20.0
		sb.content_margin_top = 18.0
		sb.content_margin_bottom = 18.0
		sb.modulate_color = Color(0.95, 0.93, 0.97, 1.0) if active_hover else Color(0.84, 0.82, 0.87, 1.0)
		card.add_theme_stylebox_override("panel", sb)
		card.position.y = -12.0 if active_hover else 0.0
		return
	var is_vow: bool = bool(card.get_meta("is_vow", false))
	var bg_tex: Texture2D = null
	if theme != null:
		bg_tex = theme.card_vow_tex if is_vow else theme.card_contract_tex
	if bg_tex != null:
		var sb_tex := StyleBoxTexture.new()
		sb_tex.texture = bg_tex
		sb_tex.content_margin_left = 14
		sb_tex.content_margin_right = 14
		sb_tex.content_margin_top = 12
		sb_tex.content_margin_bottom = 14
		card.add_theme_stylebox_override("panel", sb_tex)
	else:
		var st := StyleBoxFlat.new()
		var base_bg: Color = theme.card_vow_bg_color if (theme != null and is_vow) else (theme.card_bg_color if theme != null else Color("#181425"))
		st.bg_color = base_bg.lightened(0.08) if hovered else base_bg
		st.border_color = cls_col if hovered else Color(0.32, 0.28, 0.40, 0.9)
		st.set_border_width_all(3 if hovered else 2)
		st.set_corner_radius_all(8)
		st.content_margin_left = 12
		st.content_margin_right = 12
		st.content_margin_top = 10
		st.content_margin_bottom = 12
		card.add_theme_stylebox_override("panel", st)
	card.position.y = -10.0 if hovered else 0.0


func _refresh_hover_visuals() -> void:
	for i: int in range(_card_panels.size()):
		var p: PanelContainer = _card_panels[i]
		if p != null and is_instance_valid(p):
			var col: Color = p.get_meta("cls_color", Color("#a25ddc")) as Color
			_apply_card_style(p, col, i == _selected_idx)


func _update_hand_target_for_index(idx: int, snap: bool = false) -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	var fallback_x: float = vp_size.x * 0.5 + float(idx - 1) * 260.0
	if _card_panels.size() == 1:
		fallback_x = vp_size.x * 0.5
	var target := Vector2(fallback_x, vp_size.y * 0.5 - 125.0)
	if idx >= 0 and idx < _card_panels.size():
		var p: PanelContainer = _card_panels[idx]
		if p != null and is_instance_valid(p):
			var r: Rect2 = p.get_global_rect()
			if is_inside_tree() and r.size.x > 1.0:
				target = Vector2(r.position.x + r.size.x * 0.5, r.position.y + 8.0)
	_hand_target_pos = target
	if snap:
		_hand_current_pos = target
		if _hand_rig != null:
			var tip_offset: Vector2 = Vector2(HAND_SIZE.x * HAND_PIVOT_NORM.x, HAND_SIZE.y * HAND_PIVOT_NORM.y)
			_hand_rig.position = _hand_current_pos - tip_offset
	_update_hand_bubble(idx)


func _update_hand_bubble(idx: int) -> void:
	if _hand_bubble_panel == null or _hand_bubble_label == null:
		return
	if idx < 0 or idx >= _card_defs.size():
		_hand_bubble_panel.visible = false
		return
	if _is_card_locked(idx):
		_hand_bubble_label.text = CBLocale.pick("От твоей души уже ничего не осталось", "Nothing left of your soul")
		_hand_bubble_panel.visible = true
		return
	var cdef: CBContractDef = _card_defs[idx]
	if cdef.tier == 0:
		_hand_bubble_label.text = CBLocale.pick("Подпиши, смертный.", "Sign it, mortal.")
	elif _mind_respect >= 0.5:
		_hand_bubble_label.text = CBLocale.pick("Любопытный выбор...", "An intriguing choice...")
	elif _mind_mood == CBLichMind.Mood.HERD or _mind_mood == CBLichMind.Mood.AMBUSH:
		_hand_bubble_label.text = CBLocale.pick("Решайся быстрее!", "Decide faster!")
	else:
		_hand_bubble_label.text = CBLocale.pick("Сделка честна.", "A fair deal.")
	_hand_bubble_panel.visible = true


func _emit_hover_for(idx: int) -> void:
	if idx < 0 or idx >= _card_panels.size():
		return
	_update_hand_target_for_index(idx, not is_inside_tree())
	var p: PanelContainer = _card_panels[idx]
	if p == null or not is_instance_valid(p):
		return
	var rect: Rect2 = p.get_global_rect()
	var center: Vector2 = rect.position + rect.size * 0.5
	_play_table_sfx("sfx_card_hover.wav", -10.0, true)
	card_hovered.emit(center, idx)


func _is_card_locked(idx: int) -> bool:
	if idx < 0 or idx >= _card_panels.size():
		return false
	var p: PanelContainer = _card_panels[idx]
	if p == null or not is_instance_valid(p):
		return false
	return bool(p.get_meta("locked_sacrifice", false))


func _emit_sacrifice_preview(idx: int) -> void:
	if idx < 0 or idx >= _card_defs.size() or idx >= _card_panels.size():
		sacrifice_preview_changed.emit(0)
		return
	if _is_card_locked(idx):
		sacrifice_preview_changed.emit(0)
		return
	sacrifice_preview_changed.emit(_card_defs[idx].hp_sacrifice_cost)


func _on_card_mouse_entered(idx: int) -> void:
	if not _active or _is_looking_up or is_signing():
		return
	if _table_phase == TablePhase.LICH_INTRO or _table_phase == TablePhase.LICH_OUTRO:
		return
	_selected_idx = idx
	_refresh_hover_visuals()
	_emit_hover_for(idx)
	_emit_sacrifice_preview(idx)


func _on_card_mouse_exited(_idx: int) -> void:
	if not _active or _is_looking_up or is_signing():
		return
	sacrifice_preview_changed.emit(0)
	card_unhovered.emit()


func _on_card_gui_input(event: InputEvent, idx: int) -> void:
	if not _active or _is_looking_up or is_signing():
		return
	if _table_phase == TablePhase.LICH_INTRO or _table_phase == TablePhase.LICH_OUTRO:
		return
	if _is_card_locked(idx):
		_update_hand_bubble(idx)
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if is_inside_tree() and DisplayServer.get_name() != "headless":
				_begin_signing(idx)
			else:
				play_sign_stamp(idx)
				_begin_lich_outro(idx)


func _on_look_up_zone_entered() -> void:
	if _active and not _is_looking_up and not is_signing():
		_play_table_sfx("sfx_look_up.wav", -10.0)
		look_up_requested.emit(true)


func _on_look_down_zone_entered() -> void:
	if _active and _is_looking_up:
		look_up_requested.emit(false)


func _on_poke_button_pressed() -> void:
	trigger_poke()


func _on_meta_hover_started(meta: Variant, card: PanelContainer) -> void:
	var term_id: String = String(meta)
	if not CBContractCatalog.GLOSSARY.has(term_id):
		return
	var entry: Dictionary = CBContractCatalog.GLOSSARY[term_id] as Dictionary
	var g_title: String = String(entry.get("title_en", entry["title"])) if CBLocale.is_en() else String(entry["title"])
	var g_body: String = String(entry.get("body_en", entry["body"])) if CBLocale.is_en() else String(entry["body"])
	_tooltip_label.text = "[b][color=#f4b41b]%s[/color][/b]\n%s" % [g_title, g_body]
	_tooltip_panel.visible = true
	var r: Rect2 = card.get_global_rect()
	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	var tx: float = minf(r.position.x + r.size.x + 12.0, vp_size.x - 256.0)
	var ty: float = clampf(r.position.y, 16.0, vp_size.y - 120.0)
	_tooltip_panel.position = Vector2(tx, ty)


func _on_meta_hover_ended(_meta: Variant) -> void:
	if _tooltip_panel != null:
		_tooltip_panel.visible = false


func _kill_fade_tween() -> void:
	if _fade_tween != null and is_instance_valid(_fade_tween):
		_fade_tween.kill()
	_fade_tween = null


func _kill_cam_tween() -> void:
	if _cam_tween != null and is_instance_valid(_cam_tween):
		_cam_tween.kill()
	_cam_tween = null


func _input(event: InputEvent) -> void:
	if (_table_phase == TablePhase.LICH_INTRO or _table_phase == TablePhase.LICH_OUTRO) and _dialogue_active_line:
		if _is_dialogue_skip_event(event):
			_on_dialogue_skip()
			if is_inside_tree() and get_viewport() != null:
				get_viewport().set_input_as_handled()
			return
	if _is_looking_up and _dialogue_active_line and _table_phase == TablePhase.TABLE_SELECT:
		var skip_poke: bool = false
		if event is InputEventKey:
			var ke_p: InputEventKey = event as InputEventKey
			if ke_p.pressed and not ke_p.echo and (ke_p.keycode == KEY_SPACE or ke_p.keycode == KEY_ENTER or ke_p.keycode == KEY_KP_ENTER):
				skip_poke = true
		elif event is InputEventMouseButton:
			var mb_p: InputEventMouseButton = event as InputEventMouseButton
			if mb_p.pressed and mb_p.button_index == MOUSE_BUTTON_LEFT:
				if _poke_lock_active:
					skip_poke = true
				elif _poke_button == null or not _poke_button.visible or not _poke_button.get_global_rect().has_point(mb_p.position):
					skip_poke = true
		if skip_poke:
			_on_dialogue_skip()
			if is_inside_tree() and get_viewport() != null:
				get_viewport().set_input_as_handled()
			return
	if _awaiting_signed_inspect:
		var advance: bool = false
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
				advance = true
		elif event is InputEventKey:
			var ke_adv: InputEventKey = event as InputEventKey
			if ke_adv.pressed and not ke_adv.echo and (ke_adv.keycode == KEY_ENTER or ke_adv.keycode == KEY_KP_ENTER or ke_adv.keycode == KEY_SPACE):
				advance = true
		if advance:
			_confirm_signed_inspect()
			if is_inside_tree() and get_viewport() != null:
				get_viewport().set_input_as_handled()
		return
	if not _signing_active or _signing_burning:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			_cancel_signing()
			if is_inside_tree() and get_viewport() != null:
				get_viewport().set_input_as_handled()


static func _get_ink_tex(is_blood: bool = false) -> Texture2D:
	if _ink_tex == null and ResourceLoader.exists(INK_TEX_PATH):
		_ink_tex = load(INK_TEX_PATH) as Texture2D
	if not is_blood or _ink_tex == null:
		return _ink_tex
	if _ink_blood_tex == null:
		var src_img: Image = _ink_tex.get_image()
		if src_img != null and not src_img.is_empty():
			if src_img.is_compressed():
				src_img.decompress()
			if src_img.get_format() != Image.FORMAT_RGBA8:
				src_img.convert(Image.FORMAT_RGBA8)
			var out_img: Image = src_img.duplicate() as Image
			for y: int in range(out_img.get_height()):
				for x: int in range(out_img.get_width()):
					var px: Color = out_img.get_pixel(x, y)
					if px.a < 0.1:
						continue
					if px.r < 0.02 and px.g < 0.02 and px.b < 0.02:
						out_img.set_pixel(x, y, Color(0.545, 0.067, 0.094, px.a))
					elif absf(px.r - 0.098) < 0.03 and absf(px.g - 0.090) < 0.03 and absf(px.b - 0.173) < 0.03:
						out_img.set_pixel(x, y, Color(0.294, 0.047, 0.078, px.a))
			_ink_blood_tex = ImageTexture.create_from_image(out_img)
	return _ink_blood_tex if _ink_blood_tex != null else _ink_tex


static func _get_feather_tex() -> Texture2D:
	if _feather_tex == null and ResourceLoader.exists(FEATHER_TEX_PATH):
		_feather_tex = load(FEATHER_TEX_PATH) as Texture2D
	return _feather_tex


static func _get_purple_flame_shader() -> Shader:
	if _purple_flame_shader == null and ResourceLoader.exists(PURPLE_FLAME_SHADER_PATH):
		_purple_flame_shader = load(PURPLE_FLAME_SHADER_PATH) as Shader
	return _purple_flame_shader


static func _create_space_bg_material() -> ShaderMaterial:
	if _space_bg_shader == null and ResourceLoader.exists(SPACE_BG_SHADER_PATH):
		_space_bg_shader = load(SPACE_BG_SHADER_PATH) as Shader
	if _space_tile_tex == null and ResourceLoader.exists(SPACE_TILE_TEX_PATH):
		_space_tile_tex = load(SPACE_TILE_TEX_PATH) as Texture2D
	if _space_bg_shader == null or _space_tile_tex == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _space_bg_shader
	mat.set_shader_parameter("u_space_tex", _space_tile_tex)
	mat.set_shader_parameter("u_tile_repeat", Vector2(4.5, 0.85))
	mat.set_shader_parameter("u_scroll_speed", Vector2(0.015, 0.008))
	mat.set_shader_parameter("u_star_alpha", 0.24)
	mat.set_shader_parameter("u_star_threshold", 0.985)
	return mat


func _set_mouse_hidden(hidden: bool) -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if hidden else Input.MOUSE_MODE_VISIBLE)


func _get_signing_pad_control(idx: int) -> Control:
	if idx < 0 or idx >= _card_panels.size():
		return null
	var card: PanelContainer = _card_panels[idx]
	if card == null or not is_instance_valid(card):
		return null
	return card.find_child("SignaturePad", true, false) as Control


func _begin_signing(idx: int) -> void:
	if idx < 0 or idx >= _card_panels.size():
		return
	var card: PanelContainer = _card_panels[idx]
	if card == null or not is_instance_valid(card):
		return

	_signing_active = true
	_play_table_sfx("sfx_card_pick.wav", -6.0)
	_signing_burning = false
	_set_table_phase(TablePhase.SIGNING)
	_signing_card_idx = idx
	_selected_idx = idx
	_signing_drawing = false
	_signing_last_px = Vector2i(-1, -1)
	_signing_drawn_pixels = 0
	var cdef: CBContractDef = _card_defs[idx] if idx < _card_defs.size() else null
	_signing_is_blood = cdef != null and cdef.hp_sacrifice_cost >= 2
	_signing_sacrifice_emitted = false
	sacrifice_preview_changed.emit(cdef.hp_sacrifice_cost if cdef != null else 0)
	_active_ink_color = SIG_INK_BLOOD_COLOR if _signing_is_blood else SIG_INK_BLACK_COLOR
	if _signing_title_label != null:
		_signing_title_label.text = CBLocale.pick("ПОДПИШИТЕ КОНТРАКТ", "SIGN THE CONTRACT")
	if _signing_hint_label != null:
		_signing_hint_label.text = CBLocale.pick(
			"Зажмите ЛКМ и распишитесь кровью в поле подписи  |  ПКМ / Esc — отмена"
			if _signing_is_blood
			else "Зажмите ЛКМ и распишитесь чернилами в поле подписи  |  ПКМ / Esc — отмена",
			"Hold LMB and sign in blood inside the box  |  RMB / Esc — cancel"
			if _signing_is_blood
			else "Hold LMB and sign in ink inside the box  |  RMB / Esc — cancel"
		)

	if _title_label != null:
		_title_label.visible = false
	if _hint_label != null:
		_hint_label.visible = false

	if _hand_rig != null:
		_hand_rig.visible = false
	if _hand_bubble_panel != null:
		_hand_bubble_panel.visible = false
	if _tooltip_panel != null:
		_tooltip_panel.visible = false
	if _look_up_zone != null:
		_look_up_zone.visible = false

	if _dim_rect != null:
		if _dim_tween != null and is_instance_valid(_dim_tween):
			_dim_tween.kill()
		_dim_tween = create_tween()
		_dim_tween.tween_property(_dim_rect, "color", TABLE_DIM_SIGNING, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	for i: int in range(_card_panels.size()):
		var p: PanelContainer = _card_panels[i]
		if p == null or not is_instance_valid(p):
			continue
		if i == idx:
			p.modulate = Color(1.0, 1.0, 1.0, 1.0)
			p.z_index = 20
			if p.material is ShaderMaterial:
				(p.material as ShaderMaterial).set_shader_parameter("u_outline_strength", 0.0)
			var bg: ColorRect = p.find_child("SignaturePadBg", true, false) as ColorRect
			if bg != null:
				bg.color = Color(0.84, 0.79, 0.70, 0.92)
			var sline: ColorRect = p.find_child("SignatureLine", true, false) as ColorRect
			if sline != null:
				sline.color = Color(0.24, 0.18, 0.16, 0.72)
		else:
			p.modulate = Color(0.0, 0.0, 0.0, 0.0)

	var card_size: Vector2 = card.size if card.size.x > 1.0 else card.custom_minimum_size
	card.pivot_offset = card_size * 0.5
	var target_scale_f: float = clampf(minf((vp_size.y * 0.74) / maxf(card_size.y, 1.0), (vp_size.x * 0.64) / maxf(card_size.x, 1.0)), 1.0, 2.2)
	var current_center: Vector2 = card.global_position + card_size * 0.5
	var target_pos: Vector2 = card.position + (vp_size * 0.5 - current_center)
	if _zoom_tween != null and is_instance_valid(_zoom_tween):
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.set_parallel(true)
	_zoom_tween.tween_property(card, "scale", Vector2(target_scale_f, target_scale_f), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_zoom_tween.tween_property(card, "position", target_pos, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_sig_image = Image.create(SIG_CANVAS_W, SIG_CANVAS_H, false, Image.FORMAT_RGBA8)
	_sig_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	_sig_texture = ImageTexture.create_from_image(_sig_image)
	var sig_canvas: TextureRect = card.find_child("SignatureCanvas", true, false) as TextureRect
	if sig_canvas != null:
		sig_canvas.texture = _sig_texture

	if _signing_input_layer != null:
		_signing_input_layer.visible = true

	var f_tex: Texture2D = _get_feather_tex()
	if _feather_cursor != null:
		_feather_cursor.texture = f_tex
		_feather_cursor.visible = f_tex != null
		_feather_cursor.rotation_degrees = 0.0
	if _cursor_dot != null:
		_cursor_dot.visible = true

	_set_mouse_hidden(true)
	var mpos: Vector2 = get_viewport().get_mouse_position() if get_viewport() != null else vp_size * 0.5
	_feather_target_pos = mpos
	_feather_current_pos = mpos
	if _feather_cursor != null and _feather_cursor.visible:
		_feather_cursor.position = mpos - FEATHER_HOTSPOT_PX * FEATHER_PIXEL_SCALE
	_update_feather_visual(mpos)

	if _inkwell_rect != null:
		var i_tex: Texture2D = _get_ink_tex(_signing_is_blood)
		if i_tex != null:
			_inkwell_rect.texture = i_tex
			_inkwell_rect.visible = true
			_inkwell_rect.position = Vector2(vp_size.x + 24.0, vp_size.y * 0.56 - _inkwell_rect.size.y * 0.5)
			var target_x: float = vp_size.x - _inkwell_rect.size.x - 20.0
			if _ink_tween != null and is_instance_valid(_ink_tween):
				_ink_tween.kill()
			_ink_tween = create_tween()
			_ink_tween.tween_property(_inkwell_rect, "position:x", target_x, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _update_feather_visual(mpos: Vector2) -> void:
	_feather_target_pos = mpos
	if _cursor_dot != null and _cursor_dot.visible:
		_cursor_dot.position = mpos - Vector2(2.0, 2.0)
		var pad: Control = _get_signing_pad_control(_signing_card_idx)
		var over_pad: bool = pad != null and pad.get_global_rect().has_point(mpos)
		if _signing_is_blood:
			_cursor_dot.color = Color("#e6482e") if (_signing_drawing or over_pad) else Color("#a8141c")
		else:
			_cursor_dot.color = Color("#121018") if (_signing_drawing or over_pad) else Color("#cfc6b8")


func _screen_to_sig_px(mpos: Vector2, pad_rect: Rect2) -> Vector2i:
	var nx: float = clampf((mpos.x - pad_rect.position.x) / maxf(pad_rect.size.x, 1.0), 0.0, 0.999)
	var ny: float = clampf((mpos.y - pad_rect.position.y) / maxf(pad_rect.size.y, 1.0), 0.0, 0.999)
	return Vector2i(
		clampi(int(floor(nx * float(SIG_CANVAS_W))), 0, SIG_CANVAS_W - 1),
		clampi(int(floor(ny * float(SIG_CANVAS_H))), 0, SIG_CANVAS_H - 1)
	)


func _plot_sig_pixel(px: Vector2i) -> void:
	if _sig_image == null:
		return
	if px.x < 0 or px.x >= SIG_CANVAS_W or px.y < 0 or px.y >= SIG_CANVAS_H:
		return
	var cur: Color = _sig_image.get_pixel(px.x, px.y)
	if cur.a < 0.5 or cur != _active_ink_color:
		_sig_image.set_pixel(px.x, px.y, _active_ink_color)
		_signing_drawn_pixels += 1


func _draw_sig_line(from_px: Vector2i, to_px: Vector2i) -> void:
	var x0: int = from_px.x
	var y0: int = from_px.y
	var x1: int = to_px.x
	var y1: int = to_px.y
	var dx: int = absi(x1 - x0)
	var sx: int = 1 if x0 < x1 else -1
	var dy: int = -absi(y1 - y0)
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		_plot_sig_pixel(Vector2i(x0, y0))
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy


func _on_signing_gui_input(event: InputEvent) -> void:
	if _awaiting_signed_inspect:
		var advance: bool = false
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
				advance = true
		elif event is InputEventKey:
			var ke_adv: InputEventKey = event as InputEventKey
			if ke_adv.pressed and not ke_adv.echo and (ke_adv.keycode == KEY_ENTER or ke_adv.keycode == KEY_KP_ENTER or ke_adv.keycode == KEY_SPACE):
				advance = true
		if advance:
			_confirm_signed_inspect()
			if is_inside_tree() and get_viewport() != null:
				get_viewport().set_input_as_handled()
		return
	if not _signing_active or _signing_burning:
		return
	var pad: Control = _get_signing_pad_control(_signing_card_idx)
	if pad == null:
		return
	var pad_rect: Rect2 = pad.get_global_rect()

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_update_feather_visual(mm.position)
		if _signing_drawing and _sig_image != null and _sig_texture != null:
			var cur_px: Vector2i = _screen_to_sig_px(mm.position, pad_rect)
			if _signing_last_px.x >= 0:
				_draw_sig_line(_signing_last_px, cur_px)
			else:
				_plot_sig_pixel(cur_px)
			_signing_last_px = cur_px
			_sig_texture.update(_sig_image)
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		_update_feather_visual(mb.position)
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_cancel_signing()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if pad_rect.has_point(mb.position) and _sig_image != null and _sig_texture != null:
					_signing_drawing = true
					if not _signing_sacrifice_emitted:
						_signing_sacrifice_emitted = true
						var cdef_s: CBContractDef = _card_defs[_signing_card_idx] if (_signing_card_idx >= 0 and _signing_card_idx < _card_defs.size()) else null
						sacrifice_signing_started.emit(cdef_s.hp_sacrifice_cost if cdef_s != null else 0)
					var start_px: Vector2i = _screen_to_sig_px(mb.position, pad_rect)
					_plot_sig_pixel(start_px)
					_signing_last_px = start_px
					_sig_texture.update(_sig_image)
					_update_feather_visual(mb.position)
			else:
				if _signing_drawing:
					_signing_drawing = false
					_signing_last_px = Vector2i(-1, -1)
					_update_feather_visual(mb.position)
					if _signing_drawn_pixels >= SIG_MIN_PIXELS:
						_complete_signing()


func _cancel_signing() -> void:
	_set_mouse_hidden(false)
	var prev_idx: int = _signing_card_idx
	_signing_active = false
	_signing_burning = false
	_awaiting_signed_inspect = false
	_inspect_card_idx = -1
	_signing_drawing = false
	_signing_card_idx = -1
	_signing_last_px = Vector2i(-1, -1)
	_signing_drawn_pixels = 0
	_signing_sacrifice_emitted = false
	sacrifice_signing_cancelled.emit()
	_set_table_phase(TablePhase.TABLE_SELECT)

	if _signing_input_layer != null:
		_signing_input_layer.visible = false
	if _feather_cursor != null:
		_feather_cursor.visible = false
	if _cursor_dot != null:
		_cursor_dot.visible = false

	if _zoom_tween != null and is_instance_valid(_zoom_tween):
		_zoom_tween.kill()
	_zoom_tween = null
	if _dim_rect != null:
		if _dim_tween != null and is_instance_valid(_dim_tween):
			_dim_tween.kill()
		_dim_tween = create_tween()
		_dim_tween.tween_property(_dim_rect, "color", TABLE_DIM_IDLE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	for i: int in range(_card_panels.size()):
		var p: PanelContainer = _card_panels[i]
		if p == null or not is_instance_valid(p):
			continue
		if i == prev_idx:
			var bg: ColorRect = p.find_child("SignaturePadBg", true, false) as ColorRect
			if bg != null:
				bg.color = Color(0.06, 0.04, 0.09, 0.45)
			var sline: ColorRect = p.find_child("SignatureLine", true, false) as ColorRect
			if sline != null:
				sline.color = Color(0.82, 0.76, 0.68, 0.65)
			var sig_canvas: TextureRect = p.find_child("SignatureCanvas", true, false) as TextureRect
			if sig_canvas != null:
				sig_canvas.texture = null

	_sig_image = null
	_sig_texture = null

	if _cards_box != null:
		_cards_box.queue_sort()
	_refresh_hover_visuals()

	if _hand_rig != null:
		_hand_rig.visible = true
	if _look_up_zone != null:
		_look_up_zone.visible = true
	if _title_label != null:
		_title_label.visible = true
	if _hint_label != null:
		_hint_label.visible = true

	_slide_inkwell_out(0.22)


func _slide_inkwell_out(duration: float) -> void:
	if _inkwell_rect == null or not _inkwell_rect.visible:
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	if _ink_tween != null and is_instance_valid(_ink_tween):
		_ink_tween.kill()
	_ink_tween = create_tween()
	_ink_tween.tween_property(_inkwell_rect, "position:x", vp_size.x + 28.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_ink_tween.tween_callback(Callable(self, "_hide_inkwell_if_idle"))


func _hide_inkwell_if_idle() -> void:
	if _inkwell_rect != null and not _signing_active:
		_inkwell_rect.visible = false


func _auto_draw_and_complete_signing() -> void:
	if _sig_image != null and _sig_texture != null:
		_draw_sig_line(Vector2i(10, 14), Vector2i(26, 8))
		_draw_sig_line(Vector2i(26, 8), Vector2i(36, 15))
		_draw_sig_line(Vector2i(36, 15), Vector2i(56, 10))
		_sig_texture.update(_sig_image)
	_complete_signing()


func _complete_signing() -> void:
	if _signing_burning:
		return
	_signing_burning = true
	_update_quill_sfx(false, 0.0)
	if _signing_is_blood:
		_play_table_sfx("sfx_blood_seal.wav", -4.0)
	_play_table_sfx("sfx_contract_burn.wav", -5.0)
	_signing_drawing = false
	_set_mouse_hidden(false)

	if _feather_cursor != null:
		_feather_cursor.visible = false
	if _cursor_dot != null:
		_cursor_dot.visible = false
	_slide_inkwell_out(0.28)

	var card: PanelContainer = _card_panels[_signing_card_idx] if (_signing_card_idx >= 0 and _signing_card_idx < _card_panels.size()) else null
	if card == null or not is_instance_valid(card) or not is_inside_tree():
		_on_burn_finished()
		return

	var card_rect: Rect2 = card.get_global_rect()
	var flame_rect: Rect2 = card_rect.grow(4.0)
	var cls_col: Color = card.get_meta("cls_color", Color("#a25ddc")) as Color

	if _flame_overlay != null and is_instance_valid(_flame_overlay):
		_flame_overlay.queue_free()
		_flame_overlay = null

	var flame_shader: Shader = _get_purple_flame_shader()
	if flame_shader != null:
		_flame_overlay = ColorRect.new()
		_flame_overlay.name = "ContractDissolveOverlay"
		_flame_overlay.position = flame_rect.position
		_flame_overlay.size = flame_rect.size
		_flame_overlay.z_index = 42
		_flame_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flame_overlay.color = Color(1.0, 1.0, 1.0, 1.0)
		var f_mat := ShaderMaterial.new()
		f_mat.shader = flame_shader
		f_mat.set_shader_parameter("u_rect_size", flame_rect.size)
		f_mat.set_shader_parameter("u_pixel_size", 9.0)
		f_mat.set_shader_parameter("u_progress", 0.0)
		f_mat.set_shader_parameter("u_time", 0.0)
		f_mat.set_shader_parameter("u_seed", float(_signing_card_idx) * 19.7 + 3.1)
		f_mat.set_shader_parameter("u_dissolve_color", cls_col)
		_flame_overlay.material = f_mat
		_root.add_child(_flame_overlay)

	_spawn_contract_particles(card, cls_col)
	var p_node: Node2D = card.get_node_or_null("SignedClassParticles") as Node2D
	if p_node != null:
		p_node.modulate.a = 0.0

	_burn_elapsed = 0.0
	if _burn_tween != null and is_instance_valid(_burn_tween):
		_burn_tween.kill()
	_burn_tween = create_tween()
	_burn_tween.tween_method(Callable(self, "_update_burn_progress"), 0.0, 1.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_burn_tween.tween_callback(Callable(self, "_on_burn_finished"))


func _update_burn_progress(p: float) -> void:
	_burn_elapsed = p * 0.95
	var s: float = p * p * (3.0 - 2.0 * p)
	if _signing_card_idx >= 0 and _signing_card_idx < _card_panels.size():
		var card: PanelContainer = _card_panels[_signing_card_idx]
		if card != null and is_instance_valid(card):
			var cls_col: Color = card.get_meta("cls_color", Color("#a25ddc")) as Color
			if card.material is ShaderMaterial:
				var c_mat: ShaderMaterial = card.material as ShaderMaterial
				c_mat.set_shader_parameter("u_outline_color", cls_col)
				c_mat.set_shader_parameter("u_outline_strength", s)
			var p_node: Node2D = card.get_node_or_null("SignedClassParticles") as Node2D
			if p_node != null:
				p_node.modulate.a = s
			_tint_card_text_toward_gold(card, s)
	if _flame_overlay != null and is_instance_valid(_flame_overlay) and _flame_overlay.material is ShaderMaterial:
		var f_mat: ShaderMaterial = _flame_overlay.material as ShaderMaterial
		f_mat.set_shader_parameter("u_progress", p)
		f_mat.set_shader_parameter("u_time", _burn_elapsed)


func _on_burn_finished() -> void:
	var finished_idx: int = _signing_card_idx
	var keep_for_inspect: bool = is_inside_tree() and DisplayServer.get_name() != "headless"
	_cleanup_signing_state(keep_for_inspect)
	if finished_idx >= 0 and finished_idx < _card_panels.size():
		var card: PanelContainer = _card_panels[finished_idx]
		if card != null and is_instance_valid(card):
			var cls_col: Color = card.get_meta("cls_color", Color("#a25ddc")) as Color
			if card.material is ShaderMaterial:
				var c_mat: ShaderMaterial = card.material as ShaderMaterial
				c_mat.set_shader_parameter("u_outline_color", cls_col)
				c_mat.set_shader_parameter("u_outline_strength", 1.0)
			var p_node: Node2D = card.get_node_or_null("SignedClassParticles") as Node2D
			if p_node != null:
				p_node.modulate.a = 1.0
			_tint_card_text_toward_gold(card, 1.0)
		if keep_for_inspect:
			_awaiting_signed_inspect = true
			_inspect_card_idx = finished_idx
			if _signing_input_layer != null:
				_signing_input_layer.visible = true
			if _signing_title_label != null:
				_signing_title_label.text = CBLocale.pick("КОНТРАКТ СКРЕПЛЁН", "CONTRACT SEALED")
			if _signing_hint_label != null:
				_signing_hint_label.text = CBLocale.pick("Клик, Enter или Space — продолжить", "Click, Enter, or Space — continue")
			return
		_begin_lich_outro(finished_idx)


func _confirm_signed_inspect() -> void:
	if not _awaiting_signed_inspect:
		return
	var idx: int = _inspect_card_idx
	_awaiting_signed_inspect = false
	_inspect_card_idx = -1
	if _signing_input_layer != null:
		_signing_input_layer.visible = false
	if idx >= 0 and idx < _card_panels.size():
		_begin_lich_outro(idx)


func _tint_card_text_toward_gold(card: PanelContainer, weight: float) -> void:
	var gold := Color("#f4b41b")
	var stack: Array[Node] = [card]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label:
			var lbl: Label = n as Label
			if not lbl.has_meta("orig_font_color"):
				var orig: Color = lbl.get_theme_color("font_color")
				lbl.set_meta("orig_font_color", orig)
			var base_col: Color = lbl.get_meta("orig_font_color", Color("#f4f0ea")) as Color
			lbl.add_theme_color_override("font_color", base_col.lerp(gold, weight))
		elif n is RichTextLabel:
			var rtl: RichTextLabel = n as RichTextLabel
			if not rtl.has_meta("orig_rtl_modulate"):
				rtl.set_meta("orig_rtl_modulate", rtl.modulate)
			var base_mod: Color = rtl.get_meta("orig_rtl_modulate", Color.WHITE) as Color
			rtl.modulate = base_mod.lerp(Color(1.0, 0.90, 0.42, 1.0), weight)
			rtl.add_theme_color_override("default_color", Color("#f4f0ea").lerp(gold, weight))
		for child: Node in n.get_children():
			stack.append(child)


func _spawn_contract_particles(card: PanelContainer, cls_col: Color) -> void:
	var existing: Node = card.get_node_or_null("SignedClassParticles")
	if existing != null and is_instance_valid(existing):
		existing.queue_free()
	var card_size: Vector2 = card.size if card.size.x > 1.0 else card.custom_minimum_size
	var particles := CPUParticles2D.new()
	particles.name = "SignedClassParticles"
	particles.z_index = 25
	particles.position = card_size * 0.5
	particles.amount = 36
	particles.lifetime = 0.75
	particles.preprocess = 0.25
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = card_size * 0.5
	particles.direction = Vector2(0.0, -1.0)
	particles.spread = 55.0
	particles.gravity = Vector2(0.0, -32.0)
	particles.initial_velocity_min = 12.0
	particles.initial_velocity_max = 34.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 6.0
	particles.color = cls_col
	card.add_child(particles)


func _cleanup_signing_state(keep_dim: bool = false) -> void:
	_update_quill_sfx(false, 0.0)
	_set_mouse_hidden(false)
	_signing_active = false
	_signing_burning = false
	_awaiting_signed_inspect = false
	_inspect_card_idx = -1
	_signing_drawing = false
	_signing_card_idx = -1
	_signing_last_px = Vector2i(-1, -1)
	_signing_drawn_pixels = 0
	_signing_sacrifice_emitted = false
	_sig_image = null
	_sig_texture = null

	if _ink_tween != null and is_instance_valid(_ink_tween):
		_ink_tween.kill()
	_ink_tween = null
	if _burn_tween != null and is_instance_valid(_burn_tween):
		_burn_tween.kill()
	_burn_tween = null
	if _zoom_tween != null and is_instance_valid(_zoom_tween):
		_zoom_tween.kill()
	_zoom_tween = null
	if _dim_tween != null and is_instance_valid(_dim_tween):
		_dim_tween.kill()
	_dim_tween = null
	if _dim_rect != null and not keep_dim:
		_dim_rect.color = TABLE_DIM_IDLE
	if _flame_overlay != null and is_instance_valid(_flame_overlay):
		_flame_overlay.queue_free()
	_flame_overlay = null
	if _signing_input_layer != null:
		_signing_input_layer.visible = false
	if _inkwell_rect != null:
		_inkwell_rect.visible = false
	if _feather_cursor != null:
		_feather_cursor.visible = false
	if _cursor_dot != null:
		_cursor_dot.visible = false
	if _hand_rig != null:
		_hand_rig.visible = true


func _ensure_table_sfx() -> void:
	if _table_sfx_player != null:
		return
	_table_sfx_player = AudioStreamPlayer.new()
	_table_sfx_player.name = "TableSfxPlayer"
	_table_sfx_player.bus = &"SFX"
	add_child(_table_sfx_player)

	_quill_player = AudioStreamPlayer.new()
	_quill_player.name = "QuillScratchPlayer"
	_quill_player.bus = &"SFX"
	_quill_player.volume_db = -10.0
	var q_stream: AudioStream = _load_table_wav("sfx_quill_write.wav")
	if q_stream is AudioStreamWAV:
		var q_wav: AudioStreamWAV = q_stream as AudioStreamWAV
		q_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		q_wav.loop_begin = 0
		if q_wav.loop_end <= 0:
			q_wav.loop_end = maxi(1, int(q_wav.get_length() * float(q_wav.mix_rate)))
	_quill_player.stream = q_stream
	add_child(_quill_player)


func _load_table_wav(filename: String) -> AudioStream:
	if _table_sfx_cache.has(filename):
		return _table_sfx_cache[filename] as AudioStream
	var res_path: String = "res://audio/sfx/" + filename
	var stream: AudioStream = null
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path)
		if res is AudioStream:
			stream = res as AudioStream
	if stream == null:
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			stream = AudioStreamWAV.load_from_file(abs_path)
	if stream != null:
		_table_sfx_cache[filename] = stream
	return stream


func _play_table_sfx(filename: String, volume_db: float = -4.0, jitter: bool = false) -> void:
	if not is_inside_tree():
		return
	_ensure_table_sfx()
	var stream: AudioStream = _load_table_wav(filename)
	if stream == null or _table_sfx_player == null:
		return
	_table_sfx_player.stream = stream
	_table_sfx_player.volume_db = volume_db
	_table_sfx_player.pitch_scale = randf_range(0.95, 1.05) if jitter else 1.0
	_table_sfx_player.play()


func _update_quill_sfx(drawing: bool, speed: float) -> void:
	if not is_inside_tree():
		return
	if drawing and speed > 18.0:
		_ensure_table_sfx()
		if _quill_player != null and _quill_player.stream != null:
			_quill_player.pitch_scale = clampf(0.92 + speed / 1200.0, 0.90, 1.18)
			if not _quill_player.playing:
				_quill_player.play()
	else:
		if _quill_player != null and _quill_player.playing:
			_quill_player.stop()
