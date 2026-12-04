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


func ensure_ui() -> void:
	if _hp_label != null:
		return
	layer = 5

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
	_toast_label.text = "ДОСТИЖЕНИЕ\n" + body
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
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_toast_panel.offset_left = -380.0
	_toast_panel.offset_right = -24.0
	_toast_panel.offset_top = -136.0
	_toast_panel.offset_bottom = -24.0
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
	_toast_label.add_theme_font_size_override("font_size", 15)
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
