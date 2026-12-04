class_name CBBossStudio
extends Node3D

## Isolated Encounter / Boss Studio: 4 explicit layers, contextual ability inspector, LMB drag-paint, RMB erase, JSON & playtest.

enum StudioLayer {
	TERRAIN,
	OBJECTS,
	ATTACKS,
	CUTSCENE,
}

const ALL_MOVES: Array[String] = [
	"HAND_SLAM", "STONE_BARRAGE",
	"SWAP_BLOCKS", "PUSH_TREE", "SHIFT_ROW", "SYMMETRY_SHIFT",
	"SUMMON_RARE_ENEMY", "PLACE_TRAP",
	"TEAR_ARENA", "CUSTOM_TEAR", "COMPRESS_ARENA", "SPLIT_TEAR",
	"SPAWN_RICOCHET", "SPAWN_INCUBATOR",
]
const TARGET_MODES: Array[String] = ["ABSOLUTE", "LOCK_PLAYER"]
const MODE_PATHS: Array[String] = ["res://data/boss_patterns/pat_custom.json", "res://data/encounters/custom_boss.json"]
const MASKS: Array[String] = ["WALLED_9X9", "SHRUNK_5X5", "CROSS_4", "CORRIDOR", "OPEN_9X9", "CUSTOM_RECT"]
const STOP_TYPES: Array[String] = ["TURN_REACHED", "BEACONS_CLAIMED", "ALL_ENEMIES_DEAD", "AVATAR_STRUCK"]
const DIR_OPTIONS: Array[Dictionary] = [
	{"label": "Вниз (0, +1)", "dir": [0, 1]},
	{"label": "Вверх (0, -1)", "dir": [0, -1]},
	{"label": "Вправо (+1, 0)", "dir": [1, 0]},
	{"label": "Влево (-1, 0)", "dir": [-1, 0]},
]
const SHAPES: Array[String] = ["3X3", "1X1", "CROSS", "CUSTOM"]
const CAMERA_SIDE_NAMES: Array[String] = ["Камера: Низ (0°)", "Камера: Право (90°)", "Камера: Верх (180°)", "Камера: Лево (270°)"]
const CAMERA_MODE_NAMES: Array[String] = ["Режим: Центр арены", "Режим: За героем"]

var preset: CBEncounterPreset = CBEncounterPreset.create_default_template()
var player: CBEncounterPlayer = CBEncounterPlayer.new()
var _play_state: CBWorldState = CBWorldState.new()
var _pacing: CBPacingProfile = CBPacingProfile.create_on_game()

var _cur_phase_idx: int = 0
var _cur_turn_idx: int = 0
var _is_playtesting: bool = false
var _studio_camera_side: int = 0
var _studio_camera_yaw_deg: float = 0.0
var _studio_camera_mode: int = 0
var _studio_camera_anchor: Vector2 = Vector2.ZERO
var _camera_orbit_tween: Tween = null
var _active_layer: StudioLayer = StudioLayer.TERRAIN
var _paint_target_mode: String = "TURN" # "PHASE" | "TURN"
var _terrain_brush: String = "TILE:2"
var _object_brush: String = "TILE:12"
var _lich_pick_mode: String = "CENTER" # "CENTER" | "TARGET_A" | "TARGET_B" | "ZONE"

var _is_lmb_held: bool = false
var _is_rmb_held: bool = false
var _last_drag_cell: Vector2i = Vector2i(99999, 99999)

var _picked_a: Vector2i = Vector2i(0, 0)
var _picked_b: Vector2i = Vector2i(0, 0)
var _picked_cells: Array[Vector2i] = []
var _morph_center: Vector2i = Vector2i(0, 0)
var _terrain_pick_morph_center: bool = false
var _draft_overlay_root: Node3D = null

var _camera: Camera3D = null
var _input_gateway: CBInputGateway = null
var _arena_view: CBArenaView3D = null
var _lich_presence: CBLichPresence3D = null
var _lich_voice: CBLichVoice = null
var _sfx_player: CBSfxPlayer = null
var _stage_director: CBStageDirector = null

var _ui_layer: CanvasLayer = null
var _top_panel: PanelContainer = null
var _phase_panel: PanelContainer = null
var _inspector_panel: PanelContainer = null
var _timeline_panel: PanelContainer = null
var _ui_blocks_rects: Array[Control] = []

var _layer_btns: Array[Button] = []
var _layer_containers: Array[Control] = []

var _id_edit: LineEdit = null
var _title_edit: LineEdit = null
var _biome_opt: OptionButton = null
var _mode_opt: OptionButton = null
var _path_edit: LineEdit = null
var _play_btn: Button = null
var _status_lbl: Label = null

var _phase_buttons_box: HBoxContainer = null
var _stop_opt: OptionButton = null
var _stop_count_spin: SpinBox = null
var _loop_turn_spin: SpinBox = null
var _checkpoint_chk: CheckBox = null
var _tear_chk: CheckBox = null
var _keep_arena_chk: CheckBox = null
var _allow_mirror_x_chk: CheckBox = null
var _allow_mirror_y_chk: CheckBox = null
var _camera_side_opt: OptionButton = null
var _camera_mode_opt: OptionButton = null

var _mask_opt: OptionButton = null
var _arena_size_lbl: Label = null
var _width_spin: SpinBox = null
var _height_spin: SpinBox = null
var _walled_chk: CheckBox = null
var _paint_mode_btn: Button = null
var _obj_paint_mode_btn: Button = null
var _morph_pick_center_btn: Button = null
var _morph_center_lbl: Label = null
var _morph_w_spin: SpinBox = null
var _morph_h_spin: SpinBox = null
var _morph_walled_chk: CheckBox = null
var _morph_cd_spin: SpinBox = null

var _move_opt: OptionButton = null
var _target_mode_opt: OptionButton = null
var _offset_x_spin: SpinBox = null
var _offset_y_spin: SpinBox = null
var _cd_spin: SpinBox = null
var _dir_opt: OptionButton = null
var _dist_spin: SpinBox = null
var _width_op_spin: SpinBox = null
var _bridges_spin: SpinBox = null
var _carry_chk: CheckBox = null
var _pattern_opt: OptionButton = null
var _shape_opt: OptionButton = null
var _wave_spin: SpinBox = null
var _morph_opt: OptionButton = null
var _summon_arch_opt: OptionButton = null
var _primed_chk: CheckBox = null
var _pick_row_ab: HBoxContainer = null
var _pick_btn_a: Button = null
var _pick_btn_b: Button = null
var _pick_btn_zone: Button = null
var _clear_zone_btn: Button = null
var _pick_info_lbl: Label = null
var _moves_list_box: VBoxContainer = null

var _say_edit: LineEdit = null
var _tone_opt: OptionButton = null
var _wait_confirm_chk: CheckBox = null
var _cutscene_cam_side_opt: OptionButton = null
var _cutscene_cam_mode_opt: OptionButton = null
var _cutscene_list_box: VBoxContainer = null
var _timeline_box: HBoxContainer = null

var _playlist_phase_opt: OptionButton = null
var _playlist_test_btn: Button = null
var _playlist_state: CBWorldState = null
var _is_playlist_testing: bool = false


func _ready() -> void:
	_resolve_children()
	_connect_signals()
	_build_studio_ui()
	_load_preset_into_studio(CBEncounterPreset.create_default_template())
	_on_mode_selected(_mode_opt.selected)
	set_layer(StudioLayer.TERRAIN)


func _exit_tree() -> void:
	if _camera_orbit_tween != null and is_instance_valid(_camera_orbit_tween):
		_camera_orbit_tween.kill()
		_camera_orbit_tween = null
	if _arena_view != null:
		_arena_view.kill_all_tweens()
	if _stage_director != null and _stage_director.is_playing():
		_stage_director.abort_sequence()
	stop_playlist_test()


func _resolve_children() -> void:
	_camera = get_node_or_null("ArenaCamera") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "ArenaCamera"
		add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation_degrees = Vector3(-52.0, 0.0, 0.0)
	_camera.size = 15.0
	_camera.position = Vector3(-1.5, 19.5, 14.5)

	_input_gateway = get_node_or_null("InputGateway") as CBInputGateway
	if _input_gateway == null:
		_input_gateway = CBInputGateway.new()
		_input_gateway.name = "InputGateway"
		add_child(_input_gateway)

	_arena_view = get_node_or_null("ArenaView") as CBArenaView3D
	if _arena_view == null:
		_arena_view = CBArenaView3D.new()
		_arena_view.name = "ArenaView"
		add_child(_arena_view)

	_lich_presence = get_node_or_null("LichPresence") as CBLichPresence3D
	if _lich_presence == null:
		_lich_presence = CBLichPresence3D.new()
		_lich_presence.name = "LichPresence"
		add_child(_lich_presence)

	_lich_voice = get_node_or_null("LichVoice") as CBLichVoice
	if _lich_voice == null:
		_lich_voice = CBLichVoice.new()
		_lich_voice.name = "LichVoice"
		add_child(_lich_voice)

	_sfx_player = get_node_or_null("SfxPlayer") as CBSfxPlayer
	if _sfx_player == null:
		_sfx_player = CBSfxPlayer.new()
		_sfx_player.name = "SfxPlayer"
		add_child(_sfx_player)

	_stage_director = get_node_or_null("StageDirector") as CBStageDirector
	if _stage_director == null:
		_stage_director = CBStageDirector.new()
		_stage_director.name = "StageDirector"
		add_child(_stage_director)

	_lich_presence.set_camera(_camera)
	_lich_presence.set_voice_and_sfx(_lich_voice, _sfx_player)
	_stage_director.set_camera(_camera)
	_stage_director.set_voice_and_sfx(_lich_voice, _sfx_player)

	_draft_overlay_root = get_node_or_null("DraftOverlayRoot") as Node3D
	if _draft_overlay_root == null:
		_draft_overlay_root = Node3D.new()
		_draft_overlay_root.name = "DraftOverlayRoot"
		add_child(_draft_overlay_root)


func _connect_signals() -> void:
	if not _input_gateway.move_requested.is_connected(_on_playtest_move):
		_input_gateway.move_requested.connect(_on_playtest_move)
	if not _input_gateway.camera_rotate_requested.is_connected(_on_studio_camera_rotate):
		_input_gateway.camera_rotate_requested.connect(_on_studio_camera_rotate)
	if not _input_gateway.cutscene_confirm_requested.is_connected(_on_cutscene_confirm):
		_input_gateway.cutscene_confirm_requested.connect(_on_cutscene_confirm)
	if not _input_gateway.cutscene_skip_hold_changed.is_connected(_on_cutscene_skip):
		_input_gateway.cutscene_skip_hold_changed.connect(_on_cutscene_skip)
	if not _stage_director.sequence_finished.is_connected(_on_director_finished):
		_stage_director.sequence_finished.connect(_on_director_finished)
	if not _stage_director.lich_pose_requested.is_connected(_on_director_lich_pose):
		_stage_director.lich_pose_requested.connect(_on_director_lich_pose)
	if not _stage_director.lich_jaw_pulse_requested.is_connected(_lich_presence.pulse_jaw):
		_stage_director.lich_jaw_pulse_requested.connect(_lich_presence.pulse_jaw)
	if not _stage_director.camera_side_requested.is_connected(_on_director_camera_side):
		_stage_director.camera_side_requested.connect(_on_director_camera_side)
	if not _stage_director.camera_mode_requested.is_connected(_on_director_camera_mode):
		_stage_director.camera_mode_requested.connect(_on_director_camera_mode)
	if not _stage_director.camera_direct_requested.is_connected(_on_director_camera_direct):
		_stage_director.camera_direct_requested.connect(_on_director_camera_direct)
	if not _stage_director.camera_release_requested.is_connected(_on_director_camera_release):
		_stage_director.camera_release_requested.connect(_on_director_camera_release)
	_input_gateway.external_blocked = true


