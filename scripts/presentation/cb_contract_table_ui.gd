class_name CBContractTableUi
extends CanvasLayer

## Native 2D contract cards & STS-style glossary tooltips in CanvasLayer (zero SubViewports or physics).

signal card_hovered(screen_center: Vector2, card_index: int)
signal card_unhovered()
signal card_selected(card_index: int)

const CLASS_COLORS: Dictionary = {
	CBTypes.ContractClass.VOW: Color("#a25ddc"),
	CBTypes.ContractClass.TECTONIC: Color("#f4b41b"),
	CBTypes.ContractClass.PREDATION: Color("#e6482e"),
	CBTypes.ContractClass.SABOTAGE: Color("#38b764"),
	CBTypes.ContractClass.TEMPERAMENT: Color("#41a6f6"),
}

var _root: Control = null
var _dim_rect: ColorRect = null
var _title_label: Label = null
var _cards_box: HBoxContainer = null
var _tooltip_panel: PanelContainer = null
var _tooltip_label: RichTextLabel = null
var _card_panels: Array[PanelContainer] = []
var _selected_idx: int = 0
var _active: bool = false


func _ready() -> void:
	layer = 4
	ensure_ui()
	hide_cards()


func ensure_ui() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.name = "ContractTableRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_dim_rect = ColorRect.new()
	_dim_rect.name = "TableDim"
	_dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = Color(0.04, 0.03, 0.06, 0.56)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_dim_rect)

	var vbox := VBoxContainer.new()
	vbox.name = "TableLayout"
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(vbox)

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

	var hint_lbl := Label.new()
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.text = "Клик или A / D + Enter для подписи"
	hint_lbl.add_theme_font_size_override("font_size", 14)
	hint_lbl.add_theme_color_override("font_color", Color("#948c84"))
	vbox.add_child(hint_lbl)

	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.name = "StsTooltip"
	_tooltip_panel.visible = false
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.custom_minimum_size = Vector2(240.0, 0.0)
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
	_root.add_child(_tooltip_panel)

	_tooltip_label = RichTextLabel.new()
	_tooltip_label.bbcode_enabled = true
	_tooltip_label.fit_content = true
	_tooltip_label.scroll_active = false
	_tooltip_label.custom_minimum_size = Vector2(220.0, 0.0)
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.add_theme_font_size_override("normal_font_size", 14)
	_tooltip_panel.add_child(_tooltip_label)


func show_cards(cards: Array[CBContractDef], table_mode: String) -> void:
	ensure_ui()
	_clear_cards()
	_active = true
	_selected_idx = 0
	_root.visible = true
	_tooltip_panel.visible = false
	if table_mode == "VOW":
		_title_label.text = "ПЕРВЫЙ ОБЕТ ЛИЧА"
	elif table_mode == "ENDING":
		_title_label.text = "ФИНАЛЬНЫЙ ВЫБОР"
	else:
		_title_label.text = "СТАРЫЙ СТОЛ: ВЫБЕРИТЕ КОНТРАКТ"

	var card_w: float = 340.0 if table_mode == "VOW" else 260.0
	var card_h: float = 220.0 if table_mode == "VOW" else 270.0

	for i: int in range(cards.size()):
		var cdef: CBContractDef = cards[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(card_w, card_h)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var cls_col: Color = CLASS_COLORS.get(cdef.contract_class, Color("#a25ddc")) as Color
		card.set_meta("card_idx", i)
		card.set_meta("cls_color", cls_col)
		_apply_card_style(card, cls_col, i == 0)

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

		var tier_l := Label.new()
		if table_mode == "ENDING":
			tier_l.text = "ФИНАЛ"
		else:
			tier_l.text = "ОБЕТ" if cdef.tier == 0 else ("I" if cdef.tier == 1 else ("II" if cdef.tier == 2 else "III"))
		tier_l.add_theme_font_size_override("font_size", 14)
		tier_l.add_theme_color_override("font_color", cls_col)
		tier_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(tier_l)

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
		if cdef.cost_bbcode.is_empty():
			body_rtl.text = cdef.benefit_bbcode
		else:
			body_rtl.text = "[color=#7be495]+ %s[/color]\n\n[color=#ff6b6b]НО: %s[/color]" % [cdef.benefit_bbcode, cdef.cost_bbcode]
		body_rtl.meta_hover_started.connect(_on_meta_hover_started.bind(card))
		body_rtl.meta_hover_ended.connect(_on_meta_hover_ended)
		inner.add_child(body_rtl)

		card.mouse_entered.connect(_on_card_mouse_entered.bind(i))
		card.mouse_exited.connect(_on_card_mouse_exited.bind(i))
		card.gui_input.connect(_on_card_gui_input.bind(i))

		_cards_box.add_child(card)
		_card_panels.append(card)


func hide_cards() -> void:
	_active = false
	if _root != null:
		_root.visible = false
	if _tooltip_panel != null:
		_tooltip_panel.visible = false
	_clear_cards()


func navigate(delta: int) -> void:
	if not _active or _card_panels.is_empty():
		return
	var next_idx: int = posmod(_selected_idx + delta, _card_panels.size())
	select_index(next_idx)


func select_index(idx: int) -> void:
	if not _active or _card_panels.is_empty():
		return
	_selected_idx = clampi(idx, 0, _card_panels.size() - 1)
	_refresh_hover_visuals()
	_emit_hover_for(_selected_idx)


func confirm_selected() -> void:
	if not _active or _card_panels.is_empty():
		return
	card_selected.emit(_selected_idx)


func _clear_cards() -> void:
	for p: PanelContainer in _card_panels:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_card_panels.clear()


func _apply_card_style(card: PanelContainer, cls_col: Color, hovered: bool) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.12, 0.19, 0.96) if hovered else Color(0.10, 0.09, 0.14, 0.94)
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


func _emit_hover_for(idx: int) -> void:
	if idx < 0 or idx >= _card_panels.size():
		return
	var p: PanelContainer = _card_panels[idx]
	if p == null or not is_instance_valid(p):
		return
	var rect: Rect2 = p.get_global_rect()
	var center: Vector2 = rect.position + rect.size * 0.5
	card_hovered.emit(center, idx)


func _on_card_mouse_entered(idx: int) -> void:
	if not _active:
		return
	_selected_idx = idx
	_refresh_hover_visuals()
	_emit_hover_for(idx)


func _on_card_mouse_exited(_idx: int) -> void:
	if not _active:
		return
	card_unhovered.emit()


func _on_card_gui_input(event: InputEvent, idx: int) -> void:
	if not _active:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			card_selected.emit(idx)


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
