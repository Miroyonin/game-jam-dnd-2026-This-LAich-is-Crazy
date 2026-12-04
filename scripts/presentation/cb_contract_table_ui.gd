class_name CBContractTableUi
extends CanvasLayer

## Native 2D contract cards, LichHandRig2D, LookUpZone/PokeButton (zero physics/area nodes), and STS tooltips.

signal card_hovered(screen_center: Vector2, card_index: int)
signal card_unhovered()
signal card_selected(card_index: int)
signal look_up_requested(looking_up: bool)
signal lich_poked(poke_count: int)
signal sacrifice_preview_changed(hp_cost: int)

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
static var _lich_hand_tex: Texture2D = null
static var _lich_hand_shader: Shader = null
static var _ink_tex: Texture2D = null
static var _ink_blood_tex: Texture2D = null
static var _feather_tex: Texture2D = null
static var _purple_flame_shader: Shader = null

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
var _fade_tween: Tween = null
var _cam_tween: Tween = null

# Interactive Signing Phase
var _signing_active: bool = false
var _signing_burning: bool = false
var _signing_card_idx: int = -1
var _signing_drawing: bool = false
var _signing_last_px: Vector2i = Vector2i(-1, -1)
var _signing_drawn_pixels: int = 0
var _signing_is_blood: bool = false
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
	_kill_fade_tween()
	_kill_cam_tween()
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
	return _signing_active or _signing_burning


func get_hand_target_pos() -> Vector2:
	return _hand_target_pos


func get_poke_button() -> TextureButton:
	return _poke_button


func _process(delta: float) -> void:
	if not _active:
		return
	if _signing_active and not _signing_burning and _feather_cursor != null and _feather_cursor.visible:
		var prev_pos: Vector2 = _feather_current_pos
		_feather_current_pos = _feather_current_pos.lerp(_feather_target_pos, clampf(delta * 16.0, 0.0, 1.0))
		var vel: Vector2 = (_feather_current_pos - prev_pos) / maxf(delta, 0.001)
		var base_rot: float = -10.0 if _signing_drawing else 0.0
		var inertia_rot: float = clampf((_feather_target_pos.x - _feather_current_pos.x) * 0.22 + vel.x * 0.006, -16.0, 16.0)
		_feather_cursor.position = _feather_current_pos - FEATHER_HOTSPOT_PX * FEATHER_PIXEL_SCALE
		_feather_cursor.rotation_degrees = base_rot + inertia_rot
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
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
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
	_hint_label.text = "Клик или A / D + Enter для подписи  |  W / ↑ — взгляд вверх"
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
	_signing_title_label.text = "ПОДПИШИТЕ КОНТРАКТ"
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
	_signing_hint_label.text = "Зажмите ЛКМ и распишитесь в поле подписи  |  ПКМ / Esc — отмена"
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