func _build_studio_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "StudioUiLayer"
	_ui_layer.layer = 5
	add_child(_ui_layer)

	var st_style := StyleBoxFlat.new()
	st_style.bg_color = Color(0.07, 0.06, 0.11, 0.92)
	st_style.border_color = Color("#464b59")
	st_style.set_border_width_all(1)
	st_style.content_margin_left = 8
	st_style.content_margin_right = 8
	st_style.content_margin_top = 6
	st_style.content_margin_bottom = 6

	# 1. Top bar
	_top_panel = PanelContainer.new()
	_top_panel.anchor_left = 0.0
	_top_panel.anchor_right = 1.0
	_top_panel.anchor_top = 0.0
	_top_panel.offset_bottom = 44.0
	_top_panel.add_theme_stylebox_override("panel", st_style)
	_ui_layer.add_child(_top_panel)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 6)
	_top_panel.add_child(top_h)

	_id_edit = LineEdit.new()
	_id_edit.custom_minimum_size = Vector2(105, 0)
	_id_edit.placeholder_text = "id"
	_id_edit.text_changed.connect(func(t: String) -> void: preset.id = t)
	top_h.add_child(_id_edit)

	_title_edit = LineEdit.new()
	_title_edit.custom_minimum_size = Vector2(130, 0)
	_title_edit.placeholder_text = "Название"
	_title_edit.text_changed.connect(func(t: String) -> void: preset.title = t)
	top_h.add_child(_title_edit)

	_biome_opt = OptionButton.new()
	for b_name: String in ["ЛЕС", "ЗАМОК", "ТЕМНИЦА", "ЧЕРТОГ"]:
		_biome_opt.add_item(b_name)
	_biome_opt.item_selected.connect(func(idx: int) -> void:
		preset.biome = idx
		call_deferred("_refresh_preview")
	)
	top_h.add_child(_biome_opt)

	_mode_opt = OptionButton.new()
	_mode_opt.add_item("Паттерн (data/boss_patterns/)")
	_mode_opt.add_item("Пресет (data/encounters/)")
	_mode_opt.select(0)
	_mode_opt.item_selected.connect(_on_mode_selected)
	top_h.add_child(_mode_opt)

	_path_edit = LineEdit.new()
	_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_path_edit.text = MODE_PATHS[0]
	top_h.add_child(_path_edit)

	_add_btn(top_h, "Новый", func() -> void: _load_preset_into_studio(CBEncounterPreset.create_default_template()))
	_add_btn(top_h, "Эталон", func() -> void: _load_preset_into_studio(CBEncounterPreset.build_sonnet_reference_preset()))
	_add_btn(top_h, "Загрузить", _on_load_json)
	_add_btn(top_h, "Сохранить", _on_save_json)

	_play_btn = Button.new()
	_play_btn.text = "▶ Тест"
	_play_btn.pressed.connect(toggle_playtest)
	top_h.add_child(_play_btn)

	_playlist_phase_opt = OptionButton.new()
	for p_idx: int in range(1, 6):
		_playlist_phase_opt.add_item("Фаза %d" % p_idx)
	_playlist_phase_opt.custom_minimum_size = Vector2(82, 0)
	top_h.add_child(_playlist_phase_opt)

	_playlist_test_btn = Button.new()
	_playlist_test_btn.text = "▶ Тест плейлиста"
	_playlist_test_btn.pressed.connect(_on_test_playlist)
	top_h.add_child(_playlist_test_btn)

	_status_lbl = Label.new()
	_status_lbl.text = "Готов"
	_status_lbl.add_theme_color_override("font_color", Color("#7be495"))
	top_h.add_child(_status_lbl)

	# 2. Phase strip
	_phase_panel = PanelContainer.new()
	_phase_panel.anchor_left = 0.0
	_phase_panel.anchor_right = 1.0
	_phase_panel.offset_top = 46.0
	_phase_panel.offset_bottom = 86.0
	_phase_panel.add_theme_stylebox_override("panel", st_style)
	_ui_layer.add_child(_phase_panel)

	var ph_h := HBoxContainer.new()
	ph_h.add_theme_constant_override("separation", 6)
	_phase_panel.add_child(ph_h)

	_phase_buttons_box = HBoxContainer.new()
	_phase_buttons_box.add_theme_constant_override("separation", 4)
	ph_h.add_child(_phase_buttons_box)

	_add_btn(ph_h, "+ Фаза", _on_add_phase)
	_add_btn(ph_h, "− Фаза", _on_remove_phase)

	_stop_opt = OptionButton.new()
	for st_id: String in STOP_TYPES:
		_stop_opt.add_item(st_id)
	_stop_opt.item_selected.connect(func(idx: int) -> void:
		(_cur_phase()["stop_condition"] as Dictionary)["type"] = STOP_TYPES[idx]
		call_deferred("_refresh_preview")
	)
	ph_h.add_child(_stop_opt)

	_stop_count_spin = SpinBox.new()
	_stop_count_spin.min_value = 1
	_stop_count_spin.max_value = 99
	_stop_count_spin.prefix = "Цель:"
	_stop_count_spin.value_changed.connect(func(v: float) -> void:
		(_cur_phase()["stop_condition"] as Dictionary)["target_count"] = int(v)
	)
	ph_h.add_child(_stop_count_spin)

	_loop_turn_spin = SpinBox.new()
	_loop_turn_spin.min_value = 0
	_loop_turn_spin.max_value = 50
	_loop_turn_spin.prefix = "Цикл T:"
	_loop_turn_spin.value_changed.connect(func(v: float) -> void:
		(_cur_phase()["stop_condition"] as Dictionary)["loop_from_turn"] = int(v)
	)
	ph_h.add_child(_loop_turn_spin)

	_checkpoint_chk = CheckBox.new()
	_checkpoint_chk.text = "Чекпоинт"
	_checkpoint_chk.toggled.connect(func(on: bool) -> void: _cur_phase()["is_checkpoint"] = on)
	ph_h.add_child(_checkpoint_chk)

	_tear_chk = CheckBox.new()
	_tear_chk.text = "Разрыв"
	_tear_chk.toggled.connect(func(on: bool) -> void: _cur_phase()["tear_contract_on_complete"] = on)
	ph_h.add_child(_tear_chk)

	_keep_arena_chk = CheckBox.new()
	_keep_arena_chk.text = "keep_arena_state"
	_keep_arena_chk.toggled.connect(func(on: bool) -> void:
		_cur_phase()["keep_arena_state"] = on
		call_deferred("_refresh_preview")
	)
	ph_h.add_child(_keep_arena_chk)

	_allow_mirror_x_chk = CheckBox.new()
	_allow_mirror_x_chk.text = "allow_mirror_x"
	_allow_mirror_x_chk.toggled.connect(func(on: bool) -> void: _cur_phase()["allow_mirror_x"] = on)
	ph_h.add_child(_allow_mirror_x_chk)

	_allow_mirror_y_chk = CheckBox.new()
	_allow_mirror_y_chk.text = "allow_mirror_y"
	_allow_mirror_y_chk.toggled.connect(func(on: bool) -> void: _cur_phase()["allow_mirror_y"] = on)
	ph_h.add_child(_allow_mirror_y_chk)

	_camera_side_opt = OptionButton.new()
	for cs_name: String in CAMERA_SIDE_NAMES:
		_camera_side_opt.add_item(cs_name)
	_camera_side_opt.item_selected.connect(func(idx: int) -> void:
		_cur_phase()["camera_side"] = posmod(idx, 4)
		set_studio_camera_side(idx, 0.35)
	)
	ph_h.add_child(_camera_side_opt)

	_camera_mode_opt = OptionButton.new()
	for cm_name: String in CAMERA_MODE_NAMES:
		_camera_mode_opt.add_item(cm_name)
	_camera_mode_opt.item_selected.connect(func(idx: int) -> void:
		_studio_camera_mode = clampi(idx, 0, 1)
		_cur_phase()["camera_mode"] = _studio_camera_mode
	)
	ph_h.add_child(_camera_mode_opt)

	# 3. Right Inspector with Explicit Layer Switcher
	_inspector_panel = PanelContainer.new()
	_inspector_panel.anchor_left = 1.0
	_inspector_panel.anchor_right = 1.0
	_inspector_panel.anchor_top = 0.0
	_inspector_panel.anchor_bottom = 1.0
	_inspector_panel.offset_left = -390.0
	_inspector_panel.offset_top = 88.0
	_inspector_panel.offset_bottom = -64.0
	_inspector_panel.add_theme_stylebox_override("panel", st_style)
	_ui_layer.add_child(_inspector_panel)

	var insp_root := VBoxContainer.new()
	insp_root.add_theme_constant_override("separation", 6)
	_inspector_panel.add_child(insp_root)

	var layer_bar := HBoxContainer.new()
	layer_bar.add_theme_constant_override("separation", 4)
	insp_root.add_child(layer_bar)

	var layer_names: Array[String] = ["Ландшафт", "Предметы", "Атаки", "Катсцена"]
	for li: int in range(layer_names.size()):
		var l_val: StudioLayer = li as StudioLayer
		var lb := Button.new()
		lb.text = layer_names[li]
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.pressed.connect(func() -> void: set_layer(l_val))
		layer_bar.add_child(lb)
		_layer_btns.append(lb)

	var hint_bar := Label.new()
	hint_bar.text = "ЛКМ (зажать): рисовать/выбрать  |  ПКМ: стереть"
	hint_bar.add_theme_font_size_override("font_size", 11)
	hint_bar.add_theme_color_override("font_color", Color("#948c84"))
	insp_root.add_child(hint_bar)

	var body_host := Control.new()
	body_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	insp_root.add_child(body_host)

	_layer_containers = [
		_build_terrain_layer(body_host),
		_build_objects_layer(body_host),
		_build_attacks_layer(body_host),
		_build_cutscene_layer(body_host),
	]

	# 4. Bottom Timeline Bar
	_timeline_panel = PanelContainer.new()
	_timeline_panel.anchor_left = 0.0
	_timeline_panel.anchor_right = 1.0
	_timeline_panel.anchor_top = 1.0
	_timeline_panel.anchor_bottom = 1.0
	_timeline_panel.offset_top = -62.0
	_timeline_panel.add_theme_stylebox_override("panel", st_style)
	_ui_layer.add_child(_timeline_panel)

	var tl_h := HBoxContainer.new()
	tl_h.add_theme_constant_override("separation", 6)
	_timeline_panel.add_child(tl_h)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tl_h.add_child(scroll)

	_timeline_box = HBoxContainer.new()
	_timeline_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_timeline_box)

	_add_btn(tl_h, "+ Ход", _on_add_turn)
	_add_btn(tl_h, "− Ход", _on_remove_turn)

	_ui_blocks_rects = [_top_panel, _phase_panel, _inspector_panel, _timeline_panel]


