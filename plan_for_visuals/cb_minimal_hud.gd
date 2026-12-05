class_name CBMinimalHud
extends CanvasLayer

## Ultra-minimal 2-corner HUD (HP top-left, Beacons/Portal progress + tiny 12x12 contract seals top-right). No bottom toast!

const SEAL_COLORS: Dictionary = {
	CBTypes.ContractClass.VOW: Color("#a25ddc"),
	CBTypes.ContractClass.TECTONIC: Color("#f4b41b"),
	CBTypes.ContractClass.PREDATION: Color("#e6482e"),
	CBTypes.ContractClass.SABOTAGE: Color("#38b764"),
	CBTypes.ContractClass.TEMPERAMENT: Color("#41a6f6"),
}

const SCARF_HUD_SHADER_PATH: String = "res://shaders/cb_scarf_hud_bar.gdshader"
const CONTRACT_CARD_SHADER_PATH: String = "res://shaders/cb_contract_card.gdshader"
const HEART_EMPTY_TEX_PATH: String = "res://assets/ui/hearth.png"
const HEART_FULL_TEX_PATH: String = "res://assets/ui/hearth_full.png"
const BEACON_EMPTY_TEX_PATH: String = "res://assets/ui/beacon_empty.png"
const BEACON_FULL_TEX_PATH: String = "res://assets/ui/beacon_full.png"
const ROMB_EMPTY_TEX_PATH: String = "res://assets/ui/emty_romb.png"
const ROMB_FULL_TEX_PATH: String = "res://assets/ui/romb_full.png"

var _hud_margin: MarginContainer = null
var _hp_box: Control = null
var _scarf_bar: ColorRect = null
var _scarf_mat: ShaderMaterial = null
var _scarf_tween: Tween = null
var _scarf_flash_tween: Tween = null
var _last_hp: int = -1
var _last_max_hp: int = -1
var _sacrifice_preview_cost: int = 0
var _sacrifice_signing_active: bool = false
var _sacrifice_fade_tween: Tween = null
var _hp_hearts_box: HBoxContainer = null
var _heart_slots: Array[Dictionary] = []
var _heart_empty_tex: Texture2D = null
var _heart_empty_red_tex: Texture2D = null
var _heart_full_tex: Texture2D = null
var _heart_full_red_tex: Texture2D = null
var _beacon_empty_tex: Texture2D = null
var _beacon_full_tex: Texture2D = null
var _romb_empty_tex: Texture2D = null
var _romb_full_tex: Texture2D = null
var _nav_row: HBoxContainer = null
var _nav_beacons_box: HBoxContainer = null
var _goal_label: Label = null
var _tab_hint_label: Label = null
var _seals_box: HBoxContainer = null
var _mind_layer: CanvasLayer = null
var _mind_panel: PanelContainer = null
var _mind_label: Label = null
var _mind_visible: bool = false
var _contracts_peek_panel: PanelContainer = null
var _contracts_peek_label: Label = null
var _contracts_list_box: VBoxContainer = null
var _contracts_drawer_tween: Tween = null
var _contracts_drawer_mat: ShaderMaterial = null
var _contract_tooltip: PanelContainer = null
var _tooltip_title_label: Label = null
var _tooltip_body_rtl: RichTextLabel = null
var _tooltip_mat: ShaderMaterial = null
var _last_state_ref: CBWorldState = null
var _camera: Camera3D = null
var _goal_arrow_root: Control = null
var _goal_arrow_outline: Polygon2D = null
var _goal_arrow_poly: Polygon2D = null
var _goal_arrow_icon: Label = null
var _arrow_pulse_t: float = 0.0
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_tween: Tween = null


func _ready() -> void:
	ensure_ui()


func set_camera(cam: Camera3D) -> void:
	_camera = cam


func _process(delta: float) -> void:
	_update_goal_arrow(delta)
	_update_heart_shake()