func show_cards(cards: Array[CBContractDef], table_mode: String, player_max_hp: int = 5) -> void:
	ensure_ui()
	_clear_cards()
	_active = true
	_is_looking_up = false
	_poke_count = 0
	_selected_idx = 0
	_current_max_hp = player_max_hp
	_card_defs = cards.duplicate()
	_root.visible = true
	if _sub_viewport != null:
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _table_3d != null:
		_table_3d.play_flip_in(Vector3.ZERO, true)
		_table_3d.roll_session_variation()
	if _table_camera != null:
		_table_camera.position = TABLE_CAM_POS
		_table_camera.rotation_degrees = Vector3(TABLE_CAM_PITCH, 0.0, 0.0)
	_table_content.visible = true
	_table_content.modulate.a = 1.0
	if _dim_rect != null:
		_dim_rect.color = TABLE_DIM_IDLE
	if _title_label != null:
		_title_label.visible = true
	if _hint_label != null:
		_hint_label.visible = true
	_tooltip_panel.visible = false
	_look_up_zone.visible = true
	_look_down_zone.visible = false
	_poke_button.visible = false

	if table_mode == "VOW":
		_title_label.text = "ПЕРВЫЙ ОБЕТ ЛИЧА"
	elif table_mode == "ENDING":
		_title_label.text = "ФИНАЛЬНЫЙ ВЫБОР"
	else:
		_title_label.text = "СТАРЫЙ СТОЛ: ВЫБЕРИТЕ КОНТРАКТ"

	var card_w: float = 360.0 if table_mode == "VOW" else 270.0
	var card_h: float = 260.0 if table_mode == "VOW" else 360.0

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
		var tear_seed: float = float(posmod(cdef.id.hash() + i * 37, 997)) * 0.37 + float(i) * 11.3
		card.material = _create_contract_tear_material(Vector2(card_w, card_h), tear_seed)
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
		inner.add_child(seal)

		var header := HBoxContainer.new()
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(header)

		var title_l := Label.new()
		title_l.text = cdef.title
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_l.add_theme_font_size_override("font_size", 17)
		title_l.add_theme_color_override("font_color", Color("#f4f0ea"))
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
			header.add_child(wax_icon)

		var tier_l := Label.new()
		if table_mode == "ENDING":
			tier_l.text = "ФИНАЛ"
		else:
			tier_l.text = "ОБЕТ" if cdef.tier == 0 else ("I" if cdef.tier == 1 else ("II" if cdef.tier == 2 else "III"))
		tier_l.add_theme_font_size_override("font_size", 14)
		tier_l.add_theme_color_override("font_color", cls_col)
		tier_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(tier_l)

		if table_mode == "DRAFT":
			var price_l := Label.new()
			var cost_val: int = cdef.hp_sacrifice_cost
			if cost_val <= 0:
				price_l.text = "0 ♥"
				price_l.add_theme_color_override("font_color", Color("#d8d2c8"))
			elif cost_val == 1:
				price_l.text = "-1 ♥"
				price_l.add_theme_color_override("font_color", Color("#f4b41b"))
			else:
				price_l.text = "-2 ♥"
				price_l.add_theme_color_override("font_color", Color("#e6482e"))
			price_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			price_l.add_theme_font_size_override("font_size", 18)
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
		body_rtl.add_theme_font_size_override("normal_font_size", 15)
		if cdef.benefit_bbcode.is_empty() and not cdef.cost_bbcode.is_empty():
			body_rtl.text = "[color=#ff6b6b]%s[/color]" % cdef.cost_bbcode
		elif cdef.cost_bbcode.is_empty():
			body_rtl.text = cdef.benefit_bbcode
		else:
			body_rtl.text = "[color=#7be495]+ %s[/color]\n\n[color=#ff6b6b]НО: %s[/color]" % [cdef.benefit_bbcode, cdef.cost_bbcode]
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
		sig_label.text = "Подпись:"
		sig_label.add_theme_font_size_override("font_size", 13)
		sig_label.add_theme_color_override("font_color", Color("#cfc6b8"))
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


func hide_cards() -> void:
	_cleanup_signing_state()
	_active = false
	_is_looking_up = false
	sacrifice_preview_changed.emit(0)
	_kill_fade_tween()
	_kill_cam_tween()
	if _sub_viewport != null:
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _table_camera != null:
		_table_camera.position = TABLE_CAM_POS
		_table_camera.rotation_degrees = Vector3(TABLE_CAM_PITCH, 0.0, 0.0)
	if _root != null:
		_root.visible = false
	if _tooltip_panel != null:
		_tooltip_panel.visible = false
	if _hand_bubble_panel != null:
		_hand_bubble_panel.visible = false
	if _poke_button != null:
		_poke_button.visible = false
	if _look_down_zone != null:
		_look_down_zone.visible = false
	_clear_cards()


func set_looking_up(looking_up: bool, instant: bool = false) -> void:
	if not _active or _table_content == null or is_signing():
		return
	_is_looking_up = looking_up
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
		sig_mark.text = "✓ Лич & Герой"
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
	lich_poked.emit(_poke_count)
	return _poke_count


func navigate(delta: int) -> void:
	if not _active or _is_looking_up or is_signing() or _card_panels.is_empty():
		return
	var next_idx: int = posmod(_selected_idx + delta, _card_panels.size())
	select_index(next_idx)


func select_index(idx: int) -> void:
	if not _active or _is_looking_up or is_signing() or _card_panels.is_empty():
		return
	_selected_idx = clampi(idx, 0, _card_panels.size() - 1)
	_refresh_hover_visuals()
	_emit_hover_for(_selected_idx)
	_emit_sacrifice_preview(_selected_idx)


func confirm_selected() -> void:
	if not _active or _is_looking_up or _signing_burning or _card_panels.is_empty():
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
	card_selected.emit(_selected_idx)


func _clear_cards() -> void:
	for p: PanelContainer in _card_panels:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_card_panels.clear()
	_card_defs.clear()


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
		(card.material as ShaderMaterial).set_shader_parameter("u_outline_strength", 1.0 if active_hover else 0.0)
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
		sb.modulate_color = Color(1.08, 1.08, 1.08, 1.0) if active_hover else Color(1.0, 1.0, 1.0, 1.0)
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
		_hand_bubble_label.text = "От твоей души уже ничего не осталось"
		_hand_bubble_panel.visible = true
		return
	var cdef: CBContractDef = _card_defs[idx]
	if cdef.tier == 0:
		_hand_bubble_label.text = "Подпиши, смертный."
	elif _mind_respect >= 0.5:
		_hand_bubble_label.text = "Любопытный выбор..."
	elif _mind_mood == CBLichMind.Mood.HERD or _mind_mood == CBLichMind.Mood.AMBUSH:
		_hand_bubble_label.text = "Решайся быстрее!"
	else:
		_hand_bubble_label.text = "Сделка честна."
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
				card_selected.emit(idx)