func set_layer(layer_val: StudioLayer) -> void:
	_active_layer = layer_val
	var layer_colors: Array[Color] = [
		Color("#7be495"),
		Color("#73eff7"),
		Color("#e6482e"),
		Color("#f4b41b"),
	]
	for i: int in range(_layer_containers.size()):
		_layer_containers[i].visible = (i == int(layer_val))
		_layer_btns[i].modulate = layer_colors[i] if i == int(layer_val) else Color("#948c84")
	if layer_val == StudioLayer.ATTACKS:
		_update_ability_inspector_visibility()
	_refresh_draft_overlay()
	if _status_lbl != null:
		var names: Array[String] = ["Слой: Ландшафт", "Слой: Предметы", "Слой: Атаки Лича", "Слой: Катсцена"]
		_status_lbl.text = names[int(layer_val)]


func _build_terrain_layer(host: Control) -> Control:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	scroll.add_child(vb)

	_mask_opt = OptionButton.new()
	for m: String in MASKS:
		_mask_opt.add_item("Маска фазы: " + m)
	_mask_opt.item_selected.connect(func(idx: int) -> void:
		_cur_phase()["arena_mask"] = MASKS[idx]
		call_deferred("_refresh_preview")
	)
	vb.add_child(_mask_opt)

	_arena_size_lbl = Label.new()
	_arena_size_lbl.text = "Размер арены: 9 × 9"
	_arena_size_lbl.add_theme_color_override("font_color", Color("#7be495"))
	vb.add_child(_arena_size_lbl)

	var w_row := HBoxContainer.new()
	w_row.add_theme_constant_override("separation", 6)
	vb.add_child(w_row)
	var w_lbl := Label.new()
	w_lbl.text = "Ширина (X):"
	w_lbl.custom_minimum_size = Vector2(96, 0)
	w_row.add_child(w_lbl)
	_width_spin = SpinBox.new()
	_width_spin.min_value = 3
	_width_spin.max_value = 17
	_width_spin.value = 9
	_width_spin.custom_minimum_size = Vector2(120, 28)
	_width_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_width_spin.value_changed.connect(func(v: float) -> void:
		var ph: Dictionary = _cur_phase()
		ph["arena_mask"] = "CUSTOM_RECT"
		ph["arena_width"] = int(v)
		call_deferred("_refresh_preview")
	)
	w_row.add_child(_width_spin)

	var h_row := HBoxContainer.new()
	h_row.add_theme_constant_override("separation", 6)
	vb.add_child(h_row)
	var h_lbl := Label.new()
	h_lbl.text = "Высота (Z):"
	h_lbl.custom_minimum_size = Vector2(96, 0)
	h_row.add_child(h_lbl)
	_height_spin = SpinBox.new()
	_height_spin.min_value = 3
	_height_spin.max_value = 17
	_height_spin.value = 9
	_height_spin.custom_minimum_size = Vector2(120, 28)
	_height_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_height_spin.value_changed.connect(func(v: float) -> void:
		var ph: Dictionary = _cur_phase()
		ph["arena_mask"] = "CUSTOM_RECT"
		ph["arena_height"] = int(v)
		call_deferred("_refresh_preview")
	)
	h_row.add_child(_height_spin)

	_walled_chk = CheckBox.new()
	_walled_chk.text = "Стены по периметру"
	_walled_chk.button_pressed = true
	_walled_chk.toggled.connect(func(on: bool) -> void:
		var ph: Dictionary = _cur_phase()
		ph["arena_mask"] = "CUSTOM_RECT"
		ph["arena_walled"] = on
		call_deferred("_refresh_preview")
	)
	vb.add_child(_walled_chk)

	_paint_mode_btn = Button.new()
	_paint_mode_btn.text = "Кисть -> Ход T0"
	_paint_mode_btn.pressed.connect(func() -> void:
		_paint_target_mode = "PHASE" if _paint_target_mode == "TURN" else "TURN"
		call_deferred("_refresh_preview")
	)
	vb.add_child(_paint_mode_btn)

	_add_btn(vb, "Очистить правки хода T", func() -> void:
		var te: Dictionary = CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)
		te["arena_edits"] = []
		te["spawns"] = []
		call_deferred("_refresh_preview")
	)

	var brushes: Array[Array] = [
		["Пол (FLOOR)", "TILE:%d" % int(CBTypes.TileType.FLOOR)],
		["Стена (WALL)", "TILE:%d" % int(CBTypes.TileType.WALL)],
		["Дерево / Колонна (TREE)", "TILE:%d" % int(CBTypes.TileType.TREE)],
		["Бездна / Удалить клетку", "TILE:-1"],
	]
	for b_arr: Array in brushes:
		var b_code: String = String(b_arr[1])
		_add_btn(vb, String(b_arr[0]), func() -> void:
			_terrain_brush = b_code
			_terrain_pick_morph_center = false
			if _morph_pick_center_btn != null:
				_morph_pick_center_btn.set_pressed_no_signal(false)
			_status_lbl.text = "Ландшафт: " + String(b_arr[0])
		)

	vb.add_child(HSeparator.new())
	var morph_hdr := Label.new()
	morph_hdr.text = "Морф арены (ARENA_MORPH) на ход T"
	morph_hdr.add_theme_color_override("font_color", Color("#f4b41b"))
	vb.add_child(morph_hdr)

	_morph_pick_center_btn = Button.new()
	_morph_pick_center_btn.toggle_mode = true
	_morph_pick_center_btn.text = "Выбрать центр морфа (ЛКМ)"
	_morph_pick_center_btn.toggled.connect(func(on: bool) -> void:
		_terrain_pick_morph_center = on
		_status_lbl.text = "Клик по полю -> центр морфа" if on else "Кисть ландшафта"
	)
	vb.add_child(_morph_pick_center_btn)

	_morph_center_lbl = Label.new()
	_morph_center_lbl.text = "Центр морфа: (0, 0)"
	vb.add_child(_morph_center_lbl)

	_morph_opt = OptionButton.new()
	for m: String in MASKS:
		_morph_opt.add_item("Морф: " + m)
	vb.add_child(_morph_opt)

	var mw_row := HBoxContainer.new()
	mw_row.add_theme_constant_override("separation", 6)
	vb.add_child(mw_row)
	var mw_lbl := Label.new()
	mw_lbl.text = "Морф Ш/В:"
	mw_lbl.custom_minimum_size = Vector2(78, 0)
	mw_row.add_child(mw_lbl)
	_morph_w_spin = SpinBox.new()
	_morph_w_spin.min_value = 3
	_morph_w_spin.max_value = 17
	_morph_w_spin.value = 9
	_morph_w_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_morph_w_spin.value_changed.connect(func(_v: float) -> void:
		if _morph_opt != null:
			_morph_opt.select(MASKS.find("CUSTOM_RECT"))
	)
	mw_row.add_child(_morph_w_spin)
	_morph_h_spin = SpinBox.new()
	_morph_h_spin.min_value = 3
	_morph_h_spin.max_value = 17
	_morph_h_spin.value = 9
	_morph_h_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_morph_h_spin.value_changed.connect(func(_v: float) -> void:
		if _morph_opt != null:
			_morph_opt.select(MASKS.find("CUSTOM_RECT"))
	)
	mw_row.add_child(_morph_h_spin)

	var mc_row := HBoxContainer.new()
	mc_row.add_theme_constant_override("separation", 6)
	vb.add_child(mc_row)
	_morph_walled_chk = CheckBox.new()
	_morph_walled_chk.text = "Стены"
	_morph_walled_chk.button_pressed = true
	mc_row.add_child(_morph_walled_chk)
	_morph_cd_spin = SpinBox.new()
	_morph_cd_spin.min_value = 1
	_morph_cd_spin.max_value = 5
	_morph_cd_spin.value = 1
	_morph_cd_spin.prefix = "CD:"
	_morph_cd_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc_row.add_child(_morph_cd_spin)

	_add_btn(vb, "+ Задать ARENA_MORPH на ход T", _add_or_update_terrain_morph)
	_add_btn(vb, "× Убрать ARENA_MORPH с хода T", _remove_terrain_morph)
	return scroll


func _build_objects_layer(host: Control) -> Control:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	scroll.add_child(vb)

	_obj_paint_mode_btn = Button.new()
	_obj_paint_mode_btn.text = "Ставить на -> Ход T0"
	_obj_paint_mode_btn.pressed.connect(func() -> void:
		_paint_target_mode = "PHASE" if _paint_target_mode == "TURN" else "TURN"
		call_deferred("_refresh_preview")
	)
	vb.add_child(_obj_paint_mode_btn)

	var brushes: Array[Array] = [
		["Маяк босса (+1 HP)", "TILE:%d" % int(CBTypes.TileType.BOSS_BEACON)],
		["Шипы (SPIKE_TRAP)", "TILE:%d" % int(CBTypes.TileType.SPIKE_TRAP)],
		["Старт Игрока", "PLAYER"],
		["Враг: STALKER", "ENEMY:%d" % int(CBTypes.EnemyArchetype.STALKER)],
		["Враг: CHARGER", "ENEMY:%d" % int(CBTypes.EnemyArchetype.CHARGER)],
		["Враг: LEAPER", "ENEMY:%d" % int(CBTypes.EnemyArchetype.LEAPER)],
		["Враг: SENTINEL", "ENEMY:%d" % int(CBTypes.EnemyArchetype.SENTINEL)],
		["Аватар Лича (Босс)", "ENEMY:%d" % int(CBTypes.EnemyArchetype.LICH_AVATAR)],
	]
	for b_arr: Array in brushes:
		var b_code: String = String(b_arr[1])
		_add_btn(vb, String(b_arr[0]), func() -> void:
			_object_brush = b_code
			_status_lbl.text = "Предмет: " + String(b_arr[0])
		)
	return scroll