func ensure_ui() -> void:
	if _hp_hearts_box != null:
		return
	layer = 5
	if _heart_empty_tex == null:
		_heart_empty_tex = _recolor_ui_icon(HEART_EMPTY_TEX_PATH, Color("#41a6f6"))
	if _heart_empty_red_tex == null:
		_heart_empty_red_tex = _recolor_ui_icon(HEART_EMPTY_TEX_PATH, Color("#e6482e"))
	if _heart_full_tex == null:
		_heart_full_tex = _recolor_ui_icon(HEART_FULL_TEX_PATH, Color("#41a6f6"))
	if _heart_full_red_tex == null:
		_heart_full_red_tex = _recolor_ui_icon(HEART_FULL_TEX_PATH, Color("#e6482e"))
	if _beacon_empty_tex == null:
		_beacon_empty_tex = _recolor_ui_icon(BEACON_EMPTY_TEX_PATH, Color("#73eff7"))
	if _beacon_full_tex == null:
		_beacon_full_tex = _recolor_ui_icon(BEACON_FULL_TEX_PATH, Color("#73eff7"))
	if _romb_empty_tex == null:
		_romb_empty_tex = _recolor_ui_icon(ROMB_EMPTY_TEX_PATH, Color("#73eff7"))
	if _romb_full_tex == null:
		_romb_full_tex = _recolor_ui_icon(ROMB_FULL_TEX_PATH, Color("#73eff7"))

	_hud_margin = MarginContainer.new()
	_hud_margin.name = "HudMargin"
	_hud_margin.theme = CBUiFonts.get_shared_theme()
	_hud_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_margin.add_theme_constant_override("margin_left", 24)
	_hud_margin.add_theme_constant_override("margin_top", 18)
	_hud_margin.add_theme_constant_override("margin_right", 24)
	_hud_margin.add_theme_constant_override("margin_bottom", 18)
	add_child(_hud_margin)

	var top_bar := HBoxContainer.new()
	top_bar.name = "TopCorners"
	top_bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_margin.add_child(top_bar)

	_hp_box = Control.new()
	_hp_box.name = "HpScarfBox"
	_hp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_box.custom_minimum_size = Vector2(320.0, 58.0)
	_hp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(_hp_box)

	_scarf_bar = ColorRect.new()
	_scarf_bar.name = "ScarfHpBar"
	_scarf_bar.position = Vector2(0.0, 8.0)
	_scarf_bar.size = Vector2(300.0, 44.0)
	_scarf_bar.color = Color.WHITE
	_scarf_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SCARF_HUD_SHADER_PATH):
		_scarf_mat = ShaderMaterial.new()
		_scarf_mat.shader = load(SCARF_HUD_SHADER_PATH) as Shader
		_scarf_mat.set_shader_parameter("u_fill_ratio", 1.0)
		_scarf_mat.set_shader_parameter("u_flash_amount", 0.0)
		_scarf_mat.set_shader_parameter("u_palette_tex", CBHeroVisuals.get_hero_lut_texture())
		_scarf_mat.set_shader_parameter("u_palette_size", float(CBHeroVisuals.HERO_NORMAL_LUT_COLORS.size()))
		_scarf_bar.material = _scarf_mat
	_hp_box.add_child(_scarf_bar)

	_hp_hearts_box = HBoxContainer.new()
	_hp_hearts_box.name = "HpHeartsBox"
	_hp_hearts_box.position = Vector2(10.0, 12.0)
	_hp_hearts_box.size = Vector2(380.0, 38.0)
	_hp_hearts_box.add_theme_constant_override("separation", 6)
	_hp_hearts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_box.add_child(_hp_hearts_box)

	var right_col := VBoxContainer.new()
	right_col.name = "TopRightCol"
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_theme_constant_override("separation", 6)
	top_bar.add_child(right_col)

	_tab_hint_label = Label.new()
	_tab_hint_label.name = "TabHintLabel"
	_tab_hint_label.text = CBLocale.pick("[TAB] Контракты", "[TAB] Contracts")
	_tab_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tab_hint_label.add_theme_font_size_override("font_size", 12)
	_tab_hint_label.add_theme_color_override("font_color", Color("#cfc6b8"))
	_tab_hint_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_tab_hint_label.add_theme_constant_override("shadow_offset_x", 1)
	_tab_hint_label.add_theme_constant_override("shadow_offset_y", 2)
	right_col.add_child(_tab_hint_label)

	_seals_box = HBoxContainer.new()
	_seals_box.name = "ContractSeals"
	_seals_box.alignment = BoxContainer.ALIGNMENT_END
	_seals_box.add_theme_constant_override("separation", 8)
	_seals_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(_seals_box)

	var bottom_nav_wrap := VBoxContainer.new()
	bottom_nav_wrap.name = "BottomRightNav"
	bottom_nav_wrap.alignment = BoxContainer.ALIGNMENT_END
	bottom_nav_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_nav_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_margin.add_child(bottom_nav_wrap)

	_nav_row = HBoxContainer.new()
	_nav_row.name = "BottomRightNavRow"
	_nav_row.alignment = BoxContainer.ALIGNMENT_END
	_nav_row.add_theme_constant_override("separation", 10)
	_nav_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_nav_wrap.add_child(_nav_row)

	_nav_beacons_box = HBoxContainer.new()
	_nav_beacons_box.name = "NavBeaconIcons"
	_nav_beacons_box.alignment = BoxContainer.ALIGNMENT_END
	_nav_beacons_box.add_theme_constant_override("separation", 4)
	_nav_beacons_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_row.add_child(_nav_beacons_box)

	_goal_label = Label.new()
	_goal_label.name = "GoalLabel"
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_goal_label.add_theme_font_size_override("font_size", 16)
	_goal_label.add_theme_color_override("font_color", Color("#73eff7"))
	_goal_label.add_theme_color_override("font_outline_color", Color("#0f0b22"))
	_goal_label.add_theme_constant_override("outline_size", 3)
	_goal_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_goal_label.add_theme_constant_override("shadow_offset_x", 2)
	_goal_label.add_theme_constant_override("shadow_offset_y", 2)
	_nav_row.add_child(_goal_label)

	_goal_arrow_root = Control.new()
	_goal_arrow_root.name = "GoalArrow"
	_goal_arrow_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_arrow_root.visible = false
	add_child(_goal_arrow_root)

	_goal_arrow_outline = Polygon2D.new()
	_goal_arrow_outline.name = "Outline"
	_goal_arrow_outline.color = Color(0.06, 0.05, 0.08, 0.92)
	_goal_arrow_outline.polygon = PackedVector2Array([
		Vector2(18.0, 0.0),
		Vector2(-12.0, -13.0),
		Vector2(-6.0, 0.0),
		Vector2(-12.0, 13.0),
	])
	_goal_arrow_root.add_child(_goal_arrow_outline)

	_goal_arrow_poly = Polygon2D.new()
	_goal_arrow_poly.name = "Chevron"
	_goal_arrow_poly.color = CBPalette.PORTAL_NEXT
	_goal_arrow_poly.polygon = PackedVector2Array([
		Vector2(14.0, 0.0),
		Vector2(-9.0, -9.0),
		Vector2(-4.0, 0.0),
		Vector2(-9.0, 9.0),
	])
	_goal_arrow_root.add_child(_goal_arrow_poly)

	_goal_arrow_icon = Label.new()
	_goal_arrow_icon.name = "GoalIcon"
	_goal_arrow_icon.text = "◆"
	_goal_arrow_icon.custom_minimum_size = Vector2(20.0, 24.0)
	_goal_arrow_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal_arrow_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goal_arrow_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_arrow_icon.add_theme_font_size_override("font_size", 16)
	_goal_arrow_icon.add_theme_color_override("font_color", CBPalette.PORTAL_NEXT)
	_goal_arrow_icon.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_goal_arrow_icon.add_theme_constant_override("shadow_offset_x", 1)
	_goal_arrow_icon.add_theme_constant_override("shadow_offset_y", 1)
	_goal_arrow_root.add_child(_goal_arrow_icon)

	_mind_layer = CanvasLayer.new()
	_mind_layer.name = "MindOverlayLayer"
	_mind_layer.layer = 10
	add_child(_mind_layer)

	_mind_panel = PanelContainer.new()
	_mind_panel.name = "MindOverlayPanel"
	_mind_panel.theme = CBUiFonts.get_shared_theme()
	_mind_panel.visible = false
	_mind_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mind_panel.position = Vector2(24.0, 56.0)
	var m_style := StyleBoxFlat.new()
	m_style.bg_color = Color(0.08, 0.07, 0.13, 0.86)
	m_style.border_color = Color("#a25ddc")
	m_style.set_border_width_all(1)
	m_style.set_corner_radius_all(6)
	m_style.content_margin_left = 10
	m_style.content_margin_right = 10
	m_style.content_margin_top = 6
	m_style.content_margin_bottom = 6
	_mind_panel.add_theme_stylebox_override("panel", m_style)
	_mind_layer.add_child(_mind_panel)

	_mind_label = Label.new()
	_mind_label.name = "MindOverlayLabel"
	_mind_label.add_theme_font_size_override("font_size", 14)
	_mind_label.add_theme_color_override("font_color", Color("#cfc6b8"))
	_mind_panel.add_child(_mind_label)

	_contracts_peek_panel = PanelContainer.new()
	_contracts_peek_panel.name = "ContractsPeekPanel"
	_contracts_peek_panel.theme = CBUiFonts.get_shared_theme()
	_contracts_peek_panel.visible = false
	_contracts_peek_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_contracts_peek_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_contracts_peek_panel.offset_left = 40.0
	_contracts_peek_panel.offset_right = 460.0
	_contracts_peek_panel.offset_top = 82.0
	_contracts_peek_panel.offset_bottom = 450.0
	var cp_style := StyleBoxFlat.new()
	cp_style.bg_color = Color("#362630")
	cp_style.content_margin_left = 18
	cp_style.content_margin_right = 18
	cp_style.content_margin_top = 16
	cp_style.content_margin_bottom = 18
	_contracts_peek_panel.add_theme_stylebox_override("panel", cp_style)
	if ResourceLoader.exists(CONTRACT_CARD_SHADER_PATH):
		_contracts_drawer_mat = ShaderMaterial.new()
		_contracts_drawer_mat.shader = load(CONTRACT_CARD_SHADER_PATH) as Shader
		_contracts_drawer_mat.set_shader_parameter("u_card_size", Vector2(420.0, 368.0))
		_contracts_drawer_mat.set_shader_parameter("u_pixel_size", 3.0)
		_contracts_drawer_mat.set_shader_parameter("u_seed", 17.0)
		_contracts_drawer_mat.set_shader_parameter("u_tear_strength", 1.0)
		_contracts_drawer_mat.set_shader_parameter("u_outline_strength", 0.8)
		_contracts_drawer_mat.set_shader_parameter("u_outline_color", Color("#f4b41b"))
		_contracts_peek_panel.material = _contracts_drawer_mat
	_contracts_peek_panel.resized.connect(func() -> void:
		if _contracts_drawer_mat != null and _contracts_peek_panel != null:
			_contracts_drawer_mat.set_shader_parameter("u_card_size", _contracts_peek_panel.size)
	)
	add_child(_contracts_peek_panel)

	var drawer_vbox := VBoxContainer.new()
	drawer_vbox.name = "ContractsDrawerVBox"
	drawer_vbox.add_theme_constant_override("separation", 6)
	drawer_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	_contracts_peek_panel.add_child(drawer_vbox)

	_contracts_peek_label = Label.new()
	_contracts_peek_label.name = "ContractsPeekLabel"
	_contracts_peek_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contracts_peek_label.add_theme_font_size_override("font_size", 12)
	_contracts_peek_label.add_theme_color_override("font_color", Color("#f4b41b"))
	drawer_vbox.add_child(_contracts_peek_label)

	_contracts_list_box = VBoxContainer.new()
	_contracts_list_box.name = "ContractsListBox"
	_contracts_list_box.add_theme_constant_override("separation", 6)
	_contracts_list_box.mouse_filter = Control.MOUSE_FILTER_PASS
	drawer_vbox.add_child(_contracts_list_box)

	_contract_tooltip = PanelContainer.new()
	_contract_tooltip.name = "ContractTornTooltip"
	_contract_tooltip.theme = CBUiFonts.get_shared_theme()
	_contract_tooltip.visible = false
	_contract_tooltip.z_index = 40
	_contract_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contract_tooltip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_contract_tooltip.offset_left = -784.0
	_contract_tooltip.offset_right = -454.0
	_contract_tooltip.offset_top = 82.0
	_contract_tooltip.offset_bottom = 282.0
	var tt_style := StyleBoxFlat.new()
	tt_style.bg_color = Color("#362630")
	tt_style.content_margin_left = 18
	tt_style.content_margin_right = 18
	tt_style.content_margin_top = 14
	tt_style.content_margin_bottom = 16
	_contract_tooltip.add_theme_stylebox_override("panel", tt_style)
	if ResourceLoader.exists(CONTRACT_CARD_SHADER_PATH):
		_tooltip_mat = ShaderMaterial.new()
		_tooltip_mat.shader = load(CONTRACT_CARD_SHADER_PATH) as Shader
		_tooltip_mat.set_shader_parameter("u_card_size", Vector2(330.0, 200.0))
		_tooltip_mat.set_shader_parameter("u_pixel_size", 3.0)
		_tooltip_mat.set_shader_parameter("u_seed", 42.0)
		_tooltip_mat.set_shader_parameter("u_tear_strength", 1.0)
		_tooltip_mat.set_shader_parameter("u_outline_strength", 0.75)
		_tooltip_mat.set_shader_parameter("u_outline_color", Color("#f4b41b"))
		_contract_tooltip.material = _tooltip_mat
	_contract_tooltip.resized.connect(func() -> void:
		if _tooltip_mat != null and _contract_tooltip != null:
			_tooltip_mat.set_shader_parameter("u_card_size", _contract_tooltip.size)
	)
	add_child(_contract_tooltip)

	var tt_vbox := VBoxContainer.new()
	tt_vbox.add_theme_constant_override("separation", 6)
	tt_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contract_tooltip.add_child(tt_vbox)

	_tooltip_title_label = Label.new()
	_tooltip_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_title_label.add_theme_font_size_override("font_size", 12)
	_tooltip_title_label.add_theme_color_override("font_color", Color("#fff4e4"))
	_tooltip_title_label.add_theme_color_override("font_outline_color", Color("#120c18"))
	_tooltip_title_label.add_theme_constant_override("outline_size", 3)
	tt_vbox.add_child(_tooltip_title_label)

	_tooltip_body_rtl = RichTextLabel.new()
	_tooltip_body_rtl.bbcode_enabled = true
	_tooltip_body_rtl.fit_content = true
	_tooltip_body_rtl.scroll_active = false
	_tooltip_body_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_body_rtl.add_theme_font_size_override("normal_font_size", 11)
	_tooltip_body_rtl.add_theme_color_override("default_color", Color("#efe6d8"))
	_tooltip_body_rtl.add_theme_color_override("font_outline_color", Color("#120c18"))
	_tooltip_body_rtl.add_theme_constant_override("outline_size", 3)
	_tooltip_body_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tt_vbox.add_child(_tooltip_body_rtl)