func _on_look_up_zone_entered() -> void:
	if _active and not _is_looking_up and not is_signing():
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
	_tooltip_label.text = "[b][color=#f4b41b]%s[/color][/b]\n%s" % [String(entry["title"]), String(entry["body"])]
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
	_signing_burning = false
	_signing_card_idx = idx
	_selected_idx = idx
	_signing_drawing = false
	_signing_last_px = Vector2i(-1, -1)
	_signing_drawn_pixels = 0
	var cdef: CBContractDef = _card_defs[idx] if idx < _card_defs.size() else null
	_signing_is_blood = cdef != null and cdef.hp_sacrifice_cost >= 2
	_active_ink_color = SIG_INK_BLOOD_COLOR if _signing_is_blood else SIG_INK_BLACK_COLOR
	if _signing_hint_label != null:
		_signing_hint_label.text = (
			"Зажмите ЛКМ и распишитесь кровью в поле подписи  |  ПКМ / Esc — отмена"
			if _signing_is_blood
			else "Зажмите ЛКМ и распишитесь чернилами в поле подписи  |  ПКМ / Esc — отмена"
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
	_signing_drawing = false
	_signing_card_idx = -1
	_signing_last_px = Vector2i(-1, -1)
	_signing_drawn_pixels = 0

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
	var flame_rect: Rect2 = card_rect.grow(16.0)

	if _flame_overlay != null and is_instance_valid(_flame_overlay):
		_flame_overlay.queue_free()
		_flame_overlay = null

	var flame_shader: Shader = _get_purple_flame_shader()
	if flame_shader != null:
		_flame_overlay = ColorRect.new()
		_flame_overlay.name = "PurpleFlameOverlay"
		_flame_overlay.position = flame_rect.position
		_flame_overlay.size = flame_rect.size
		_flame_overlay.z_index = 42
		_flame_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flame_overlay.color = Color(1.0, 1.0, 1.0, 1.0)
		var f_mat := ShaderMaterial.new()
		f_mat.shader = flame_shader
		f_mat.set_shader_parameter("u_rect_size", flame_rect.size)
		f_mat.set_shader_parameter("u_pixel_size", float(CONTRACT_CARD_PIXEL_SCALE))
		f_mat.set_shader_parameter("u_progress", 0.0)
		f_mat.set_shader_parameter("u_time", 0.0)
		f_mat.set_shader_parameter("u_seed", float(_signing_card_idx) * 19.7 + 3.1)
		_flame_overlay.material = f_mat
		_root.add_child(_flame_overlay)

	_burn_elapsed = 0.0
	if _burn_tween != null and is_instance_valid(_burn_tween):
		_burn_tween.kill()
	_burn_tween = create_tween()
	_burn_tween.tween_method(Callable(self, "_update_burn_progress"), 0.0, 1.0, BURN_DURATION)
	_burn_tween.tween_callback(Callable(self, "_on_burn_finished"))


func _update_burn_progress(p: float) -> void:
	_burn_elapsed = p * BURN_DURATION
	if _signing_card_idx >= 0 and _signing_card_idx < _card_panels.size():
		var card: PanelContainer = _card_panels[_signing_card_idx]
		if card != null and is_instance_valid(card):
			if card.material is ShaderMaterial:
				var c_mat: ShaderMaterial = card.material as ShaderMaterial
				c_mat.set_shader_parameter("u_burn_progress", p)
				c_mat.set_shader_parameter("u_burn_time", _burn_elapsed)
			if card.get_child_count() > 0:
				var inner: CanvasItem = card.get_child(0) as CanvasItem
				if inner != null:
					inner.modulate = Color(1.0, 1.0 - p * 0.45, 1.0, clampf(1.0 - p * 1.45, 0.0, 1.0))
	if _flame_overlay != null and is_instance_valid(_flame_overlay) and _flame_overlay.material is ShaderMaterial:
		var f_mat: ShaderMaterial = _flame_overlay.material as ShaderMaterial
		f_mat.set_shader_parameter("u_progress", p)
		f_mat.set_shader_parameter("u_time", _burn_elapsed)


func _on_burn_finished() -> void:
	var finished_idx: int = _signing_card_idx
	_cleanup_signing_state()
	if finished_idx >= 0 and finished_idx < _card_panels.size():
		card_selected.emit(finished_idx)


func _cleanup_signing_state() -> void:
	_set_mouse_hidden(false)
	_signing_active = false
	_signing_burning = false
	_signing_drawing = false
	_signing_card_idx = -1
	_signing_last_px = Vector2i(-1, -1)
	_signing_drawn_pixels = 0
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
	if _dim_rect != null:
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