func _build_attacks_layer(host: Control) -> Control:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	scroll.add_child(vb)

	_move_opt = OptionButton.new()
	for mv_name: String in ALL_MOVES:
		_move_opt.add_item(mv_name)
	_move_opt.item_selected.connect(func(_idx: int) -> void:
		_update_ability_inspector_visibility()
	)
	vb.add_child(_move_opt)

	var target_row := HBoxContainer.new()
	target_row.add_theme_constant_override("separation", 6)
	vb.add_child(target_row)
	_target_mode_opt = OptionButton.new()
	for tm: String in TARGET_MODES:
		_target_mode_opt.add_item("Target: " + tm)
	_target_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_mode_opt.item_selected.connect(func(_i: int) -> void: _refresh_draft_overlay())
	target_row.add_child(_target_mode_opt)
	_offset_x_spin = SpinBox.new()
	_offset_x_spin.min_value = -12
	_offset_x_spin.max_value = 12
	_offset_x_spin.prefix = "off_x:"
	_offset_x_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offset_x_spin.value_changed.connect(func(_v: float) -> void: _refresh_draft_overlay())
	target_row.add_child(_offset_x_spin)
	_offset_y_spin = SpinBox.new()
	_offset_y_spin.min_value = -12
	_offset_y_spin.max_value = 12
	_offset_y_spin.prefix = "off_y:"
	_offset_y_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offset_y_spin.value_changed.connect(func(_v: float) -> void: _refresh_draft_overlay())
	target_row.add_child(_offset_y_spin)

	_pick_row_ab = HBoxContainer.new()
	vb.add_child(_pick_row_ab)
	_pick_btn_a = _add_btn(_pick_row_ab, "Клик=Объект A", func() -> void:
		_lich_pick_mode = "TARGET_A"
		_status_lbl.text = "Клик по полю -> A"
	)
	_pick_btn_b = _add_btn(_pick_row_ab, "Клик=Цель B", func() -> void:
		_lich_pick_mode = "TARGET_B"
		_status_lbl.text = "Клик по полю -> B"
	)
	_pick_btn_zone = _add_btn(_pick_row_ab, "Клик=Зона", func() -> void:
		_lich_pick_mode = "ZONE"
		_status_lbl.text = "ЛКМ зажать = зона, ПКМ = убрать"
	)
	_clear_zone_btn = _add_btn(_pick_row_ab, "Сброс", func() -> void:
		_picked_cells.clear()
		_update_pick_label()
		_refresh_draft_overlay()
	)

	_pick_info_lbl = Label.new()
	_pick_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_pick_info_lbl)

	var row1 := HBoxContainer.new()
	vb.add_child(row1)
	_cd_spin = SpinBox.new()
	_cd_spin.min_value = 1
	_cd_spin.max_value = 5
	_cd_spin.value = 1
	_cd_spin.prefix = "CD:"
	row1.add_child(_cd_spin)

	_dist_spin = SpinBox.new()
	_dist_spin.min_value = 1
	_dist_spin.max_value = 12
	_dist_spin.value = 1
	_dist_spin.prefix = "Дист:"
	row1.add_child(_dist_spin)

	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	_width_op_spin = SpinBox.new()
	_width_op_spin.min_value = 1
	_width_op_spin.max_value = 5
	_width_op_spin.value = 1
	_width_op_spin.prefix = "Шир:"
	row2.add_child(_width_op_spin)

	_bridges_spin = SpinBox.new()
	_bridges_spin.min_value = 1
	_bridges_spin.max_value = 3
	_bridges_spin.value = 2
	_bridges_spin.prefix = "Мосты:"
	row2.add_child(_bridges_spin)

	_dir_opt = OptionButton.new()
	for d_opt: Dictionary in DIR_OPTIONS:
		_dir_opt.add_item(String(d_opt["label"]))
	vb.add_child(_dir_opt)

	_shape_opt = OptionButton.new()
	for sh_s: String in SHAPES:
		_shape_opt.add_item("Форма: " + sh_s)
	_shape_opt.item_selected.connect(func(_i: int) -> void: _update_ability_inspector_visibility())
	vb.add_child(_shape_opt)

	_pattern_opt = OptionButton.new()
	for pt_s: String in ["UNIFORM", "SHEAR", "SPLIT"]:
		_pattern_opt.add_item("Паттерн: " + pt_s)
	vb.add_child(_pattern_opt)

	_carry_chk = CheckBox.new()
	_carry_chk.text = "Переносить актёров"
	_carry_chk.button_pressed = true
	vb.add_child(_carry_chk)

	_wave_spin = SpinBox.new()
	_wave_spin.min_value = 0.05
	_wave_spin.max_value = 1.0
	_wave_spin.step = 0.05
	_wave_spin.value = 0.35
	_wave_spin.prefix = "Волна:"
	vb.add_child(_wave_spin)

	_summon_arch_opt = OptionButton.new()
	for aname: String in ["STALKER", "CHARGER", "LEAPER", "SENTINEL", "LICH_AVATAR"]:
		_summon_arch_opt.add_item("Призыв: " + aname)
	vb.add_child(_summon_arch_opt)

	_primed_chk = CheckBox.new()
	_primed_chk.text = "Сразу взвести (fuse=2)"
	vb.add_child(_primed_chk)

	_add_btn(vb, "+ Добавить атаку на ход T", _on_add_lich_move)

	_moves_list_box = VBoxContainer.new()
	vb.add_child(_moves_list_box)
	return scroll


func _build_cutscene_layer(host: Control) -> Control:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	scroll.add_child(vb)

	_say_edit = LineEdit.new()
	_say_edit.placeholder_text = "Текст реплики Лича..."
	vb.add_child(_say_edit)

	_tone_opt = OptionButton.new()
	for tn: String in ["MOCKING", "ANNOYED", "DRAMATIC", "WHISPER"]:
		_tone_opt.add_item(tn)
	vb.add_child(_tone_opt)

	_wait_confirm_chk = CheckBox.new()
	_wait_confirm_chk.text = "Ждать Enter"
	vb.add_child(_wait_confirm_chk)

	_add_btn(vb, "+ Реплика Лича", func() -> void:
		var txt: String = _say_edit.text.strip_edges()
		if txt.is_empty():
			return
		var t_entry: Dictionary = CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)
		(t_entry["cutscene"] as Array).append(CBScriptedSequence.step_lich_say(txt, _tone_opt.selected as CBTypes.VoiceTone, "DRAMATIC_BANNER", _wait_confirm_chk.button_pressed))
		_say_edit.text = ""
		call_deferred("_refresh_ui_lists")
	)
	_add_btn(vb, "+ Камера: Лич", func() -> void:
		(CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)["cutscene"] as Array).append(CBScriptedSequence.step_camera("LICH", 0.68, 0.4))
		call_deferred("_refresh_ui_lists")
	)
	_add_btn(vb, "+ Камера: Сброс", func() -> void:
		(CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)["cutscene"] as Array).append(CBScriptedSequence.step_camera(null, 1.0, 0.35))
		call_deferred("_refresh_ui_lists")
	)
	_add_btn(vb, "+ Лэттербокс (Вкл)", func() -> void:
		(CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)["cutscene"] as Array).append(CBScriptedSequence.step_lock_ui(true, true))
		call_deferred("_refresh_ui_lists")
	)
	_add_btn(vb, "+ Лэттербокс (Выкл)", func() -> void:
		(CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)["cutscene"] as Array).append(CBScriptedSequence.step_lock_ui(false, false))
		call_deferred("_refresh_ui_lists")
	)

	var cam_side_row := HBoxContainer.new()
	vb.add_child(cam_side_row)
	_cutscene_cam_side_opt = OptionButton.new()
	for cs_lbl: String in ["Низ (0°)", "Право (90°)", "Верх (180°)", "Лево (270°)"]:
		_cutscene_cam_side_opt.add_item(cs_lbl)
	_cutscene_cam_side_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cam_side_row.add_child(_cutscene_cam_side_opt)
	_add_btn(cam_side_row, "+ Поворот камеры", func() -> void:
		var side_sel: int = _cutscene_cam_side_opt.selected
		(CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)["cutscene"] as Array).append(CBScriptedSequence.step_camera_side(side_sel, 0.45))
		call_deferred("_refresh_ui_lists")
	)

	var cam_mode_row := HBoxContainer.new()
	vb.add_child(cam_mode_row)
	_cutscene_cam_mode_opt = OptionButton.new()
	for cm_lbl: String in ["Центр арены", "За героем"]:
		_cutscene_cam_mode_opt.add_item(cm_lbl)
	_cutscene_cam_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cam_mode_row.add_child(_cutscene_cam_mode_opt)
	_add_btn(cam_mode_row, "+ Режим камеры", func() -> void:
		var mode_sel: int = _cutscene_cam_mode_opt.selected
		(CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)["cutscene"] as Array).append(CBScriptedSequence.step_camera_mode(mode_sel))
		call_deferred("_refresh_ui_lists")
	)
	_add_btn(vb, "▶ Превью катсцены хода T", func() -> void:
		var steps_raw: Array = CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx).get("cutscene", []) as Array
		var steps: Array[Dictionary] = []
		for sv: Variant in steps_raw:
			if sv is Dictionary:
				steps.append((sv as Dictionary).duplicate(true))
		if not steps.is_empty():
			_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
			_input_gateway.external_blocked = false
			_stage_director.play_sequence("STUDIO_PREVIEW", steps)
	)

	_cutscene_list_box = VBoxContainer.new()
	vb.add_child(_cutscene_list_box)
	return scroll


func _update_ability_inspector_visibility() -> void:
	if _move_opt == null:
		return
	var mv: String = ALL_MOVES[_move_opt.selected]
	var is_center: bool = mv in ["HAND_SLAM", "PLACE_TRAP", "SUMMON_RARE_ENEMY", "SPAWN_RICOCHET", "SPAWN_INCUBATOR"]
	var is_custom_paint: bool = (mv == "CUSTOM_TEAR") or (mv == "HAND_SLAM" and SHAPES[_shape_opt.selected] == "CUSTOM")
	var is_line: bool = mv in ["SWAP_BLOCKS", "PUSH_TREE", "STONE_BARRAGE", "SHIFT_ROW", "SYMMETRY_SHIFT", "TEAR_ARENA", "SPLIT_TEAR", "COMPRESS_ARENA"]

	_pick_btn_a.visible = not is_custom_paint
	_pick_btn_a.text = "Клик=Центр" if is_center else "Клик=Начало A"
	_pick_btn_b.visible = is_line
	_pick_btn_b.text = "Клик=Конец B"
	_pick_btn_zone.visible = is_custom_paint
	_clear_zone_btn.visible = is_custom_paint
	if is_custom_paint:
		_lich_pick_mode = "ZONE"
	elif is_center and _lich_pick_mode == "TARGET_B":
		_lich_pick_mode = "CENTER"
	elif _lich_pick_mode == "ZONE" or _lich_pick_mode == "NONE":
		_lich_pick_mode = "CENTER" if is_center else "TARGET_A"

	_shape_opt.visible = (mv == "HAND_SLAM")
	_wave_spin.visible = (mv == "HAND_SLAM")
	_dir_opt.visible = mv in ["STONE_BARRAGE", "PUSH_TREE", "SHIFT_ROW", "SYMMETRY_SHIFT", "TEAR_ARENA", "SPLIT_TEAR", "COMPRESS_ARENA"]
	_dist_spin.visible = mv in ["STONE_BARRAGE", "PUSH_TREE", "SHIFT_ROW", "SYMMETRY_SHIFT", "COMPRESS_ARENA"]
	_width_op_spin.visible = mv in ["SHIFT_ROW", "SYMMETRY_SHIFT", "TEAR_ARENA"]
	_bridges_spin.visible = mv in ["TEAR_ARENA", "SPLIT_TEAR"]
	_carry_chk.visible = mv in ["SHIFT_ROW", "SYMMETRY_SHIFT"]
	_pattern_opt.visible = mv in ["SHIFT_ROW", "SYMMETRY_SHIFT"]
	_summon_arch_opt.visible = (mv == "SUMMON_RARE_ENEMY")
	_update_pick_label()
	_refresh_draft_overlay()