func sync_state(state: CBWorldState, biome_display_name: String) -> void:
	ensure_ui()
	_last_state_ref = state
	if state.stage == CBTypes.Stage.MAIN_MENU:
		_hud_margin.visible = false
		return
	_hud_margin.visible = true
	if state.stage != CBTypes.Stage.CONTRACT_TABLE or (_last_max_hp > 0 and state.player_max_hp != _last_max_hp):
		_sacrifice_signing_active = false
		_sacrifice_preview_cost = 0
		if _sacrifice_fade_tween != null and is_instance_valid(_sacrifice_fade_tween):
			_sacrifice_fade_tween.kill()
			_sacrifice_fade_tween = null
	_refresh_hp_hearts(state)

	var target_ratio: float = clampf(float(state.player_hp) / maxf(1.0, float(state.player_max_hp)), 0.0, 1.0)
	if _scarf_bar != null:
		var bar_w: float = clampf(float(state.player_max_hp) * 44.0 + 48.0, 220.0, 420.0)
		_scarf_bar.size.x = bar_w
	if _scarf_mat != null:
		var took_dmg: bool = (_last_hp > 0 and state.player_hp < _last_hp)
		if is_inside_tree() and DisplayServer.get_name() != "headless":
			if _scarf_tween != null and is_instance_valid(_scarf_tween):
				_scarf_tween.kill()
			_scarf_tween = create_tween()
			var cur_r: float = float(_scarf_mat.get_shader_parameter("u_fill_ratio"))
			_scarf_tween.tween_method(func(v: float) -> void:
				if _scarf_mat != null:
					_scarf_mat.set_shader_parameter("u_fill_ratio", v)
			, cur_r, target_ratio, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if took_dmg:
				if _scarf_flash_tween != null and is_instance_valid(_scarf_flash_tween):
					_scarf_flash_tween.kill()
				_scarf_mat.set_shader_parameter("u_flash_amount", 1.0)
				_scarf_flash_tween = create_tween()
				_scarf_flash_tween.tween_method(func(v: float) -> void:
					if _scarf_mat != null:
						_scarf_mat.set_shader_parameter("u_flash_amount", v)
				, 1.0, 0.0, 0.30)
			elif _scarf_flash_tween == null or not is_instance_valid(_scarf_flash_tween) or not _scarf_flash_tween.is_running():
				_scarf_mat.set_shader_parameter("u_flash_amount", 0.0)
		else:
			_scarf_mat.set_shader_parameter("u_fill_ratio", target_ratio)
			_scarf_mat.set_shader_parameter("u_flash_amount", 0.0)
	_last_hp = state.player_hp
	_last_max_hp = state.player_max_hp

	_sync_contract_seals(state)

	if state.stage == CBTypes.Stage.BOSS_FIGHT:
		_goal_label.visible = true
		_sync_nav_icons(state.boss_beacons_claimed, state.boss_beacons_required, false, state.boss_beacons_required > 0)
		_goal_label.text = CBLocale.pick("ЧЕРТОГ ЛИЧА · ФАЗА %d/5" % state.boss_phase, "LICH SANCTUM · PHASE %d/5" % state.boss_phase)
		return

	if state.stage != CBTypes.Stage.ON_GAME:
		_goal_label.visible = false
		_goal_label.text = ""
		_sync_nav_icons(0, 0, false, false)
		return

	_goal_label.visible = true
	var portal_open: bool = state.beacons_claimed >= state.beacons_required
	_sync_nav_icons(state.beacons_claimed, state.beacons_required, portal_open, true)
	_goal_label.text = "%s · %d" % [biome_display_name, state.round_index]


func _sync_nav_icons(claimed: int, required: int, portal_open: bool, show_portal: bool) -> void:
	if _nav_beacons_box == null:
		return
	for ch: Node in _nav_beacons_box.get_children():
		_nav_beacons_box.remove_child(ch)
		ch.free()
	for i: int in range(required):
		var icon := TextureRect.new()
		icon.texture = _romb_full_tex if i < claimed else _romb_empty_tex
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(24.0, 24.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_nav_beacons_box.add_child(icon)
	if show_portal:
		var portal_icon := TextureRect.new()
		portal_icon.texture = _beacon_full_tex if portal_open else _beacon_empty_tex
		portal_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portal_icon.custom_minimum_size = Vector2(24.0, 24.0)
		portal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portal_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portal_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_nav_beacons_box.add_child(portal_icon)


func _sync_contract_seals(state: CBWorldState) -> void:
	for ch: Node in _seals_box.get_children():
		_seals_box.remove_child(ch)
		ch.free()
	if state == null or state.rules == null:
		return
	for sc: CBContractDef in state.rules.signed_contracts:
		var seal := ColorRect.new()
		seal.custom_minimum_size = Vector2(18.0, 18.0)
		seal.color = SEAL_COLORS.get(sc.contract_class, Color("#a25ddc")) as Color
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_seals_box.add_child(seal)


func set_sacrifice_preview_cost(cost: int) -> void:
	if _sacrifice_signing_active:
		return
	var clamped: int = maxi(0, cost)
	if _sacrifice_preview_cost == clamped:
		return
	_sacrifice_preview_cost = clamped
	if _last_state_ref != null and _hp_hearts_box != null:
		_refresh_hp_hearts(_last_state_ref)


func start_sacrifice_signing(cost: int) -> void:
	var clamped: int = maxi(0, cost)
	_sacrifice_preview_cost = clamped
	_sacrifice_signing_active = clamped > 0
	if _sacrifice_fade_tween != null and is_instance_valid(_sacrifice_fade_tween):
		_sacrifice_fade_tween.kill()
		_sacrifice_fade_tween = null
	if _last_state_ref != null and _hp_hearts_box != null:
		_refresh_hp_hearts(_last_state_ref)
	if not _sacrifice_signing_active or _last_state_ref == null:
		return
	var sac_count: int = clampi(_sacrifice_preview_cost, 0, _last_state_ref.player_max_hp)
	var sac_start: int = _last_state_ref.player_max_hp - sac_count
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_sacrifice_fade_tween = create_tween().set_parallel(true)
		for i: int in range(sac_start, _last_state_ref.player_max_hp):
			if i >= 0 and i < _heart_slots.size():
				var img: TextureRect = _heart_slots[i].get("img") as TextureRect
				if img != null and is_instance_valid(img):
					img.position = Vector2.ZERO
					_sacrifice_fade_tween.tween_property(img, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
					_sacrifice_fade_tween.tween_property(img, "scale", Vector2(0.65, 0.65), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func cancel_sacrifice_signing() -> void:
	_sacrifice_signing_active = false
	if _sacrifice_fade_tween != null and is_instance_valid(_sacrifice_fade_tween):
		_sacrifice_fade_tween.kill()
		_sacrifice_fade_tween = null
	if _last_state_ref != null and _hp_hearts_box != null:
		_refresh_hp_hearts(_last_state_ref)


func _update_heart_shake() -> void:
	if _heart_slots.is_empty():
		return
	var should_shake: bool = (_sacrifice_preview_cost > 0 and not _sacrifice_signing_active and _last_state_ref != null)
	var sac_start: int = -1
	var max_hp: int = 0
	if should_shake:
		max_hp = _last_state_ref.player_max_hp
		var sac_count: int = clampi(_sacrifice_preview_cost, 0, max_hp)
		sac_start = max_hp - sac_count
	for i: int in range(_heart_slots.size()):
		var img: TextureRect = _heart_slots[i].get("img") as TextureRect
		if img == null or not is_instance_valid(img):
			continue
		if should_shake and i >= sac_start and i < max_hp:
			img.position = Vector2(randf_range(-2.2, 2.2), randf_range(-2.2, 2.2))
		else:
			if not _sacrifice_signing_active:
				img.position = Vector2.ZERO


func _refresh_hp_hearts(state: CBWorldState) -> void:
	if _hp_hearts_box == null or state == null:
		return
	if _heart_slots.size() != state.player_max_hp:
		for ch: Node in _hp_hearts_box.get_children():
			_hp_hearts_box.remove_child(ch)
			ch.free()
		_heart_slots.clear()
		for i: int in range(state.player_max_hp):
			var slot := Control.new()
			slot.name = "HeartSlot_%d" % i
			slot.custom_minimum_size = Vector2(34.0, 34.0)
			slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var img := TextureRect.new()
			img.name = "HeartImg"
			img.size = Vector2(34.0, 34.0)
			img.pivot_offset = Vector2(17.0, 17.0)
			img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			img.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(img)
			_hp_hearts_box.add_child(slot)
			_heart_slots.append({"slot": slot, "img": img})

	var sac_count: int = clampi(_sacrifice_preview_cost, 0, state.player_max_hp)
	var sac_start: int = state.player_max_hp - sac_count
	for i: int in range(state.player_max_hp):
		var img: TextureRect = _heart_slots[i].get("img") as TextureRect
		if img == null or not is_instance_valid(img):
			continue
		var is_full: bool = i < state.player_hp
		var is_sac: bool = sac_count > 0 and i >= sac_start
		if is_sac:
			if is_full:
				img.texture = _heart_full_red_tex if _heart_full_red_tex != null else _heart_full_tex
			else:
				img.texture = _heart_empty_red_tex if _heart_empty_red_tex != null else _heart_empty_tex
			if not _sacrifice_signing_active:
				img.modulate = Color.WHITE
				img.scale = Vector2.ONE
		else:
			img.texture = _heart_full_tex if is_full else _heart_empty_tex
			img.modulate = Color.WHITE
			img.scale = Vector2.ONE
			img.position = Vector2.ZERO


static func _recolor_ui_icon(path: String, replace_col: Color) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var src: Texture2D = load(path) as Texture2D
	if src == null:
		return null
	var img: Image = src.get_image()
	if img == null or img.is_empty():
		return src
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var out: Image = img.duplicate() as Image
	var target_v: float = float(0xB9) / 255.0
	for y: int in range(out.get_height()):
		for x: int in range(out.get_width()):
			var c: Color = out.get_pixel(x, y)
			if c.a > 0.01 and absf(c.r - target_v) < 0.04 and absf(c.g - target_v) < 0.04 and absf(c.b - target_v) < 0.04:
				out.set_pixel(x, y, Color(replace_col.r, replace_col.g, replace_col.b, c.a))
	return ImageTexture.create_from_image(out)


func set_contracts_peek_visible(is_visible: bool) -> void:
	ensure_ui()
	if _contracts_drawer_tween != null and is_instance_valid(_contracts_drawer_tween):
		_contracts_drawer_tween.kill()
		_contracts_drawer_tween = null
	if not is_visible and _contract_tooltip != null:
		_contract_tooltip.visible = false
	if is_visible:
		_rebuild_contracts_drawer_list()
		_contracts_peek_panel.visible = true
		if is_inside_tree() and DisplayServer.get_name() != "headless":
			_contracts_drawer_tween = create_tween().set_parallel(true)
			_contracts_drawer_tween.tween_property(_contracts_peek_panel, "offset_left", -444.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_contracts_drawer_tween.tween_property(_contracts_peek_panel, "offset_right", -24.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_contracts_peek_panel.offset_left = -444.0
			_contracts_peek_panel.offset_right = -24.0
	else:
		if is_inside_tree() and DisplayServer.get_name() != "headless" and _contracts_peek_panel.visible:
			_contracts_drawer_tween = create_tween().set_parallel(true)
			_contracts_drawer_tween.tween_property(_contracts_peek_panel, "offset_left", 40.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_contracts_drawer_tween.tween_property(_contracts_peek_panel, "offset_right", 460.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_contracts_drawer_tween.chain().tween_callback(func() -> void:
				if _contracts_peek_panel != null:
					_contracts_peek_panel.visible = false
			)
		else:
			_contracts_peek_panel.offset_left = 40.0
			_contracts_peek_panel.offset_right = 460.0
			_contracts_peek_panel.visible = false


func _rebuild_contracts_drawer_list() -> void:
	if _contracts_list_box == null:
		return
	for ch: Node in _contracts_list_box.get_children():
		_contracts_list_box.remove_child(ch)
		ch.free()
	var count: int = 0
	if _last_state_ref != null and _last_state_ref.rules != null:
		count = _last_state_ref.rules.signed_contracts.size()
	_contracts_peek_label.text = CBLocale.pick("[TAB] КОНТРАКТЫ (%d):" % count, "[TAB] CONTRACTS (%d):" % count)
	if count == 0:
		var empty_lbl := Label.new()
		empty_lbl.text = CBLocale.pick("Нет подписанных контрактов", "No signed contracts")
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", Color("#948c84"))
		_contracts_list_box.add_child(empty_lbl)
		return
	for sc: CBContractDef in _last_state_ref.rules.signed_contracts:
		var cls_col: Color = SEAL_COLORS.get(sc.contract_class, Color("#a25ddc")) as Color
		var row_btn := Button.new()
		row_btn.text = ""
		row_btn.custom_minimum_size = Vector2(0.0, 34.0)
		var row_style := StyleBoxFlat.new()
		row_style.bg_color = Color(0.16, 0.11, 0.18, 0.78)
		row_style.set_corner_radius_all(4)
		row_style.content_margin_left = 10
		row_style.content_margin_right = 10
		row_btn.add_theme_stylebox_override("normal", row_style)
		var hover_style := row_style.duplicate() as StyleBoxFlat
		hover_style.bg_color = Color(0.26, 0.18, 0.28, 0.92)
		row_btn.add_theme_stylebox_override("hover", hover_style)

		var row_hbox := HBoxContainer.new()
		row_hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		row_hbox.offset_left = 10.0
		row_hbox.offset_right = -10.0
		row_hbox.add_theme_constant_override("separation", 8)
		row_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(row_hbox)

		var dot_center := CenterContainer.new()
		dot_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hbox.add_child(dot_center)

		var pixel_dot := ColorRect.new()
		pixel_dot.custom_minimum_size = Vector2(8.0, 8.0)
		pixel_dot.color = cls_col
		pixel_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot_center.add_child(pixel_dot)

		var title_lbl := Label.new()
		title_lbl.text = sc.get_localized_title()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_lbl.clip_text = true
		title_lbl.add_theme_font_size_override("font_size", 11)
		title_lbl.add_theme_color_override("font_color", Color("#f4f0ea"))
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hbox.add_child(title_lbl)

		row_btn.mouse_entered.connect(_on_contract_row_hovered.bind(sc, row_btn))
		row_btn.mouse_exited.connect(_on_contract_row_unhovered)
		_contracts_list_box.add_child(row_btn)


func _on_contract_row_hovered(cdef: CBContractDef, row_btn: Control) -> void:
	if _contract_tooltip == null or cdef == null:
		return
	_tooltip_title_label.text = cdef.get_localized_title()
	var ben: String = cdef.get_localized_benefit()
	var cst: String = cdef.get_localized_cost()
	if ben.is_empty() and not cst.is_empty():
		_tooltip_body_rtl.text = "[color=#ff4558]%s[/color]" % cst
	elif cst.is_empty():
		_tooltip_body_rtl.text = ben
	else:
		var but_lbl: String = CBLocale.pick("НО", "BUT")
		_tooltip_body_rtl.text = "[color=#3ce06e]+ %s[/color]\n[color=#ff4558]%s: %s[/color]" % [ben, but_lbl, cst]
	var row_y: float = row_btn.global_position.y if row_btn != null and row_btn.is_inside_tree() else 82.0
	_contract_tooltip.offset_top = maxf(24.0, row_y - 8.0)
	_contract_tooltip.offset_bottom = _contract_tooltip.offset_top + 188.0
	if _tooltip_mat != null:
		_tooltip_mat.set_shader_parameter("u_seed", float(posmod(cdef.id.hash(), 997)) * 0.37)
	_contract_tooltip.visible = true


func _on_contract_row_unhovered() -> void:
	if _contract_tooltip != null:
		_contract_tooltip.visible = false


func set_hud_combat_visible(is_visible: bool) -> void:
	ensure_ui()
	if _hud_margin != null:
		_hud_margin.visible = is_visible


func toggle_mind_overlay() -> bool:
	ensure_ui()
	_mind_visible = not _mind_visible
	_mind_panel.visible = _mind_visible
	return _mind_visible


func sync_mind_state(state: CBWorldState) -> void:
	ensure_ui()
	if _mind_label == null or state == null or state.mind == null:
		return
	var text: String = state.mind.format_debug_summary(state)
	var meta: CBMetaMemory = state.meta
	if meta != null:
		var dlg: String = CBLichNarrativeEngine.last_matched_rule_id
		if dlg.is_empty():
			dlg = "-"
		text += "\nMETA: boots=%d runs=%d deaths=%d erases=%d | DLG=%s" % [
			meta.boot_count,
			meta.runs_started,
			meta.deaths_total,
			meta.erase_attempts,
			dlg,
		]
	_mind_label.text = text


func show_achievement_toast(title: String, desc: String) -> void:
	ensure_toast_ui()
	var body: String = title
	if not desc.is_empty():
		body += "\n" + desc
	_toast_label.text = CBLocale.pick("ДОСТИЖЕНИЕ\n", "ACHIEVEMENT\n") + body
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	if _toast_tween != null and is_instance_valid(_toast_tween):
		_toast_tween.kill()
		_toast_tween = null
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.3)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(func() -> void:
		if _toast_panel != null:
			_toast_panel.visible = false
	)


func ensure_toast_ui() -> void:
	if _toast_panel != null:
		return
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "AchievementToast"
	_toast_panel.theme = CBUiFonts.get_shared_theme()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_toast_panel.offset_left = -464.0
	_toast_panel.offset_right = -24.0
	_toast_panel.offset_top = -176.0
	_toast_panel.offset_bottom = -64.0
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast_panel.visible = false
	_toast_panel.z_index = 60
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.13, 0.94)
	style.border_color = Color("#f4b41b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_toast_panel.add_theme_stylebox_override("panel", style)
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.name = "AchievementToastLabel"
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", Color("#f4b41b"))
	_toast_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_toast_label.add_theme_constant_override("shadow_offset_x", 1)
	_toast_label.add_theme_constant_override("shadow_offset_y", 1)
	_toast_panel.add_child(_toast_label)


func has_bottom_toast() -> bool:
	return false


func _update_goal_arrow(delta: float) -> void:
	if _goal_arrow_root == null:
		return
	if (
		_last_state_ref == null
		or not _last_state_ref.has_active_goal
		or _camera == null
		or not is_instance_valid(_camera)
		or not _camera.is_inside_tree()
		or _hud_margin == null
		or not _hud_margin.visible
	):
		_goal_arrow_root.visible = false
		return
	var st: CBTypes.Stage = _last_state_ref.stage
	if st != CBTypes.Stage.ON_GAME and st != CBTypes.Stage.TUTORIAL and st != CBTypes.Stage.SCRIPTED_SCENARIO:
		_goal_arrow_root.visible = false
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		_goal_arrow_root.visible = false
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		_goal_arrow_root.visible = false
		return

	var goal_world := Vector3(float(_last_state_ref.active_goal_pos.x), 0.55, float(_last_state_ref.active_goal_pos.y))
	var is_behind: bool = _camera.is_position_behind(goal_world)
	var screen_pos: Vector2 = _camera.unproject_position(goal_world)
	var margin: float = 36.0
	if (
		not is_behind
		and screen_pos.x >= margin
		and screen_pos.x <= vp_size.x - margin
		and screen_pos.y >= margin
		and screen_pos.y <= vp_size.y - margin
	):
		_goal_arrow_root.visible = false
		return

	_goal_arrow_root.visible = true
	var center: Vector2 = vp_size * 0.5
	var dir_vec: Vector2 = screen_pos - center
	if is_behind:
		dir_vec = -dir_vec
	if dir_vec.length_squared() < 0.001:
		dir_vec = Vector2.RIGHT
	var dir_n: Vector2 = dir_vec.normalized()
	var half_w: float = maxf(1.0, center.x - margin)
	var half_h: float = maxf(1.0, center.y - margin)
	var tx: float = half_w / maxf(0.0001, absf(dir_n.x))
	var ty: float = half_h / maxf(0.0001, absf(dir_n.y))
	var t_edge: float = minf(tx, ty)

	_goal_arrow_root.position = center + dir_n * t_edge
	var ang: float = dir_n.angle()
	_goal_arrow_outline.rotation = ang
	_goal_arrow_poly.rotation = ang
	_goal_arrow_icon.position = -dir_n * 22.0 - Vector2(10.0, 12.0)

	var is_skip: bool = (_last_state_ref.active_goal_tile_type == CBTypes.TileType.SKIP_PORTAL)
	var is_portal: bool = is_skip or (_last_state_ref.active_goal_tile_type == CBTypes.TileType.NEXT_ROUND_PORTAL)
	var arrow_col: Color = CBPalette.PORTAL_SKIP if is_skip else CBPalette.PORTAL_NEXT
	_goal_arrow_poly.color = arrow_col
	_goal_arrow_icon.add_theme_color_override("font_color", arrow_col)
	_goal_arrow_icon.text = "◉" if is_portal else "◆"

	_arrow_pulse_t += delta
	var sc: float = 1.0 + sin(_arrow_pulse_t * 5.0) * 0.08
	_goal_arrow_root.scale = Vector2(sc, sc)
