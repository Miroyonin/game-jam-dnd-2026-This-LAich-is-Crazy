class_name CBMinimalHud
extends CanvasLayer

## Ultra-minimal 2-corner HUD (HP top-left, Beacons/Portal progress top-right in ON_GAME only). No bottom toast!

var _hp_label: Label = null
var _goal_label: Label = null
var _mind_panel: PanelContainer = null
var _mind_label: Label = null
var _mind_visible: bool = false


func _ready() -> void:
	ensure_ui()


func ensure_ui() -> void:
	if _hp_label != null:
		return

	var margin := MarginContainer.new()
	margin.name = "HudMargin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var top_bar := HBoxContainer.new()
	top_bar.name = "TopCorners"
	top_bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(top_bar)

	_hp_label = Label.new()
	_hp_label.name = "HpLabel"
	_hp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_label.add_theme_font_size_override("font_size", 24)
	_hp_label.add_theme_color_override("font_color", Color("#41a6f6"))
	_hp_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_hp_label.add_theme_constant_override("shadow_offset_x", 2)
	_hp_label.add_theme_constant_override("shadow_offset_y", 2)
	top_bar.add_child(_hp_label)

	_goal_label = Label.new()
	_goal_label.name = "GoalLabel"
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_goal_label.add_theme_font_size_override("font_size", 22)
	_goal_label.add_theme_color_override("font_color", Color("#73eff7"))
	_goal_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_goal_label.add_theme_constant_override("shadow_offset_x", 2)
	_goal_label.add_theme_constant_override("shadow_offset_y", 2)
	top_bar.add_child(_goal_label)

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
	add_child(_mind_panel)

	_mind_label = Label.new()
	_mind_label.name = "MindOverlayLabel"
	_mind_label.add_theme_font_size_override("font_size", 14)
	_mind_label.add_theme_color_override("font_color", Color("#cfc6b8"))
	_mind_panel.add_child(_mind_label)


func sync_state(state: CBWorldState, biome_display_name: String) -> void:
	ensure_ui()
	var hearts: PackedStringArray = PackedStringArray()
	for i: int in range(state.player_max_hp):
		hearts.append("♥" if i < state.player_hp else "♡")
	_hp_label.text = " ".join(hearts)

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