func _unhandled_input(event: InputEvent) -> void:
	if _is_playtesting:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_is_lmb_held = mb.pressed
			_last_drag_cell = Vector2i(99999, 99999)
			if mb.pressed and not _is_point_over_ui(mb.position):
				_handle_grid_pointer(mb.position, false, false)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_rmb_held = mb.pressed
			_last_drag_cell = Vector2i(99999, 99999)
			if mb.pressed and not _is_point_over_ui(mb.position):
				_handle_grid_pointer(mb.position, true, false)
	elif event is InputEventMouseMotion and (_is_lmb_held or _is_rmb_held):
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if not _is_point_over_ui(mm.position):
			_handle_grid_pointer(mm.position, _is_rmb_held, true)


func _handle_grid_pointer(screen_pos: Vector2, is_erase: bool, is_drag: bool) -> void:
	if _camera == null or not _camera.is_inside_tree():
		return
	var ray_o: Vector3 = _camera.project_ray_origin(screen_pos)
	var ray_d: Vector3 = _camera.project_ray_normal(screen_pos)
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(ray_o, ray_d)
	if hit == null:
		return
	var hp: Vector3 = hit as Vector3
	var cell := Vector2i(roundi(hp.x), roundi(hp.z))
	if is_drag and cell == _last_drag_cell:
		return
	_last_drag_cell = cell
	if is_erase:
		_on_grid_cell_erased(cell)
	else:
		_on_grid_cell_clicked(cell, is_drag)


func _on_grid_cell_clicked(cell: Vector2i, is_drag: bool = false) -> void:
	var ph: Dictionary = _cur_phase()
	match _active_layer:
		StudioLayer.TERRAIN:
			if _terrain_pick_morph_center:
				if not is_drag:
					_morph_center = cell
					if _morph_center_lbl != null:
						_morph_center_lbl.text = "Центр морфа: (%d, %d)" % [_morph_center.x, _morph_center.y]
					var te_m: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, _cur_turn_idx)
					for lm_v: Variant in (te_m.get("lich_moves", []) as Array):
						if lm_v is Dictionary and String((lm_v as Dictionary).get("move", "")) == "ARENA_MORPH":
							(lm_v as Dictionary)["target_a"] = [_morph_center.x, _morph_center.y]
							(lm_v as Dictionary)["target_b"] = [_morph_center.x, _morph_center.y]
							((lm_v as Dictionary)["params"] as Dictionary)["center"] = [_morph_center.x, _morph_center.y]
					_refresh_preview()
				return
			var tile_id: int = int(_terrain_brush.split(":")[1])
			_apply_tile_edit(ph, cell, tile_id)
			_refresh_preview()
		StudioLayer.OBJECTS:
			if _object_brush == "PLAYER":
				if not is_drag:
					ph["player_start"] = [cell.x, cell.y]
					_refresh_preview()
			elif _object_brush.begins_with("TILE:"):
				var otile: int = int(_object_brush.split(":")[1])
				_apply_tile_edit(ph, cell, otile)
				_refresh_preview()
			elif _object_brush.begins_with("ENEMY:") and not is_drag:
				var arch: int = int(_object_brush.split(":")[1])
				var en_dict: Dictionary = {"x": cell.x, "y": cell.y, "archetype": arch, "hp": 1 if arch == int(CBTypes.EnemyArchetype.LICH_AVATAR) else 2}
				if _paint_target_mode == "PHASE":
					var ins: Array = ph.get("initial_enemies", []) as Array
					ins.append(en_dict)
					ph["initial_enemies"] = ins
				else:
					var te2: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, _cur_turn_idx)
					var sps: Array = te2.get("spawns", []) as Array
					sps.append(en_dict)
					te2["spawns"] = sps
				_refresh_preview()
		StudioLayer.ATTACKS:
			var mv: String = ALL_MOVES[_move_opt.selected]
			var is_custom_paint: bool = (mv == "CUSTOM_TEAR") or (mv == "HAND_SLAM" and SHAPES[_shape_opt.selected] == "CUSTOM")
			var is_line: bool = mv in ["SWAP_BLOCKS", "PUSH_TREE", "STONE_BARRAGE", "SHIFT_ROW", "SYMMETRY_SHIFT", "TEAR_ARENA", "SPLIT_TEAR", "COMPRESS_ARENA"]
			if is_custom_paint:
				if not _picked_cells.has(cell):
					_picked_cells.append(cell)
				_picked_a = cell
				_update_pick_label()
				_refresh_draft_overlay()
			elif is_line:
				if is_drag:
					_picked_b = cell
					_sync_line_ab_to_dir_and_dist()
					_lich_pick_mode = "TARGET_A"
				elif _lich_pick_mode == "TARGET_B":
					_picked_b = cell
					_sync_line_ab_to_dir_and_dist()
					_lich_pick_mode = "TARGET_A"
				else:
					_picked_a = cell
					_picked_b = cell
					_lich_pick_mode = "TARGET_B"
				_update_pick_label()
				_refresh_draft_overlay()
			elif not is_drag:
				_picked_a = cell
				_picked_b = cell
				_update_pick_label()
				_refresh_draft_overlay()


func _on_grid_cell_erased(cell: Vector2i) -> void:
	var ph: Dictionary = _cur_phase()
	match _active_layer:
		StudioLayer.TERRAIN:
			if _paint_target_mode == "PHASE":
				var ovs: Array = ph.get("tiles_override", []) as Array
				for i: int in range(ovs.size() - 1, -1, -1):
					var od: Dictionary = ovs[i] as Dictionary
					if int(od.get("x", 0)) == cell.x and int(od.get("y", 0)) == cell.y:
						ovs.remove_at(i)
				ph["tiles_override"] = ovs
			else:
				_apply_tile_edit(ph, cell, int(CBTypes.TileType.FLOOR))
			_refresh_preview()
		StudioLayer.OBJECTS:
			_erase_enemies_at(ph, cell)
			_apply_tile_edit(ph, cell, int(CBTypes.TileType.FLOOR))
			_refresh_preview()
		StudioLayer.ATTACKS:
			if _picked_cells.has(cell):
				_picked_cells.erase(cell)
				_update_pick_label()
				_refresh_draft_overlay()
			else:
				var te: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, _cur_turn_idx)
				var lms: Array = te.get("lich_moves", []) as Array
				var removed: bool = false
				for mi: int in range(lms.size() - 1, -1, -1):
					var md: Dictionary = lms[mi] as Dictionary
					var ta: Array = md.get("target_a", [999, 999]) as Array
					var tb: Array = md.get("target_b", [999, 999]) as Array
					var hit: bool = (ta.size() >= 2 and int(ta[0]) == cell.x and int(ta[1]) == cell.y) or (tb.size() >= 2 and int(tb[0]) == cell.x and int(tb[1]) == cell.y)
					if not hit:
						for cv: Variant in (md.get("cells", []) as Array):
							var ca: Array = cv as Array
							if ca.size() >= 2 and int(ca[0]) == cell.x and int(ca[1]) == cell.y:
								hit = true
								break
					if hit:
						lms.remove_at(mi)
						removed = true
				if removed:
					_refresh_preview()


func _apply_tile_edit(ph: Dictionary, cell: Vector2i, tile_id: int) -> void:
	if _paint_target_mode == "PHASE":
		var ovs: Array = ph.get("tiles_override", []) as Array
		for i: int in range(ovs.size() - 1, -1, -1):
			var od: Dictionary = ovs[i] as Dictionary
			if int(od.get("x", 0)) == cell.x and int(od.get("y", 0)) == cell.y:
				ovs.remove_at(i)
		ovs.append({"x": cell.x, "y": cell.y, "tile": tile_id})
		ph["tiles_override"] = ovs
	else:
		var te: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, _cur_turn_idx)
		var has_morph_on_turn: bool = false
		for lm_v: Variant in (te.get("lich_moves", []) as Array):
			if lm_v is Dictionary and String((lm_v as Dictionary).get("move", "")) == "ARENA_MORPH":
				has_morph_on_turn = true
				var m_params: Dictionary = (lm_v as Dictionary).get("params", {}) as Dictionary
				var pedits: Array = m_params.get("post_edits", []) as Array
				for pi: int in range(pedits.size() - 1, -1, -1):
					var ped: Dictionary = pedits[pi] as Dictionary
					if int(ped.get("x", 0)) == cell.x and int(ped.get("y", 0)) == cell.y:
						pedits.remove_at(pi)
				pedits.append({"x": cell.x, "y": cell.y, "tile": tile_id})
				m_params["post_edits"] = pedits
				(lm_v as Dictionary)["params"] = m_params
		if not has_morph_on_turn:
			var aes: Array = te.get("arena_edits", []) as Array
			for i2: int in range(aes.size() - 1, -1, -1):
				var aed: Dictionary = aes[i2] as Dictionary
				if int(aed.get("x", 0)) == cell.x and int(aed.get("y", 0)) == cell.y:
					aes.remove_at(i2)
			aes.append({"x": cell.x, "y": cell.y, "tile": tile_id})
			te["arena_edits"] = aes


func _erase_enemies_at(ph: Dictionary, cell: Vector2i) -> void:
	var ins: Array = ph.get("initial_enemies", []) as Array
	for i: int in range(ins.size() - 1, -1, -1):
		var ed: Dictionary = ins[i] as Dictionary
		if int(ed.get("x", 0)) == cell.x and int(ed.get("y", 0)) == cell.y:
			ins.remove_at(i)
	ph["initial_enemies"] = ins
	var te: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, _cur_turn_idx)
	var sps: Array = te.get("spawns", []) as Array
	for j: int in range(sps.size() - 1, -1, -1):
		var sd: Dictionary = sps[j] as Dictionary
		if int(sd.get("x", 0)) == cell.x and int(sd.get("y", 0)) == cell.y:
			sps.remove_at(j)
	te["spawns"] = sps


func _sync_line_ab_to_dir_and_dist() -> void:
	if _picked_a == _picked_b:
		return
	var delta: Vector2i = _picked_b - _picked_a
	var cdir := Vector2i(signi(delta.x), 0) if absi(delta.x) >= absi(delta.y) else Vector2i(0, signi(delta.y))
	for di: int in range(DIR_OPTIONS.size()):
		var da: Array = DIR_OPTIONS[di]["dir"] as Array
		if int(da[0]) == cdir.x and int(da[1]) == cdir.y:
			_dir_opt.select(di)
			break
	if _dist_spin != null:
		_dist_spin.value = clampi(CBTypes.manhattan(_picked_a, _picked_b), 1, 12)


