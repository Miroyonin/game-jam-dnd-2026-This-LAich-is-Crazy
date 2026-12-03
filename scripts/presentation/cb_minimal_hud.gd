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

var _hud_margin: MarginContainer = null
var _hp_label: Label = null
var _goal_label: Label = null
var _seals_box: HBoxContainer = null
var _mind_layer: CanvasLayer = null
var _mind_panel: PanelContainer = null
var _mind_label: Label = null
var _mind_visible: bool = false
var _contracts_peek_panel: PanelContainer = null
var _contracts_peek_label: Label = null
var _last_state_ref: CBWorldState = null


func _ready() -> void:
	ensure_ui()


func ensure_ui() -> void:
	if _hp_label != null:
		return

	_hud_margin = MarginContainer.new()
	_hud_margin.name = "HudMargin"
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

	_hp_label = Label.new()
	_hp_label.name = "HpLabel"
	_hp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_label.add_theme_font_size_override("font_size", 24)
	_hp_label.add_theme_color_override("font_color", Color("#41a6f6"))
	_hp_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_hp_label.add_theme_constant_override("shadow_offset_x", 2)
	_hp_label.add_theme_constant_override("shadow_offset_y", 2)
	top_bar.add_child(_hp_label)

	var right_col := VBoxContainer.new()
	right_col.name = "TopRightCol"
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_theme_constant_override("separation", 6)
	top_bar.add_child(right_col)

	_goal_label = Label.new()
	_goal_label.name = "GoalLabel"
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_goal_label.add_theme_font_size_override("font_size", 22)
	_goal_label.add_theme_color_override("font_color", Color("#73eff7"))
	_goal_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_goal_label.add_theme_constant_override("shadow_offset_x", 2)
	_goal_label.add_theme_constant_override("shadow_offset_y", 2)
	right_col.add_child(_goal_label)

	_seals_box = HBoxContainer.new()
	_seals_box.name = "ContractSeals"
	_seals_box.alignment = BoxContainer.ALIGNMENT_END
	_seals_box.add_theme_constant_override("separation", 6)
	_seals_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(_seals_box)

	_mind_layer = CanvasLayer.new()
	_mind_layer.name = "MindOverlayLayer"
	_mind_layer.layer = 10
	add_child(_mind_layer)

	_mind_panel = PanelContainer.new()
	_mind_panel.name = "MindOverlayPanel"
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
	_contracts_peek_panel.visible = false
	_contracts_peek_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contracts_peek_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_contracts_peek_panel.offset_left = -380.0
	_contracts_peek_panel.offset_right = -24.0
	_contracts_peek_panel.offset_top = 74.0
	_contracts_peek_panel.offset_bottom = 260.0
	var cp_style := StyleBoxFlat.new()
	cp_style.bg_color = Color(0.08, 0.07, 0.13, 0.90)
	cp_style.border_color = Color("#f4b41b")
	cp_style.set_border_width_all(1)
	cp_style.set_corner_radius_all(6)
	cp_style.content_margin_left = 10
	cp_style.content_margin_right = 10
	cp_style.content_margin_top = 8
	cp_style.content_margin_bottom = 8
	_contracts_peek_panel.add_theme_stylebox_override("panel", cp_style)
	add_child(_contracts_peek_panel)

	_contracts_peek_label = Label.new()
	_contracts_peek_label.name = "ContractsPeekLabel"
	_contracts_peek_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contracts_peek_label.add_theme_font_size_override("font_size", 13)
	_contracts_peek_label.add_theme_color_override("font_color", Color("#cfc6b8"))
	_contracts_peek_panel.add_child(_contracts_peek_label)


func sync_state(state: CBWorldState, biome_display_name: String) -> void:
	ensure_ui()
	_last_state_ref = state
	if state.stage == CBTypes.Stage.MAIN_MENU:
		_hud_margin.visible = false
		return
	_hud_margin.visible = true
	var hearts: PackedStringArray = PackedStringArray()
	for i: int in range(state.player_max_hp):
		hearts.append("♥" if i < state.player_hp else "♡")
	_hp_label.text = " ".join(hearts)

	_sync_contract_seals(state)

	if state.stage == CBTypes.Stage.BOSS_FIGHT:
		_goal_label.visible = true
		if state.boss_beacons_required > 0:
			_goal_label.text = "◆ %d/%d  ·  ЧЕРТОГ ЛИЧА · ФАЗА %d/5" % [state.boss_beacons_claimed, state.boss_beacons_required, state.boss_phase]
		else:
			_goal_label.text = "ЧЕРТОГ ЛИЧА · ФАЗА %d/5" % state.boss_phase
		return

	if state.stage != CBTypes.Stage.ON_GAME:
		_goal_label.visible = false
		_goal_label.text = ""
		return

	_goal_label.visible = true
	var pips: PackedStringArray = PackedStringArray()
	for i: int in range(state.beacons_required):
		pips.append("◆" if i < state.beacons_claimed else "◇")
	var portal_open: bool = state.beacons_claimed >= state.beacons_required
	pips.append("◉" if portal_open else "◎")
	_goal_label.text = "%s  ·  %s · %d" % [" ".join(pips), biome_display_name, state.round_index]


func _sync_contract_seals(state: CBWorldState) -> void:
	for ch: Node in _seals_box.get_children():
		_seals_box.remove_child(ch)
		ch.free()
	if state == null or state.rules == null:
		return
	for sc: CBContractDef in state.rules.signed_contracts:
		var seal := ColorRect.new()
		seal.custom_minimum_size = Vector2(12.0, 12.0)
		seal.color = SEAL_COLORS.get(sc.contract_class, Color("#a25ddc")) as Color
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_seals_box.add_child(seal)


func set_contracts_peek_visible(is_visible: bool) -> void:
	ensure_ui()
	_contracts_peek_panel.visible = is_visible
	if is_visible and _last_state_ref != null and _last_state_ref.rules != null:
		var lines: PackedStringArray = PackedStringArray()
		lines.append("[TAB] ПОДПИСАННЫЕ КОНТРАКТЫ (%d):" % _last_state_ref.rules.signed_contracts.size())
		for sc: CBContractDef in _last_state_ref.rules.signed_contracts:
			lines.append("• %s" % sc.title)
		_contracts_peek_label.text = "\n".join(lines)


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
	_mind_label.text = state.mind.format_debug_summary(state)


func has_bottom_toast() -> bool:
	return false