func _is_lock_target_mode() -> bool:
	if _target_mode_opt == null:
		return false
	return TARGET_MODES[clampi(_target_mode_opt.selected, 0, TARGET_MODES.size() - 1)] == "LOCK_PLAYER"


func _lock_preview_target() -> Vector2i:
	var off := Vector2i(int(_offset_x_spin.value) if _offset_x_spin != null else 0, int(_offset_y_spin.value) if _offset_y_spin != null else 0)
	var ps: Variant = _cur_phase().get("player_start", [0, 0])
	if ps is Array and (ps as Array).size() >= 2:
		var pa: Array = ps as Array
		return Vector2i(int(pa[0]), int(pa[1])) + off
	return off


func _refresh_draft_overlay() -> void:
	if _draft_overlay_root == null:
		return
	for ch: Node in _draft_overlay_root.get_children():
		_draft_overlay_root.remove_child(ch)
		ch.free()
	if _is_playtesting:
		return
	if _active_layer == StudioLayer.TERRAIN and _terrain_pick_morph_center:
		var m_c: Node3D = CBMeshFactory.create_telegraph_marker("BOSS_WARN_2")
		m_c.position = CBMeshFactory.tile_to_world(_morph_center, 0.07)
		_draft_overlay_root.add_child(m_c)
		return
	if _active_layer != StudioLayer.ATTACKS or _move_opt == null:
		return
	var mv: String = ALL_MOVES[_move_opt.selected]
	var is_lock: bool = _is_lock_target_mode()
	var anchor: Vector2i = _lock_preview_target() if is_lock else _picked_a
	var is_custom_paint: bool = (mv == "CUSTOM_TEAR") or (mv == "HAND_SLAM" and SHAPES[_shape_opt.selected] == "CUSTOM")
	if is_custom_paint:
		var mk_kind: String = "TEAR" if mv == "CUSTOM_TEAR" else "BOSS_SLAM_DANGER"
		for c: Vector2i in _picked_cells:
			var shifted: Vector2i = c + (anchor - _picked_a) if is_lock else c
			var mc: Node3D = CBMeshFactory.create_telegraph_marker(mk_kind)
			mc.position = CBMeshFactory.tile_to_world(shifted, 0.065)
			mc.set_meta("preview_lock", is_lock)
			_draft_overlay_root.add_child(mc)
		return
	var is_line: bool = mv in ["SWAP_BLOCKS", "PUSH_TREE", "STONE_BARRAGE", "SHIFT_ROW", "SYMMETRY_SHIFT", "TEAR_ARENA", "SPLIT_TEAR", "COMPRESS_ARENA"]
	if is_line:
		var d_arr: Array = DIR_OPTIONS[_dir_opt.selected]["dir"] as Array
		var dir_v := Vector2i(int(d_arr[0]), int(d_arr[1]))
		var steps: int = maxi(1, CBTypes.manhattan(_picked_a, _picked_b))
		var step_v := Vector2i(signi(_picked_b.x - _picked_a.x), 0) if absi(_picked_b.x - _picked_a.x) >= absi(_picked_b.y - _picked_a.y) else Vector2i(0, signi(_picked_b.y - _picked_a.y))
		var line_end: Vector2i = anchor + (_picked_b - _picked_a)
		if _picked_a == _picked_b:
			var ma: Node3D = CBMeshFactory.create_telegraph_marker("SWAP", dir_v)
			ma.position = CBMeshFactory.tile_to_world(anchor, 0.065)
			ma.set_meta("preview_lock", is_lock)
			_draft_overlay_root.add_child(ma)
		else:
			var cur: Vector2i = anchor
			for _i: int in range(mini(steps + 1, 20)):
				var ml: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_SAFE" if mv != "TEAR_ARENA" and mv != "SPLIT_TEAR" else "TEAR", step_v)
				ml.position = CBMeshFactory.tile_to_world(cur, 0.065)
				ml.set_meta("preview_lock", is_lock)
				_draft_overlay_root.add_child(ml)
				if cur == line_end:
					break
				cur += step_v
		return
	var is_center: bool = mv in ["HAND_SLAM", "PLACE_TRAP", "SUMMON_RARE_ENEMY", "SPAWN_RICOCHET", "SPAWN_INCUBATOR"]
	if is_center:
		var mc_c: Node3D = CBMeshFactory.create_telegraph_marker("BOSS_WARN_2")
		mc_c.position = CBMeshFactory.tile_to_world(anchor, 0.065)
		mc_c.set_meta("preview_lock", is_lock)
		_draft_overlay_root.add_child(mc_c)


func _add_or_update_terrain_morph() -> void:
	var ph: Dictionary = _cur_phase()
	var te: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, _cur_turn_idx)
	var lms: Array = te.get("lich_moves", []) as Array
	var existing_post: Array = []
	for i: int in range(lms.size() - 1, -1, -1):
		var md_e: Dictionary = lms[i] as Dictionary
		if String(md_e.get("move", "")) == "ARENA_MORPH":
			existing_post = ((md_e.get("params", {}) as Dictionary).get("post_edits", []) as Array).duplicate(true)
			lms.remove_at(i)
	var morph_md: Dictionary = {
		"move": "ARENA_MORPH",
		"target_a": [_morph_center.x, _morph_center.y],
		"target_b": [_morph_center.x, _morph_center.y],
		"dir": [0, 0],
		"cells": [],
		"countdown": int(_morph_cd_spin.value),
		"params": {
			"mask": MASKS[_morph_opt.selected],
			"width": int(_morph_w_spin.value),
			"height": int(_morph_h_spin.value),
			"walled": _morph_walled_chk.button_pressed,
			"center": [_morph_center.x, _morph_center.y],
			"post_edits": existing_post,
		},
	}
	lms.append(morph_md)
	te["lich_moves"] = lms
	_refresh_preview()


func _remove_terrain_morph() -> void:
	var te: Dictionary = CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)
	var lms: Array = te.get("lich_moves", []) as Array
	for i: int in range(lms.size() - 1, -1, -1):
		if String((lms[i] as Dictionary).get("move", "")) == "ARENA_MORPH":
			lms.remove_at(i)
	te["lich_moves"] = lms
	_refresh_preview()


func _on_add_lich_move() -> void:
	var mv_str: String = ALL_MOVES[_move_opt.selected]
	var d_arr: Array = DIR_OPTIONS[_dir_opt.selected]["dir"] as Array
	var target_mode: String = TARGET_MODES[clampi(_target_mode_opt.selected, 0, TARGET_MODES.size() - 1)] if _target_mode_opt != null else "ABSOLUTE"
	var off := Vector2i(int(_offset_x_spin.value) if _offset_x_spin != null else 0, int(_offset_y_spin.value) if _offset_y_spin != null else 0)
	var is_lock: bool = target_mode == "LOCK_PLAYER"
	var ta: Vector2i = _lock_preview_target() if is_lock else _picked_a
	var tb: Vector2i = ta + (_picked_b - _picked_a) if is_lock else _picked_b
	var cells_arr: Array = []
	if mv_str == "CUSTOM_TEAR" or (mv_str == "HAND_SLAM" and SHAPES[_shape_opt.selected] == "CUSTOM"):
		for c: Vector2i in _picked_cells:
			var shifted: Vector2i = c + (ta - _picked_a) if is_lock else c
			cells_arr.append([shifted.x, shifted.y])
	var pat_names: Array[String] = ["UNIFORM", "SHEAR", "SPLIT"]
	var pull_side_str: String = "POS" if (int(d_arr[0]) < 0 or int(d_arr[1]) < 0) else "NEG"
	var params: Dictionary = {
		"distance": int(_dist_spin.value),
		"max_slide": int(_dist_spin.value),
		"steps": int(_dist_spin.value),
		"pull_side": pull_side_str,
		"width": int(_width_op_spin.value),
		"bridges": int(_bridges_spin.value),
		"carry_actors": _carry_chk.button_pressed,
		"pattern": pat_names[_pattern_opt.selected],
		"shape": SHAPES[_shape_opt.selected],
		"wave_strength": float(_wave_spin.value),
		"archetype": _summon_arch_opt.selected,
		"primed": _primed_chk.button_pressed,
		"fuse": 2,
	}
	var md: Dictionary = {
		"move": mv_str,
		"target_mode": target_mode,
		"offset": [off.x, off.y],
		"target_a": [ta.x, ta.y],
		"target_b": [tb.x, tb.y],
		"dir": d_arr,
		"cells": cells_arr,
		"countdown": int(_cd_spin.value),
		"params": params,
	}
	var te: Dictionary = CBEncounterPreset.ensure_turn_entry(_cur_phase(), _cur_turn_idx)
	(te["lich_moves"] as Array).append(md)
	if mv_str == "CUSTOM_TEAR":
		_picked_cells.clear()
		_update_pick_label()
	_refresh_preview()


func toggle_playtest() -> void:
	if _is_playtesting:
		stop_playtest()
	else:
		start_playtest()


func start_playtest() -> void:
	_is_playtesting = true
	_play_btn.text = "■ Стоп"
	_phase_panel.visible = false
	_inspector_panel.visible = false
	_timeline_panel.visible = false
	_play_state = CBWorldState.new()
	_play_state.player_max_hp = preset.player_max_hp
	_play_state.player_hp = preset.player_max_hp
	player.load_preset(preset)
	var res: Dictionary = player.start_phase(_play_state, _cur_phase_idx, _cur_turn_idx)
	_studio_camera_mode = _play_state.camera_mode
	_arena_view.rebuild_from_state(_play_state, true)
	set_studio_camera_side(_play_state.camera_side, 0.0)
	_refresh_draft_overlay()
	_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
	_input_gateway.external_blocked = false
	_run_cutscene_if_any(res.get("cutscene", []) as Array)
	_status_lbl.text = "Тест: Ф%d T%d" % [_cur_phase_idx + 1, _cur_turn_idx]


func stop_playtest() -> void:
	_is_playtesting = false
	_play_btn.text = "▶ Тест"
	_phase_panel.visible = true
	_inspector_panel.visible = true
	_timeline_panel.visible = true
	_input_gateway.external_blocked = true
	if _stage_director.is_playing():
		_stage_director.abort_sequence()
	_refresh_preview()
	_status_lbl.text = "Редактор"


func _on_playtest_move(dir: Vector2i) -> void:
	if not _is_playtesting:
		return
	var world_dir: Vector2i = CBTypes.rotate_input_dir(dir, _studio_camera_side)
	var res: Dictionary = player.step_turn(_play_state, world_dir, _pacing)
	if not bool(res["valid_turn"]):
		_arena_view.sync_after_turn(_play_state, res["events"] as Array[CBTypes.TurnEvent])
		return
	var tr: String = String(res["transition"])
	if tr == "NEXT_PHASE" or tr == "RESPAWN_CHECKPOINT":
		_studio_camera_mode = _play_state.camera_mode
		_arena_view.rebuild_from_state(_play_state, true)
		set_studio_camera_side(_play_state.camera_side, 0.35)
	else:
		_arena_view.sync_after_turn(_play_state, res["events"] as Array[CBTypes.TurnEvent])
	_sfx_player.play_turn_events(res["events"] as Array[CBTypes.TurnEvent])
	var morphed: bool = false
	for ev: CBTypes.TurnEvent in (res["events"] as Array[CBTypes.TurnEvent]):
		if ev.type == CBTypes.EventType.BOSS_HAND_SLAM:
			_lich_presence.play_hand_slam_pose(CBMeshFactory.tile_to_world(ev.pos, 0.0))
		elif ev.type == CBTypes.EventType.BOSS_ARENA_MORPHED:
			morphed = true
	if morphed:
		_arena_view.rebuild_from_state(_play_state, false)
		_lich_presence.frame_for_board(_play_state, false, _studio_camera_side)
		_frame_studio_camera(_play_state, false)
	elif _studio_camera_mode == int(CBTypes.CameraMode.FOLLOW_HERO):
		_lich_presence.frame_for_board(_play_state, false, _studio_camera_side)
		_frame_studio_camera(_play_state, false)
	_run_cutscene_if_any(res.get("cutscene", []) as Array)
	if tr == "ENCOUNTER_VICTORY":
		_status_lbl.text = "ПОБЕДА В ПРЕСЕТЕ!"
	else:
		_status_lbl.text = "Тест: Ф%d T%d HP:%d" % [player.phase_index + 1, player.phase_turn, _play_state.player_hp]


func _run_cutscene_if_any(raw_steps: Array) -> void:
	if raw_steps.is_empty():
		return
	var steps: Array[Dictionary] = []
	for sv: Variant in raw_steps:
		if sv is Dictionary:
			steps.append((sv as Dictionary).duplicate(true))
	if not steps.is_empty():
		_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
		_stage_director.play_sequence("STUDIO_CUTSCENE", steps)


func _on_cutscene_confirm() -> void:
	_stage_director.on_confirm_pressed()


func _on_cutscene_skip(held: bool) -> void:
	_stage_director.set_skip_held(held)


func _on_director_finished(_seq_id: String) -> void:
	if _is_playtesting:
		_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
	else:
		_input_gateway.external_blocked = true


func _on_director_lich_pose(pose: String, _target: Variant) -> void:
	if pose == "DRAMATIC_RAISE":
		_lich_presence.play_dramatic_raise_pose()
	elif pose == "ACTION_GESTURE":
		_lich_presence.play_action_gesture()
	elif pose == "SWEEP_ARC":
		_lich_presence.play_sweep_pose()
	else:
		_lich_presence.sync_hands(false, Vector3.ZERO)


func _on_studio_camera_rotate(delta: int) -> void:
	if not _is_playtesting:
		return
	set_studio_camera_side(_studio_camera_side + delta, 0.35)


func _on_director_camera_side(side: int, duration: float) -> void:
	set_studio_camera_side(side, duration)


func _on_director_camera_mode(mode: int) -> void:
	_studio_camera_mode = clampi(mode, 0, 1)
	if _is_playtesting:
		_play_state.camera_mode = _studio_camera_mode
		_frame_studio_camera(_play_state, false)


func _on_director_camera_direct(target: Variant, zoom_mul: float, duration: float) -> void:
	if _camera == null:
		return
	var st: CBWorldState = _play_state if _is_playtesting else player.build_preview_state(_cur_phase_idx, _cur_turn_idx)
	var span_x: float = float(st.board_max.x - st.board_min.x + 1)
	var span_y: float = float(st.board_max.y - st.board_min.y + 4)
	var base_size: float = 12.2 if (_is_playtesting and _studio_camera_mode == int(CBTypes.CameraMode.FOLLOW_HERO)) else maxf(13.0, maxf(span_x / 1.15, (span_y + 3.0) * 0.95))
	var target_size: float = clampf(base_size * clampf(zoom_mul, 0.4, 1.35), 5.5, 22.0)

	var focus_world: Vector3 = Vector3(_studio_camera_anchor.x, 0.0, _studio_camera_anchor.y)
	if target is String and String(target) == "LICH" and _lich_presence != null:
		focus_world = _lich_presence.get_face_anchor_world_pos()
	elif target is String and String(target) == "HERO":
		focus_world = CBMeshFactory.tile_to_world(st.player_pos, 0.5)
	elif target is Vector2i:
		focus_world = CBMeshFactory.tile_to_world(target as Vector2i, 0.0)
	elif target is Vector3:
		focus_world = target as Vector3

	var target_pos: Vector3 = focus_world + _camera.transform.basis.z * 24.0
	if _camera_orbit_tween != null and is_instance_valid(_camera_orbit_tween):
		_camera_orbit_tween.kill()
		_camera_orbit_tween = null
	if duration <= 0.0 or not is_inside_tree():
		_camera.size = target_size
		if _camera.is_inside_tree():
			_camera.global_position = target_pos
		else:
			_camera.position = target_pos
		return
	_camera_orbit_tween = create_tween().set_parallel(true)
	_camera_orbit_tween.tween_property(_camera, "global_position" if _camera.is_inside_tree() else "position", target_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_camera_orbit_tween.tween_property(_camera, "size", target_size, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _on_director_camera_release(duration: float) -> void:
	if _camera == null:
		return
	var st: CBWorldState = _play_state if _is_playtesting else player.build_preview_state(_cur_phase_idx, _cur_turn_idx)
	_frame_studio_camera(st, duration <= 0.0)


func _compute_studio_anchor(st: CBWorldState, immediate: bool) -> Vector2:
	var lich_dir: Vector2i = CBTypes.rotate_input_dir(Vector2i(0, -1), _studio_camera_side)
	if _is_playtesting and _studio_camera_mode == int(CBTypes.CameraMode.FOLLOW_HERO):
		var desired := Vector2(float(st.player_pos.x) + float(lich_dir.x) * 0.85, float(st.player_pos.y) + float(lich_dir.y) * 0.85)
		if immediate:
			_studio_camera_anchor = desired
		else:
			var dx: float = desired.x - _studio_camera_anchor.x
			var dz: float = desired.y - _studio_camera_anchor.y
			if absf(dx) > 3.0 or absf(dz) > 2.5:
				_studio_camera_anchor = desired
		return _studio_camera_anchor
	var cx: float = 0.5 * float(st.board_min.x + st.board_max.x) + float(lich_dir.x) * 1.1
	var cz: float = 0.5 * float(st.board_min.y + st.board_max.y) + float(lich_dir.y) * 1.1
	_studio_camera_anchor = Vector2(cx, cz)
	return _studio_camera_anchor


func _frame_studio_camera(st: CBWorldState, immediate: bool = false) -> void:
	if _camera == null:
		return
	_compute_studio_anchor(st, immediate)
	if immediate or not is_inside_tree():
		_apply_studio_camera_yaw(_studio_camera_yaw_deg, st)
		return
	var target_anchor: Vector2 = _studio_camera_anchor
	var span_x: float = float(st.board_max.x - st.board_min.x + 1)
	var span_y: float = float(st.board_max.y - st.board_min.y + 4)
	var target_size: float = 12.2 if (_is_playtesting and _studio_camera_mode == int(CBTypes.CameraMode.FOLLOW_HERO)) else maxf(13.0, maxf(span_x / 1.15, (span_y + 3.0) * 0.95))
	_camera.size = target_size
	var target_pos: Vector3 = Vector3(target_anchor.x, 0.0, target_anchor.y) + _camera.transform.basis.z * 24.0
	if _camera_orbit_tween != null and is_instance_valid(_camera_orbit_tween):
		_camera_orbit_tween.kill()
	_camera_orbit_tween = create_tween()
	_camera_orbit_tween.tween_property(_camera, "global_position" if _camera.is_inside_tree() else "position", target_pos, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func set_studio_camera_side(side: int, duration: float = 0.35) -> void:
	_studio_camera_side = posmod(side, 4)
	var st: CBWorldState = _play_state if _is_playtesting else player.build_preview_state(_cur_phase_idx, _cur_turn_idx)
	st.camera_side = _studio_camera_side
	var snap: bool = duration <= 0.0 or not is_inside_tree()
	_compute_studio_anchor(st, true)
	_lich_presence.frame_for_board(st, snap, _studio_camera_side)
	var target_yaw: float = CBTypes.camera_side_yaw_deg(_studio_camera_side)
	if _camera_orbit_tween != null and is_instance_valid(_camera_orbit_tween):
		_camera_orbit_tween.kill()
		_camera_orbit_tween = null
	if snap:
		_apply_studio_camera_yaw(target_yaw, st)
		return
	var start_yaw: float = _studio_camera_yaw_deg
	_camera_orbit_tween = create_tween()
	_camera_orbit_tween.tween_method(func(t: float) -> void:
		var yaw: float = rad_to_deg(lerp_angle(deg_to_rad(start_yaw), deg_to_rad(target_yaw), t))
		_apply_studio_camera_yaw(yaw, st)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _apply_studio_camera_yaw(yaw_deg: float, st: CBWorldState) -> void:
	_studio_camera_yaw_deg = yaw_deg
	if _arena_view != null:
		_arena_view.set_camera_orbit(_studio_camera_side, yaw_deg)
	if _camera == null:
		return
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation_degrees = Vector3(-52.0, yaw_deg, 0.0)
	var span_x: float = float(st.board_max.x - st.board_min.x + 1)
	var span_y: float = float(st.board_max.y - st.board_min.y + 4)
	_camera.size = 12.2 if (_is_playtesting and _studio_camera_mode == int(CBTypes.CameraMode.FOLLOW_HERO)) else maxf(13.0, maxf(span_x / 1.15, (span_y + 3.0) * 0.95))
	var anchor := Vector3(_studio_camera_anchor.x, 0.0, _studio_camera_anchor.y)
	var cam_pos: Vector3 = anchor + _camera.transform.basis.z * 24.0
	if _camera.is_inside_tree():
		_camera.global_position = cam_pos
	else:
		_camera.position = cam_pos


func _on_mode_selected(idx: int) -> void:
	var pattern_mode: bool = idx == 0
	preset.schema_version = 2 if pattern_mode else 1
	if _path_edit != null:
		_path_edit.text = MODE_PATHS[clampi(idx, 0, MODE_PATHS.size() - 1)]
	if _status_lbl != null:
		_status_lbl.text = "Паттерн v2" if pattern_mode else "Пресет v1"


func start_playlist_test(start_phase: int = 1) -> void:
	stop_playlist_test()
	_playlist_state = CBWorldState.new()
	_playlist_state.stage = CBTypes.Stage.BOSS_FIGHT
	_playlist_state.biome = CBTypes.Biome.BOSS_SANCTUM
	_playlist_state.player_max_hp = preset.player_max_hp
	_playlist_state.player_hp = preset.player_max_hp
	CBBossPlaylistPlayer.setup_phase(_playlist_state, clampi(start_phase, 1, 5))
	_is_playlist_testing = true
	if _playlist_test_btn != null:
		_playlist_test_btn.text = "■ Стоп плейлиста"
	_refresh_playlist_status()


func stop_playlist_test() -> void:
	_is_playlist_testing = false
	_playlist_state = null
	if _playlist_test_btn != null:
		_playlist_test_btn.text = "▶ Тест плейлиста"


func _on_test_playlist() -> void:
	if _is_playlist_testing:
		stop_playlist_test()
		if _status_lbl != null:
			_status_lbl.text = "Плейлист остановлен"
	else:
		var start_phase: int = (_playlist_phase_opt.selected + 1) if _playlist_phase_opt != null else 1
		start_playlist_test(start_phase)


func _refresh_playlist_status() -> void:
	if _playlist_state == null or _status_lbl == null:
		return
	var s: Dictionary = CBBossPlaylistPlayer.get_status_summary(_playlist_state)
	var mirror := "x=%s y=%s" % [
		str(bool(s.get("mirror_x", false))).to_lower(),
		str(bool(s.get("mirror_y", false))).to_lower(),
	]
	_status_lbl.text = "Плейлист Ф%d | pattern_id=%s | repeat=%s | mirror=%s | adaptive_cd=%d" % [
		int(s.get("phase", 1)),
		String(s.get("pattern_id", "")),
		String(s.get("repeat_mode", "")),
		mirror,
		int(s.get("adaptive_cd", 0)),
	]


func _on_save_json() -> void:
	if _mode_opt != null:
		preset.schema_version = 2 if _mode_opt.selected == 0 else 1
	var err: Error = preset.save_to_file(_path_edit.text.strip_edges())
	_status_lbl.text = "Сохранено!" if err == OK else ("Ошибка: %d" % int(err))


func _on_load_json() -> void:
	var loaded: CBEncounterPreset = CBEncounterPreset.load_from_file(_path_edit.text.strip_edges())
	if loaded != null:
		_load_preset_into_studio(loaded)
		_status_lbl.text = "Загружено!"
	else:
		_status_lbl.text = "Файл не найден"


func _load_preset_into_studio(p: CBEncounterPreset) -> void:
	preset = p
	_cur_phase_idx = 0
	_cur_turn_idx = 0
	_id_edit.text = preset.id
	_title_edit.text = preset.title
	_biome_opt.select(clampi(preset.biome, 0, 3))
	player.load_preset(preset)
	_refresh_preview()


func _on_add_phase() -> void:
	preset.phases.append(CBEncounterPreset.make_empty_phase(preset.phases.size()))
	_cur_phase_idx = preset.phases.size() - 1
	_cur_turn_idx = 0
	call_deferred("_refresh_preview")


func _on_remove_phase() -> void:
	if preset.phases.size() <= 1:
		return
	preset.phases.remove_at(_cur_phase_idx)
	_cur_phase_idx = clampi(_cur_phase_idx, 0, preset.phases.size() - 1)
	_cur_turn_idx = 0
	call_deferred("_refresh_preview")


func _on_add_turn() -> void:
	var ph: Dictionary = _cur_phase()
	var next_t: int = (ph.get("turns", []) as Array).size()
	CBEncounterPreset.ensure_turn_entry(ph, next_t)
	_cur_turn_idx = next_t
	call_deferred("_refresh_preview")


func _on_remove_turn() -> void:
	var ph: Dictionary = _cur_phase()
	var turns: Array = ph.get("turns", []) as Array
	if turns.size() <= 1:
		return
	for i: int in range(turns.size() - 1, -1, -1):
		if int((turns[i] as Dictionary).get("turn", -1)) == _cur_turn_idx:
			turns.remove_at(i)
			break
	_cur_turn_idx = maxi(0, _cur_turn_idx - 1)
	call_deferred("_refresh_preview")


func _refresh_preview() -> void:
	var ph: Dictionary = _cur_phase()
	var sc: Dictionary = ph.get("stop_condition", {}) as Dictionary
	var sc_idx: int = STOP_TYPES.find(String(sc.get("type", "TURN_REACHED")))
	_stop_opt.select(maxi(0, sc_idx))
	_stop_count_spin.set_value_no_signal(float(sc.get("target_count", 1)))
	_loop_turn_spin.set_value_no_signal(float(sc.get("loop_from_turn", 0)))
	_checkpoint_chk.set_pressed_no_signal(bool(ph.get("is_checkpoint", false)))
	_tear_chk.set_pressed_no_signal(bool(ph.get("tear_contract_on_complete", false)))
	if _keep_arena_chk != null:
		_keep_arena_chk.set_pressed_no_signal(bool(ph.get("keep_arena_state", false)))
	if _allow_mirror_x_chk != null:
		_allow_mirror_x_chk.set_pressed_no_signal(bool(ph.get("allow_mirror_x", false)))
	if _allow_mirror_y_chk != null:
		_allow_mirror_y_chk.set_pressed_no_signal(bool(ph.get("allow_mirror_y", false)))
	var cam_side_val: int = posmod(int(ph.get("camera_side", 0)), 4)
	if _camera_side_opt != null:
		_camera_side_opt.select(cam_side_val)
	var cam_mode_val: int = clampi(int(ph.get("camera_mode", 0)), 0, 1)
	_studio_camera_mode = cam_mode_val
	if _camera_mode_opt != null:
		_camera_mode_opt.select(cam_mode_val)
	var m_idx: int = MASKS.find(String(ph.get("arena_mask", "WALLED_9X9")))
	_mask_opt.select(maxi(0, m_idx))
	if _width_spin != null:
		_width_spin.set_value_no_signal(float(ph.get("arena_width", 9)))
	if _height_spin != null:
		_height_spin.set_value_no_signal(float(ph.get("arena_height", 9)))
	if _walled_chk != null:
		_walled_chk.set_pressed_no_signal(bool(ph.get("arena_walled", true)))
	var mode_txt: String = "Ход T%d" % _cur_turn_idx if _paint_target_mode == "TURN" else "База фазы (T0)"
	if _paint_mode_btn != null:
		_paint_mode_btn.text = "Кисть -> " + mode_txt
	if _obj_paint_mode_btn != null:
		_obj_paint_mode_btn.text = "Ставить на -> " + mode_txt

	player.load_preset(preset)
	var st: CBWorldState = player.build_preview_state(_cur_phase_idx, _cur_turn_idx)
	if _arena_size_lbl != null:
		var bw: int = st.board_max.x - st.board_min.x + 1
		var bh: int = st.board_max.y - st.board_min.y + 1
		_arena_size_lbl.text = "Размер арены: %d × %d" % [bw, bh]
	_arena_view.rebuild_from_state(st, false)
	set_studio_camera_side(int(ph.get("camera_side", 0)), 0.0)
	_refresh_draft_overlay()
	_refresh_ui_lists()


func _refresh_ui_lists() -> void:
	for ch: Node in _phase_buttons_box.get_children():
		_phase_buttons_box.remove_child(ch)
		ch.free()
	for i: int in range(preset.phases.size()):
		var p_i: int = i
		var b := Button.new()
		b.text = "Ф%d" % (i + 1)
		b.modulate = Color("#f4b41b") if i == _cur_phase_idx else Color("#cfc6b8")
		b.pressed.connect(func() -> void:
			_cur_phase_idx = p_i
			_cur_turn_idx = 0
			call_deferred("_refresh_preview")
		)
		_phase_buttons_box.add_child(b)

	for ch2: Node in _timeline_box.get_children():
		_timeline_box.remove_child(ch2)
		ch2.free()
	var ph: Dictionary = _cur_phase()
	for tv: Variant in (ph.get("turns", []) as Array):
		var td: Dictionary = tv as Dictionary
		var t_idx: int = int(td.get("turn", 0))
		var marks: String = ""
		if not (td.get("arena_edits", []) as Array).is_empty() or not (td.get("spawns", []) as Array).is_empty():
			marks += "А"
		if not (td.get("lich_moves", []) as Array).is_empty():
			marks += "Л"
		if not (td.get("cutscene", []) as Array).is_empty():
			marks += "К"
		var tb := Button.new()
		tb.text = ("T%d [%s]" % [t_idx, marks]) if not marks.is_empty() else ("T%d" % t_idx)
		tb.modulate = Color("#73eff7") if t_idx == _cur_turn_idx else Color("#cfc6b8")
		tb.pressed.connect(func() -> void:
			_cur_turn_idx = t_idx
			call_deferred("_refresh_preview")
		)
		_timeline_box.add_child(tb)

	for ch3: Node in _moves_list_box.get_children():
		_moves_list_box.remove_child(ch3)
		ch3.free()
	var te: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, _cur_turn_idx)
	var lms: Array = te.get("lich_moves", []) as Array
	for mi: int in range(lms.size()):
		var m_idx_local: int = mi
		var md: Dictionary = lms[mi] as Dictionary
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (cd=%d)" % [String(md.get("move", "")), int(md.get("countdown", 1))]
		row.add_child(lbl)
		_add_btn(row, "X", func() -> void:
			if m_idx_local < lms.size():
				lms.remove_at(m_idx_local)
			call_deferred("_refresh_preview")
		)
		_moves_list_box.add_child(row)

	for ch4: Node in _cutscene_list_box.get_children():
		_cutscene_list_box.remove_child(ch4)
		ch4.free()
	var css: Array = te.get("cutscene", []) as Array
	for ci: int in range(css.size()):
		var c_idx_local: int = ci
		var cd_d: Dictionary = css[ci] as Dictionary
		var row2 := HBoxContainer.new()
		var lbl2 := Label.new()
		lbl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cmd_s: String = String(cd_d.get("cmd", ""))
		if cmd_s == "CAMERA_SIDE":
			lbl2.text = "CAMERA_SIDE: %s" % CAMERA_SIDE_NAMES[posmod(int(cd_d.get("side", 0)), 4)]
		elif cmd_s == "CAMERA_MODE":
			lbl2.text = "CAMERA_MODE: %s" % CAMERA_MODE_NAMES[clampi(int(cd_d.get("mode", 0)), 0, 1)]
		else:
			lbl2.text = "%s: %s" % [cmd_s, String(cd_d.get("text", "")).substr(0, 18)]
		row2.add_child(lbl2)
		_add_btn(row2, "X", func() -> void:
			if c_idx_local < css.size():
				css.remove_at(c_idx_local)
			call_deferred("_refresh_ui_lists")
		)
		_cutscene_list_box.add_child(row2)


func _cur_phase() -> Dictionary:
	if preset.phases.is_empty():
		preset.phases.append(CBEncounterPreset.make_empty_phase(0))
	_cur_phase_idx = clampi(_cur_phase_idx, 0, preset.phases.size() - 1)
	return preset.phases[_cur_phase_idx]


func _update_pick_label() -> void:
	if _pick_info_lbl != null:
		_pick_info_lbl.text = "A=%s  B=%s  Зона(%d)" % [str(_picked_a), str(_picked_b), _picked_cells.size()]


func _is_point_over_ui(pos: Vector2) -> bool:
	for c: Control in _ui_blocks_rects:
		if c != null and c.visible and c.get_global_rect().has_point(pos):
			return true
	return false


func _add_btn(parent: Node, label_text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label_text
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
