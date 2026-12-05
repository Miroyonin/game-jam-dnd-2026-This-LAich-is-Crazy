class_name CBMasterController
extends Node3D

## Connects CBGameSequencer, CBInputGateway, CBArenaView3D, CBLichPresence3D, CBSfxPlayer, and CBMinimalHud.

signal enemy_fell_abyss(enemy_id: int, grid_pos: Vector2i)

const CAMERA_DEADZONE_X: float = 3.0
const CAMERA_DEADZONE_Z: float = 2.5
const CAMERA_PAN_DURATION: float = 0.55
const CAMERA_DIST: float = 24.0

var sequencer: CBGameSequencer = CBGameSequencer.new()

var _camera: Camera3D = null
var _input_gateway: CBInputGateway = null
var _arena_view: CBArenaView3D = null
var _lich_presence: CBLichPresence3D = null
var _sfx_player: CBSfxPlayer = null
var _minimal_hud: CBMinimalHud = null
var _old_table: CBOldTable3D = null
var _contract_table_ui: CBContractTableUi = null
var _lich_voice: CBLichVoice = null
var _stage_director: CBStageDirector = null
var _cutscene_director: CBCutsceneDirector = null
var _boss_intro_shown: bool = false
var _current_music_track: String = ""
var _main_menu_ui: CBMainMenuUi = null
var _pause_menu_ui: CBPauseMenuUi = null
var _flip_transition: CBFlipTransition = null

var _is_transitioning: bool = false
var _is_paused: bool = false
var _pending_collapse_outro: bool = false
var _last_table_hover_world: Vector3 = Vector3(0.0, 1.2, 0.0)
var _camera_anchor: Vector2 = Vector2.ZERO
var _camera_base_pos: Vector3 = Vector3(0.0, 18.9, 14.8)
var _camera_current_pos: Vector3 = Vector3(0.0, 18.9, 14.8)
var _camera_pan_tween: Tween = null
var _flip_tween: Tween = null
var _look_up_tween: Tween = null
var _is_looking_up: bool = false
var _table_poke_count: int = 0
var _camera_director_active: bool = false
var _camera_director: CBCameraDirector = null
var _camera_side: int = 0
var _camera_yaw_deg: float = 0.0

const COMBAT_SPEECH_COOLDOWN_SEC: float = 4.5
const COMBAT_CONTRACT_PRIORITY_MIN_SEC: float = 2.2
const COMBAT_KIND_TURN_COOLDOWNS: Dictionary = {
	"COMBAT_LICH_ATTACK": 14,
	"COMBAT_BUMP_OBSTACLE": 12,
	"COMBAT_CLOSE_CALL": 8,
}
var _combat_speech_cd_sec: float = 0.0
var _combat_speech_last_turn: int = -100
var _combat_speech_streak: int = 0
var _combat_last_turn_by_kind: Dictionary = {}
var _spoken_taunts_this_run: Dictionary = {}
var _table_poke_ejections: int = 0


func _exit_tree() -> void:
	if _camera_pan_tween != null and is_instance_valid(_camera_pan_tween):
		_camera_pan_tween.kill()
		_camera_pan_tween = null
	if _flip_tween != null and is_instance_valid(_flip_tween):
		_flip_tween.kill()
		_flip_tween = null
	if _look_up_tween != null and is_instance_valid(_look_up_tween):
		_look_up_tween.kill()
		_look_up_tween = null


func get_camera_anchor() -> Vector2:
	return _camera_anchor


func get_camera_side() -> int:
	return _camera_side


func _ready() -> void:
	_resolve_children()
	var sm: Node = _get_save_manager()
	if sm != null:
		var sm_meta: Variant = sm.get("meta")
		if sm_meta is CBMetaMemory:
			sequencer.set_meta_memory(sm_meta as CBMetaMemory)
		if not sm.is_connected("settings_changed", Callable(self, "_on_settings_changed")):
			sm.connect("settings_changed", Callable(self, "_on_settings_changed"))
		if not sm.is_connected("achievement_unlocked", Callable(self, "_on_achievement_unlocked")):
			sm.connect("achievement_unlocked", Callable(self, "_on_achievement_unlocked"))
		_apply_save_settings()
	if not _input_gateway.move_requested.is_connected(_on_move_requested):
		_input_gateway.move_requested.connect(_on_move_requested)
	if not _input_gateway.camera_rotate_requested.is_connected(_on_camera_rotate_requested):
		_input_gateway.camera_rotate_requested.connect(_on_camera_rotate_requested)
	if not _input_gateway.debug_reset_requested.is_connected(_on_debug_reset):
		_input_gateway.debug_reset_requested.connect(_on_debug_reset)
	if not _input_gateway.debug_complete_beacons_requested.is_connected(_on_debug_complete_beacons):
		_input_gateway.debug_complete_beacons_requested.connect(_on_debug_complete_beacons)
	if not _input_gateway.debug_skip_tutorial_requested.is_connected(_on_debug_skip_tutorial):
		_input_gateway.debug_skip_tutorial_requested.connect(_on_debug_skip_tutorial)
	if not _input_gateway.debug_jump_castle_requested.is_connected(_on_debug_jump_castle):
		_input_gateway.debug_jump_castle_requested.connect(_on_debug_jump_castle)
	if not _input_gateway.debug_jump_dungeon_requested.is_connected(_on_debug_jump_dungeon):
		_input_gateway.debug_jump_dungeon_requested.connect(_on_debug_jump_dungeon)
	if not _input_gateway.debug_toggle_mind_requested.is_connected(_on_debug_toggle_mind):
		_input_gateway.debug_toggle_mind_requested.connect(_on_debug_toggle_mind)
	if not _input_gateway.debug_cycle_mind_preset_requested.is_connected(_on_debug_cycle_mind_preset):
		_input_gateway.debug_cycle_mind_preset_requested.connect(_on_debug_cycle_mind_preset)
	if not _input_gateway.debug_open_table_requested.is_connected(_on_debug_open_table):
		_input_gateway.debug_open_table_requested.connect(_on_debug_open_table)
	if not _input_gateway.debug_test_cutscene_requested.is_connected(_on_debug_test_cutscene):
		_input_gateway.debug_test_cutscene_requested.connect(_on_debug_test_cutscene)
	if not _input_gateway.debug_start_bridge_requested.is_connected(_on_debug_start_bridge):
		_input_gateway.debug_start_bridge_requested.connect(_on_debug_start_bridge)
	if not _input_gateway.debug_start_collapse_requested.is_connected(_on_debug_start_collapse):
		_input_gateway.debug_start_collapse_requested.connect(_on_debug_start_collapse)
	if not _input_gateway.debug_jump_boss_requested.is_connected(_on_debug_jump_boss):
		_input_gateway.debug_jump_boss_requested.connect(_on_debug_jump_boss)
	if not _input_gateway.debug_boss_next_phase_requested.is_connected(_on_debug_boss_next_phase):
		_input_gateway.debug_boss_next_phase_requested.connect(_on_debug_boss_next_phase)
	if not _input_gateway.menu_nav_requested.is_connected(_on_menu_nav):
		_input_gateway.menu_nav_requested.connect(_on_menu_nav)
	if not _input_gateway.menu_confirm_requested.is_connected(_on_menu_confirm):
		_input_gateway.menu_confirm_requested.connect(_on_menu_confirm)
	if not _main_menu_ui.start_story_requested.is_connected(_on_menu_start_story):
		_main_menu_ui.start_story_requested.connect(_on_menu_start_story)
	if not _main_menu_ui.start_tutorial_requested.is_connected(_on_menu_start_tutorial):
		_main_menu_ui.start_tutorial_requested.connect(_on_menu_start_tutorial)
	if not _main_menu_ui.quit_requested.is_connected(_on_menu_quit):
		_main_menu_ui.quit_requested.connect(_on_menu_quit)
	if not _main_menu_ui.continue_run_requested.is_connected(_on_menu_continue_run):
		_main_menu_ui.continue_run_requested.connect(_on_menu_continue_run)
	if not _main_menu_ui.reset_saves_requested.is_connected(_on_reset_progress_requested):
		_main_menu_ui.reset_saves_requested.connect(_on_reset_progress_requested)
	if not _input_gateway.reload_dialogues_requested.is_connected(_on_reload_dialogues_requested):
		_input_gateway.reload_dialogues_requested.connect(_on_reload_dialogues_requested)
	if not _input_gateway.hard_wipe_saves_requested.is_connected(_on_hard_wipe_saves_requested):
		_input_gateway.hard_wipe_saves_requested.connect(_on_hard_wipe_saves_requested)
	if not _arena_view.winter_easter_egg_triggered.is_connected(_on_winter_easter_egg_triggered):
		_arena_view.winter_easter_egg_triggered.connect(_on_winter_easter_egg_triggered)
	if not _input_gateway.cutscene_confirm_requested.is_connected(_on_cutscene_confirm):
		_input_gateway.cutscene_confirm_requested.connect(_on_cutscene_confirm)
	if not _input_gateway.cutscene_skip_hold_changed.is_connected(_on_cutscene_skip_hold_changed):
		_input_gateway.cutscene_skip_hold_changed.connect(_on_cutscene_skip_hold_changed)
	if not _stage_director.arena_signal_requested.is_connected(_on_director_arena_signal):
		_stage_director.arena_signal_requested.connect(_on_director_arena_signal)
	if not _stage_director.camera_direct_requested.is_connected(_on_director_camera_direct):
		_stage_director.camera_direct_requested.connect(_on_director_camera_direct)
	if not _stage_director.camera_release_requested.is_connected(_on_director_camera_release):
		_stage_director.camera_release_requested.connect(_on_director_camera_release)
	if not _stage_director.camera_side_requested.is_connected(_on_director_camera_side):
		_stage_director.camera_side_requested.connect(_on_director_camera_side)
	if not _stage_director.camera_mode_requested.is_connected(_on_director_camera_mode):
		_stage_director.camera_mode_requested.connect(_on_director_camera_mode)
	if not _stage_director.lich_pose_requested.is_connected(_on_director_lich_pose):
		_stage_director.lich_pose_requested.connect(_on_director_lich_pose)
	if not _stage_director.lich_jaw_pulse_requested.is_connected(_lich_presence.pulse_jaw):
		_stage_director.lich_jaw_pulse_requested.connect(_lich_presence.pulse_jaw)
	if not _stage_director.hud_visibility_requested.is_connected(_on_director_hud_visibility):
		_stage_director.hud_visibility_requested.connect(_on_director_hud_visibility)
	if not _stage_director.sequence_finished.is_connected(_on_director_sequence_finished):
		_stage_director.sequence_finished.connect(_on_director_sequence_finished)
	if not _input_gateway.contracts_peek_changed.is_connected(_on_contracts_peek_changed):
		_input_gateway.contracts_peek_changed.connect(_on_contracts_peek_changed)
	if not _input_gateway.pause_toggle_requested.is_connected(_on_pause_toggle_requested):
		_input_gateway.pause_toggle_requested.connect(_on_pause_toggle_requested)
	if _pause_menu_ui != null:
		if not _pause_menu_ui.resume_requested.is_connected(_on_pause_resume_requested):
			_pause_menu_ui.resume_requested.connect(_on_pause_resume_requested)
		if not _pause_menu_ui.main_menu_requested.is_connected(_on_pause_main_menu_requested):
			_pause_menu_ui.main_menu_requested.connect(_on_pause_main_menu_requested)
		if not _pause_menu_ui.reset_saves_requested.is_connected(_on_reset_progress_requested):
			_pause_menu_ui.reset_saves_requested.connect(_on_reset_progress_requested)
	if not _input_gateway.table_nav_requested.is_connected(_on_table_nav):
		_input_gateway.table_nav_requested.connect(_on_table_nav)
	if not _input_gateway.table_select_index_requested.is_connected(_on_table_select_index):
		_input_gateway.table_select_index_requested.connect(_on_table_select_index)
	if not _input_gateway.table_confirm_requested.is_connected(_on_table_confirm):
		_input_gateway.table_confirm_requested.connect(_on_table_confirm)
	if not _input_gateway.table_look_up_requested.is_connected(_on_table_look_up_requested):
		_input_gateway.table_look_up_requested.connect(_on_table_look_up_requested)
	if not _contract_table_ui.card_hovered.is_connected(_on_table_card_hovered):
		_contract_table_ui.card_hovered.connect(_on_table_card_hovered)
	if not _contract_table_ui.card_unhovered.is_connected(_on_table_card_unhovered):
		_contract_table_ui.card_unhovered.connect(_on_table_card_unhovered)
	if not _contract_table_ui.card_selected.is_connected(_on_table_card_selected):
		_contract_table_ui.card_selected.connect(_on_table_card_selected)
	if not _contract_table_ui.look_up_requested.is_connected(_on_table_look_up_requested):
		_contract_table_ui.look_up_requested.connect(_on_table_look_up_requested)
	if not _contract_table_ui.lich_poked.is_connected(_on_table_lich_poked):
		_contract_table_ui.lich_poked.connect(_on_table_lich_poked)
	if not _contract_table_ui.sacrifice_preview_changed.is_connected(_minimal_hud.set_sacrifice_preview_cost):
		_contract_table_ui.sacrifice_preview_changed.connect(_minimal_hud.set_sacrifice_preview_cost)
	if not _contract_table_ui.sacrifice_signing_started.is_connected(_minimal_hud.start_sacrifice_signing):
		_contract_table_ui.sacrifice_signing_started.connect(_minimal_hud.start_sacrifice_signing)
	if not _contract_table_ui.sacrifice_signing_cancelled.is_connected(_minimal_hud.cancel_sacrifice_signing):
		_contract_table_ui.sacrifice_signing_cancelled.connect(_minimal_hud.cancel_sacrifice_signing)
	if not _contract_table_ui.outro_snap_requested.is_connected(_on_table_outro_snap_requested):
		_contract_table_ui.outro_snap_requested.connect(_on_table_outro_snap_requested)
	if _contract_table_ui != null:
		_contract_table_ui.set_voice_and_sfx(_lich_voice, _sfx_player)

	_lich_presence.set_camera(_camera)
	_minimal_hud.set_camera(_camera)
	if is_inside_tree() and get_tree() != null and get_tree().root != null:
		get_tree().root.theme = CBUiFonts.get_shared_theme()
	_lich_presence.set_voice_and_sfx(_lich_voice, _sfx_player)
	_stage_director.set_camera(_camera)
	_stage_director.set_voice_and_sfx(_lich_voice, _sfx_player)
	var start_pacing := CBPacingProfile.create_on_game()
	sequencer.start_new_game(start_pacing, _make_run_seed(), false, start_pacing.show_main_menu_on_start)
	_rebuild_all(false)


func _process(delta: float) -> void:
	_combat_speech_cd_sec = maxf(0.0, _combat_speech_cd_sec - delta)
	if _camera_director != null and _camera_director.is_active():
		return
	if _camera != null and _arena_view != null and _camera.is_inside_tree():
		_camera.global_position = _camera_current_pos + _arena_view.get_camera_shake_offset()
		_update_lich_beacon_occlusion()
	if _is_looking_up and _contract_table_ui != null and is_inside_tree() and get_viewport() != null:
		var vp_size: Vector2 = get_viewport().get_visible_rect().size
		if vp_size.x > 1.0 and vp_size.y > 1.0:
			var mp: Vector2 = get_viewport().get_mouse_position()
			var norm := Vector2((mp.x / vp_size.x) * 2.0 - 1.0, (mp.y / vp_size.y) * 2.0 - 1.0)
			_contract_table_ui.update_gaze_eyes(norm)


func _update_lich_beacon_occlusion() -> void:
	if _lich_presence == null or _arena_view == null or _camera == null or not _camera.is_inside_tree():
		return
	var lich_world: Vector3 = _lich_presence.get_speech_anchor_world_pos()
	if _camera.is_position_behind(lich_world):
		_lich_presence.set_occlude_fade(0.0)
		return
	var lich_screen: Vector2 = _camera.unproject_position(lich_world)
	var lich_dist: float = _camera.global_position.distance_to(lich_world)
	var occludes_beacon: bool = false
	for b_world: Vector3 in _arena_view.get_beacon_world_positions():
		if _camera.is_position_behind(b_world):
			continue
		if _camera.global_position.distance_to(b_world) <= lich_dist:
			continue
		var b_screen: Vector2 = _camera.unproject_position(b_world)
		if b_screen.distance_to(lich_screen) < 120.0:
			occludes_beacon = true
			break
	_lich_presence.set_occlude_fade(0.75 if occludes_beacon else 0.0)


func _resolve_children() -> void:
	_camera = get_node_or_null("ArenaCamera") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "ArenaCamera"
		add_child(_camera)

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

	_sfx_player = get_node_or_null("SfxPlayer") as CBSfxPlayer
	if _sfx_player == null:
		_sfx_player = CBSfxPlayer.new()
		_sfx_player.name = "SfxPlayer"
		add_child(_sfx_player)

	_minimal_hud = get_node_or_null("MinimalHud") as CBMinimalHud
	if _minimal_hud == null:
		_minimal_hud = CBMinimalHud.new()
		_minimal_hud.name = "MinimalHud"
		add_child(_minimal_hud)

	_old_table = get_node_or_null("OldTable3D") as CBOldTable3D
	if _old_table == null:
		_old_table = CBOldTable3D.new()
		_old_table.name = "OldTable3D"
		add_child(_old_table)

	_contract_table_ui = get_node_or_null("ContractTableUi") as CBContractTableUi
	if _contract_table_ui == null:
		_contract_table_ui = CBContractTableUi.new()
		_contract_table_ui.name = "ContractTableUi"
		add_child(_contract_table_ui)

	_lich_voice = get_node_or_null("LichVoice") as CBLichVoice
	if _lich_voice == null:
		_lich_voice = CBLichVoice.new()
		_lich_voice.name = "LichVoice"
		add_child(_lich_voice)

	_stage_director = get_node_or_null("StageDirector") as CBStageDirector
	if _stage_director == null:
		_stage_director = CBStageDirector.new()
		_stage_director.name = "StageDirector"
		add_child(_stage_director)

	_main_menu_ui = get_node_or_null("MainMenuUi") as CBMainMenuUi
	if _main_menu_ui == null:
		_main_menu_ui = CBMainMenuUi.new()
		_main_menu_ui.name = "MainMenuUi"
		add_child(_main_menu_ui)

	_pause_menu_ui = get_node_or_null("PauseMenuUi") as CBPauseMenuUi
	if _pause_menu_ui == null:
		_pause_menu_ui = CBPauseMenuUi.new()
		_pause_menu_ui.name = "PauseMenuUi"
		add_child(_pause_menu_ui)

	_flip_transition = get_node_or_null("FlipTransition") as CBFlipTransition
	if _flip_transition == null:
		_flip_transition = CBFlipTransition.new()
		_flip_transition.name = "FlipTransition"
		add_child(_flip_transition)

	_camera_director = get_node_or_null("CameraDirector") as CBCameraDirector
	if _camera_director == null:
		_camera_director = CBCameraDirector.new()
		_camera_director.name = "CameraDirector"
		add_child(_camera_director)
	if _camera != null:
		_camera_director.bind(_camera, 12.2, Vector3(-52.0, 0.0, 0.0), CAMERA_DIST)

	_cutscene_director = get_node_or_null("CutsceneDirector") as CBCutsceneDirector
	if _cutscene_director == null:
		_cutscene_director = CBCutsceneDirector.new()
		_cutscene_director.name = "CutsceneDirector"
		add_child(_cutscene_director)
	_cutscene_director.bind(
		_lich_presence,
		_camera_director,
		_stage_director,
		_lich_voice,
		_sfx_player,
		_input_gateway
	)
	_cutscene_director.set_resolvers(_resolve_cutscene_anchor, _resolve_cutscene_cell)
	_cutscene_director.set_board_command_handler(_on_director_arena_signal)


func _resolve_cutscene_hero_pos() -> Vector3:
	if _arena_view != null:
		var player_node: Node3D = _arena_view._player_node
		if player_node != null and is_instance_valid(player_node) and player_node.is_inside_tree():
			return player_node.global_position
	return CBMeshFactory.tile_to_world(sequencer.state.player_pos, 0.25)


func _resolve_cutscene_board_center() -> Vector3:
	var grid: Dictionary = sequencer.state.grid
	if grid.is_empty():
		return Vector3.ZERO
	var min_x: int = 2147483647
	var min_y: int = 2147483647
	var max_x: int = -2147483648
	var max_y: int = -2147483648
	for key: Variant in grid.keys():
		var cell: Vector2i = key as Vector2i
		min_x = mini(min_x, cell.x)
		min_y = mini(min_y, cell.y)
		max_x = maxi(max_x, cell.x)
		max_y = maxi(max_y, cell.y)
	return CBMeshFactory.tile_to_world(Vector2i(int((min_x + max_x) / 2), int((min_y + max_y) / 2)), 0.2)


func _resolve_cutscene_anchor(target: String, cell: Vector2i) -> Vector3:
	match target:
		"LICH":
			if _lich_presence != null:
				return _lich_presence.get_face_anchor_world_pos()
			return Vector3.ZERO
		"HERO":
			return _resolve_cutscene_hero_pos()
		"MIDPOINT":
			var hero_pos: Vector3 = _resolve_cutscene_hero_pos()
			if _lich_presence != null:
				return hero_pos.lerp(_lich_presence.get_face_anchor_world_pos(), 0.52)
			return hero_pos
		"CELL":
			return CBMeshFactory.tile_to_world(cell, 0.2)
		"BOARD_CENTER":
			return _resolve_cutscene_board_center()
	return CBMeshFactory.tile_to_world(cell, 0.2)


func _resolve_cutscene_cell(cell: Vector2i) -> Vector3:
	return CBMeshFactory.tile_to_world(cell, 0.2)


func _prepare_cutscene_channel() -> void:
	if _stage_director != null:
		if _stage_director.is_playing():
			_stage_director.abort_sequence()
		else:
			_stage_director.hide_director_bubble()
	if _lich_presence != null:
		_lich_presence.hide_speech_bubble()


func _play_transition_cutscene(scenario_id: String) -> bool:
	if _cutscene_director == null:
		return false
	_prepare_cutscene_channel()
	match scenario_id:
		"transition_to_castle":
			_cutscene_director.play_cutscene(
				CBCutsceneLibrary.build_bridge_intro(Vector2i(0, -3)),
				func() -> void: _on_director_sequence_finished(scenario_id)
			)
			return true
		"transition_to_dungeon":
			_cutscene_director.play_cutscene(
				CBCutsceneLibrary.build_dungeon_drop_intro(Vector2i.ZERO),
				func() -> void: _on_director_sequence_finished(scenario_id)
			)
			return true
		"boss_intro":
			_cutscene_director.play_cutscene(
				CBCutsceneLibrary.build_boss_intro(Vector2i.ZERO),
				func() -> void: _on_director_sequence_finished(scenario_id)
			)
			return true
	return false


func _abort_active_cutscenes() -> void:
	if _stage_director != null and _stage_director.is_playing():
		_stage_director.abort_sequence()
	if _cutscene_director != null and _cutscene_director.is_playing():
		_cutscene_director.stop_cutscene()


func _on_move_requested(dir: Vector2i) -> void:
	if _is_transitioning:
		return
	var world_dir: Vector2i = CBTypes.rotate_input_dir(dir, _camera_side)
	var result: Dictionary = sequencer.step_direction(world_dir)
	var events: Array[CBTypes.TurnEvent] = result["events"] as Array[CBTypes.TurnEvent]
	var transition_id: String = String(result["transition"])
	var new_danger: bool = bool(result["new_dangerous_telegraph"])

	_process_meta_events(events)

	_arena_view.sync_after_turn(sequencer.state, events)
	_sfx_player.play_turn_events(events)
	_sync_lightning_hum()
	if sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and _minimal_hud != null:
		_minimal_hud.set_sacrifice_preview_cost(0)
	_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())
	_minimal_hud.sync_mind_state(sequencer.state)
	_sync_lightning_hum()
	_sync_biome_music()
	_process_lich_feedback(events)

	for ev: CBTypes.TurnEvent in events:
		if ev.type == CBTypes.EventType.ENEMY_FELL_ABYSS:
			enemy_fell_abyss.emit(ev.enemy_id, ev.pos)

	if sequencer.state.stage == CBTypes.Stage.ON_GAME or sequencer.state.camera_mode == int(CBTypes.CameraMode.FOLLOW_HERO):
		_lich_presence.frame_for_board(sequencer.state, false)
		_frame_camera(sequencer.state, false)

	if new_danger:
		_input_gateway.flush_and_lock(CBInputGateway.DEFAULT_GUARD_SECONDS)

	if transition_id == "BOSS_VICTORY" and _lich_presence != null:
		_lich_presence.reset_to_default_state()

	if transition_id != "":
		if transition_id == "COLLAPSE_EARLY" or transition_id == "COLLAPSE_FULL":
			sequencer.pending_respect_bonus = 0.20 if transition_id == "COLLAPSE_FULL" else 0.0
			_pending_collapse_outro = true
			_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
			_input_gateway.clear_buffer()
			_sfx_player.play_file("sfx_hero_fall.wav", 0.0)
			_arena_view.play_hero_fall_with_tile(sequencer.state.player_pos, 0.85)
			var outro_steps: Array[Dictionary] = (
				CBScriptedSequence.build_dungeon_collapse_outro_full()
				if transition_id == "COLLAPSE_FULL"
				else CBScriptedSequence.build_dungeon_collapse_outro_early()
			)
			_stage_director.play_sequence("DUNGEON_COLLAPSE_OUTRO", outro_steps)
			return
		if transition_id == "COMPLETE_SCENARIO":
			var post_sc_evs: Array[CBTypes.TurnEvent] = sequencer.complete_active_scenario()
			_rebuild_all(true)
			for ev_sc: CBTypes.TurnEvent in post_sc_evs:
				if not ev_sc.taunt.is_empty():
					_lich_presence.show_speech(ev_sc.taunt, CBTypes.VoiceTone.DRAMATIC)
					break
			return
		_is_transitioning = true
		_input_gateway.external_blocked = true
		_input_gateway.clear_buffer()
		call_deferred("_begin_transition_deferred", transition_id)


func _begin_transition_deferred(transition_id: String) -> void:
	if not is_inside_tree():
		return
	if transition_id == "NEXT_ROUND" and sequencer.pacing.play_transition_scenarios:
		var will_advance: bool = false
		if sequencer.state.stage == CBTypes.Stage.ON_GAME:
			will_advance = not sequencer.should_open_contract_table_after_round(sequencer.state.round_index)
		elif sequencer.state.stage == CBTypes.Stage.INTERMISSION_FIELD:
			will_advance = true
		if will_advance:
			var next_b: CBTypes.Biome = sequencer._biome_for_round(sequencer.state.round_index + 1)
			var peek_sc: CBTransitionScenario = sequencer.check_transition_scenario(sequencer.state.biome, next_b, sequencer.state.round_index + 1)
			if peek_sc != null:
				var scenario_post_events: Array[CBTypes.TurnEvent] = sequencer.apply_transition("NEXT_ROUND")
				_process_meta_events(scenario_post_events)
				var seq_steps: Array[Dictionary] = peek_sc.build_intro_sequence(sequencer.state)
				_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
				_is_transitioning = false
				_input_gateway.external_blocked = false
				if _cutscene_director != null and (peek_sc.id == "transition_to_castle" or peek_sc.id == "transition_to_dungeon"):
					_rebuild_all(false)
					_play_transition_cutscene(peek_sc.id)
				else:
					_stage_director.play_sequence(peek_sc.id, seq_steps)
				return
	if (
		transition_id == "NEXT_ROUND"
		and sequencer.state.stage == CBTypes.Stage.ON_GAME
		and sequencer.should_open_contract_table_after_round(sequencer.state.round_index)
		and DisplayServer.get_name() != "headless"
	):
		_sfx_player.play_file("sfx_sweep.wav")
		_lich_presence.play_sweep_pose()
		_arena_view.play_collapse_to_hero(
			sequencer.state.player_pos,
			func() -> void:
				if not is_inside_tree():
					return
				var collapse_events: Array[CBTypes.TurnEvent] = sequencer.apply_transition("NEXT_ROUND")
				_process_meta_events(collapse_events)
				_rebuild_all(false)
				_auto_save_run()
				_is_transitioning = false
				_input_gateway.external_blocked = false
				_input_gateway.clear_buffer()
		)
		return
	_sfx_player.play_file("sfx_sweep.wav")
	_lich_presence.play_sweep_pose()
	_arena_view.play_sweep_animation(0.45)

	var timer: SceneTreeTimer = get_tree().create_timer(0.45)
	await timer.timeout
	if not is_inside_tree():
		return

	if transition_id == "BOSS_VICTORY" and _lich_presence != null:
		_lich_presence.reset_to_default_state()

	var post_events: Array[CBTypes.TurnEvent] = sequencer.apply_transition(transition_id)
	_process_meta_events(post_events)
	_rebuild_all(true)
	_auto_save_run()
	for ev: CBTypes.TurnEvent in post_events:
		if not ev.taunt.is_empty():
			_lich_presence.show_speech(ev.taunt)
			break
	_show_transition_dialogue(transition_id)

	_is_transitioning = false
	_input_gateway.external_blocked = false
	_input_gateway.clear_buffer()


func _run_tutorial_reveal_stage_1() -> void:
	if sequencer.state.stage != CBTypes.Stage.TUTORIAL or sequencer.state.tutorial_etude != 0:
		return
	var evs: Array[CBTypes.TurnEvent] = []
	sequencer.tutorial.reveal_stage_1(sequencer.state, evs)
	_arena_view.sync_after_turn(sequencer.state, evs)
	_sfx_player.play_turn_events(evs)
	_frame_camera(sequencer.state, false)
	_lich_presence.frame_for_board(sequencer.state, false, _camera_side)
	_lich_presence.sync_pose_from_state(sequencer.state, false, false)


func _start_tutorial_intro() -> void:
	if sequencer.state.stage != CBTypes.Stage.TUTORIAL or sequencer.state.tutorial_etude != 0:
		return
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_run_tutorial_reveal_stage_1()
		_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
		return
	_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
	_input_gateway.clear_buffer()
	if _cutscene_director != null:
		var beats: Array[Dictionary] = CBCutsceneLibrary.build_tutorial_intro()
		var picked: Dictionary = _pick_dialogue("TUTORIAL_INTRO")
		var picked_lines: Array = picked.get("lines", []) as Array
		if not picked_lines.is_empty():
			var line_idx: int = 0
			for beat: Dictionary in beats:
				var say_value: Variant = beat.get("say", null)
				if say_value is Dictionary and line_idx < picked_lines.size():
					(say_value as Dictionary)["text"] = String(picked_lines[line_idx])
					line_idx += 1
		_prepare_cutscene_channel()
		_cutscene_director.play_cutscene(beats)


func _apply_post_table_input_mode() -> void:
	_auto_save_run()
	if sequencer.state.stage == CBTypes.Stage.TUTORIAL and sequencer.state.tutorial_etude == 0:
		_start_tutorial_intro()
	else:
		_input_gateway.input_mode = CBInputGateway.InputMode.ARENA


func _show_narrative_phase_intro(ev: CBTypes.TurnEvent) -> void:
	if _cutscene_director != null and _cutscene_director.is_playing():
		return
	if _lich_presence == null:
		return
	var context: String = String(ev.extra.get("narrative_intro", ""))
	if not context.is_empty():
		var picked: Dictionary = CBLichNarrativeEngine.pick_dialogue(
			context,
			sequencer.state,
			{"event": ev.extra},
			_get_locale()
		)
		var text: String = String(picked.get("text", "")).strip_edges()
		if not text.is_empty():
			var emotion: String = String(picked.get("emotion", "")).strip_edges()
			if not emotion.is_empty():
				_lich_presence.set_director_emotion(emotion)
			var tone: CBTypes.VoiceTone = int(picked.get("voice_tone", int(CBTypes.VoiceTone.MOCKING))) as CBTypes.VoiceTone
			_lich_presence.show_speech(text, tone)
			return
	if not ev.taunt.is_empty():
		var fallback_tone: CBTypes.VoiceTone = CBTypes.VoiceTone.WHISPER if (sequencer.state.stage == CBTypes.Stage.BOSS_FIGHT and sequencer.state.boss_phase >= 5) else CBTypes.VoiceTone.MOCKING
		_lich_presence.show_speech(ev.taunt, fallback_tone)


func _process_lich_feedback(events: Array[CBTypes.TurnEvent]) -> void:
	if _cutscene_director != null and _cutscene_director.is_playing():
		return
	var tutorial_ev: CBTypes.TurnEvent = null
	for ev_t: CBTypes.TurnEvent in events:
		if ev_t.extra.has("tutorial_outcome"):
			tutorial_ev = ev_t
			break
	if tutorial_ev != null:
		_lich_presence.apply_tutorial_reaction(
			String(tutorial_ev.extra.get("emotion", "idle")),
			String(tutorial_ev.extra.get("pose", "NONE"))
		)
		if not tutorial_ev.taunt.is_empty():
			_lich_presence.show_speech(
				tutorial_ev.taunt,
				int(tutorial_ev.extra.get("voice_tone", CBTypes.VoiceTone.MOCKING)) as CBTypes.VoiceTone
			)
		return
	var executed_lich_action: bool = false
	var saw_bluff_or_respect: bool = false
	var executed_hand_anim: String = ""
	var spoke_this_turn: bool = false
	if sequencer.state.stage == CBTypes.Stage.ON_GAME:
		spoke_this_turn = _try_emit_combat_reaction(events)
	for ev: CBTypes.TurnEvent in events:
		if ev.type == CBTypes.EventType.BOSS_ARENA_MORPHED or ev.type == CBTypes.EventType.BOSS_PHASE_ADVANCED:
			_show_narrative_phase_intro(ev)
			spoke_this_turn = true
		elif not ev.taunt.is_empty() and not spoke_this_turn:
			if sequencer.state.stage == CBTypes.Stage.ON_GAME and _spoken_taunts_this_run.has(ev.taunt):
				continue
			var vtone: CBTypes.VoiceTone = CBTypes.VoiceTone.WHISPER if (sequencer.state.stage == CBTypes.Stage.BOSS_FIGHT and sequencer.state.boss_phase >= 5) else CBTypes.VoiceTone.MOCKING
			_lich_presence.show_speech(ev.taunt, vtone)
			spoke_this_turn = true
			if sequencer.state.stage == CBTypes.Stage.ON_GAME:
				_spoken_taunts_this_run[ev.taunt] = true
				_combat_speech_cd_sec = COMBAT_SPEECH_COOLDOWN_SEC
				_combat_speech_last_turn = sequencer.state.turn_index
		if ev.type == CBTypes.EventType.BOSS_STUN_DROPPED:
			_on_boss_stun_dropped(ev)
		elif ev.type == CBTypes.EventType.BOSS_TEAR_PROMPT:
			_on_boss_tear_prompt(ev)
		elif ev.type == CBTypes.EventType.BOSS_HAND_SLAM:
			var epi: Vector2i = ev.extra.get("epicenter", ev.pos) as Vector2i
			_lich_presence.play_hand_slam_pose(CBMeshFactory.tile_to_world(epi, 0.0))
		elif ev.type == CBTypes.EventType.BOSS_CONTRACT_TORN:
			var t_title: String = String(ev.extra.get("title", CBLocale.pick("Контракт", "Contract")))
			var t_body: String = String(ev.extra.get("body_bbcode", ""))
			var t_cls: int = int(ev.extra.get("contract_class", int(CBTypes.ContractClass.VOW)))
			var t_col: Color = CBMinimalHud.SEAL_COLORS.get(t_cls as CBTypes.ContractClass, Color("#a25ddc")) as Color
			_stage_director.play_contract_tear(t_title, t_col, t_body)
			_lich_presence.set_orbit_contracts(sequencer.state.rules.signed_contracts)
		elif ev.type == CBTypes.EventType.BOSS_ARENA_MORPHED:
			_arena_view.rebuild_from_state(sequencer.state, false)
			_lich_presence.frame_for_board(sequencer.state, false)
			_frame_camera(sequencer.state, false)
			_arena_view.set_camera_orbit(_camera_side, _camera_yaw_deg)
		elif ev.type == CBTypes.EventType.LICH_POISED:
			_lich_presence.play_whisper_syllable()
		elif ev.type == CBTypes.EventType.LICH_PERCH_MOVED:
			_lich_presence.frame_for_board(sequencer.state, false)
		elif ev.type == CBTypes.EventType.LICH_BLUFFED:
			saw_bluff_or_respect = true
		elif ev.type == CBTypes.EventType.LICH_RESPECT_PAUSE:
			saw_bluff_or_respect = true
		if ev.type == CBTypes.EventType.SWAP_EXECUTED or ev.type == CBTypes.EventType.TREE_PUSHED:
			executed_lich_action = true
			executed_hand_anim = "telekinesis"
		elif (
			ev.type == CBTypes.EventType.ENEMY_SUMMONED
			or ev.type == CBTypes.EventType.TRAP_PLACED
		):
			executed_lich_action = true
			executed_hand_anim = "summon"
		elif (
			ev.type == CBTypes.EventType.ROW_SHIFTED
			or ev.type == CBTypes.EventType.ARENA_TORN
			or ev.type == CBTypes.EventType.ARENA_COMPRESSED
			or ev.type == CBTypes.EventType.ARENA_SPLIT
		):
			executed_lich_action = true
			executed_hand_anim = "deformation"

	if sequencer.state.stage == CBTypes.Stage.ON_GAME:
		_lich_presence.sync_pose_from_state(sequencer.state, executed_lich_action, saw_bluff_or_respect, executed_hand_anim)
	else:
		var mv: CBTypes.PendingLichMove = sequencer.state.pending_lich_move
		if mv != null:
			if mv.move == CBTypes.LichMove.SWAP_BLOCKS and bool(mv.params.get("relocate_player", false)):
				_lich_presence.sync_hands(true, CBMeshFactory.tile_to_world(sequencer.state.player_pos, 0.25), mv.move)
			else:
				_lich_presence.sync_hands(true, CBMeshFactory.tile_to_world(mv.target_a, 0.25), mv.move)
		elif executed_lich_action:
			_lich_presence.play_action_gesture(executed_hand_anim)
		else:
			_lich_presence.sync_hands(false, Vector3.ZERO)


func _on_boss_stun_dropped(ev: CBTypes.TurnEvent) -> void:
	set_camera_side(0, 0.30)
	_lich_presence.play_boss_stun_drop(
		CBMeshFactory.tile_to_world(ev.pos, 0.0),
		sequencer.state.boss_phase >= 5
	)
	_arena_view.play_floor_wave(Vector2i(0, -6), 0.55)
	_arena_view.trigger_camera_shake(0.24)
	_sfx_player.play_file("sfx_hand_slam.wav", 1.0)


func _on_boss_tear_prompt(ev: CBTypes.TurnEvent) -> void:
	_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
	_input_gateway.clear_buffer()
	_arena_view.play_player_hit_animation()
	var title: String = String(ev.extra.get("title", CBLocale.pick("Контракт", "Contract")))
	var body_bb: String = String(ev.extra.get("body_bbcode", ""))
	var seal_cls: int = int(ev.extra.get("contract_class", int(CBTypes.ContractClass.VOW)))
	var seal_color: Color = CBMinimalHud.SEAL_COLORS.get(seal_cls as CBTypes.ContractClass, Color("#a25ddc")) as Color
	_stage_director.prompt_interactive_contract_tear(
		title,
		seal_color,
		Callable(self, "_on_interactive_contract_torn"),
		DisplayServer.get_name() == "headless",
		body_bb
	)


func _on_interactive_contract_torn() -> void:
	_sfx_player.play_file("sfx_paper_tear.wav", 1.0)
	var adv_evs: Array[CBTypes.TurnEvent] = CBBossChoreographer.complete_contract_tear_and_advance(sequencer.state)
	_lich_presence.play_boss_stun_recover()
	_process_meta_events(adv_evs)
	for ev: CBTypes.TurnEvent in adv_evs:
		if ev.type == CBTypes.EventType.BOSS_ARENA_MORPHED:
			_show_narrative_phase_intro(ev)
	_lich_presence.set_orbit_contracts(sequencer.state.rules.signed_contracts)
	_arena_view.rebuild_from_state(sequencer.state, false)
	if sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and _minimal_hud != null:
		_minimal_hud.set_sacrifice_preview_cost(0)
	_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())
	_minimal_hud.sync_mind_state(sequencer.state)
	_sync_lightning_hum()
	_sync_biome_music()
	_frame_camera(sequencer.state, false)
	_arena_view.set_camera_orbit(_camera_side, _camera_yaw_deg)
	_input_gateway.clear_buffer()
	_input_gateway.input_mode = CBInputGateway.InputMode.ARENA


func _sync_lightning_hum() -> void:
	if _sfx_player == null or sequencer == null or sequencer.state == null:
		return
	var st: CBWorldState = sequencer.state
	var in_combat: bool = st.stage == CBTypes.Stage.ON_GAME or st.stage == CBTypes.Stage.BOSS_FIGHT
	var threatens: bool = (
		in_combat
		and st.active_ricochet != null
		and bool(st.active_ricochet.get("threatens_player", false))
	)
	_sfx_player.set_lightning_hum_active(threatens)


func _sync_biome_music() -> void:
	if not is_inside_tree() or sequencer == null or sequencer.state == null:
		return
	var st: CBWorldState = sequencer.state
	if st.stage == CBTypes.Stage.MAIN_MENU:
		_current_music_track = ""
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	if am == null:
		return
	var want_track: String = ""
	if (st.stage == CBTypes.Stage.ON_GAME or st.stage == CBTypes.Stage.TUTORIAL) and st.biome == CBTypes.Biome.FOREST:
		want_track = "res://audio/music/Forest.wav"
	elif st.stage == CBTypes.Stage.ON_GAME and st.biome == CBTypes.Biome.CASTLE:
		want_track = "res://audio/music/castle.wav"
	elif st.stage == CBTypes.Stage.ON_GAME and st.biome == CBTypes.Biome.DUNGEON:
		want_track = "res://audio/music/dungeon.wav"
	elif st.stage == CBTypes.Stage.BOSS_FIGHT:
		want_track = "res://audio/music/Boss_Lich.wav"
	if want_track == _current_music_track:
		return
	_current_music_track = want_track
	if want_track.is_empty():
		am.call("stop_music", 0.6)
		return
	var stream: AudioStream = null
	if ResourceLoader.exists(want_track):
		var res: Resource = ResourceLoader.load(want_track)
		if res is AudioStream:
			stream = res as AudioStream
	if stream == null:
		var abs_path: String = ProjectSettings.globalize_path(want_track)
		if FileAccess.file_exists(abs_path):
			stream = AudioStreamWAV.load_from_file(abs_path)
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		if wav.loop_end <= 0:
			wav.loop_end = maxi(1, int(wav.get_length() * float(wav.mix_rate)))
	am.call("play_music", stream, 0.8)


func _rebuild_all(cascade_in: bool, allow_table_intro: bool = false) -> void:
	_combat_speech_cd_sec = 0.0
	_combat_speech_last_turn = -100
	_arena_view.rebuild_from_state(sequencer.state, cascade_in)
	if sequencer.state.stage != CBTypes.Stage.BOSS_FIGHT:
		_lich_presence.reset_to_default_state()
	_lich_presence.frame_for_board(sequencer.state, true)
	_lich_presence.sync_pose_from_state(sequencer.state)
	_lich_presence.sync_hands(false, Vector3.ZERO)
	if sequencer.state.stage == CBTypes.Stage.BOSS_FIGHT:
		_lich_presence.set_orbit_contracts(sequencer.state.rules.signed_contracts)
	else:
		_lich_presence.set_orbit_contracts([])
	if sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and _minimal_hud != null:
		_minimal_hud.set_sacrifice_preview_cost(0)
	_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())
	_minimal_hud.sync_mind_state(sequencer.state)
	_sync_lightning_hum()
	_sync_biome_music()
	_frame_camera(sequencer.state, true)
	_arena_view.set_camera_orbit(_camera_side, _camera_yaw_deg)
	_sync_contract_table_state(not allow_table_intro, allow_table_intro)
	if _main_menu_ui != null:
		if sequencer.state.stage == CBTypes.Stage.MAIN_MENU:
			_main_menu_ui.show_menu()
			_input_gateway.input_mode = CBInputGateway.InputMode.MENU
		else:
			_main_menu_ui.hide_menu(false)
	if sequencer.state.stage == CBTypes.Stage.BOSS_FIGHT:
		if not _boss_intro_shown and _cutscene_director != null and not _cutscene_director.is_playing():
			_boss_intro_shown = true
			_play_transition_cutscene("boss_intro")
	else:
		_boss_intro_shown = false


func _frame_camera(state: CBWorldState, immediate: bool = true) -> void:
	if _camera_director != null and _camera_director.is_active():
		return
	if (_camera_director_active or (_camera_director != null and _camera_director.is_active())) and not immediate:
		return
	_camera_side = posmod(state.camera_side, 4)
	if immediate:
		_camera_yaw_deg = CBTypes.camera_side_yaw_deg(_camera_side)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation_degrees = Vector3(-52.0, _camera_yaw_deg, 0.0)
	_camera.near = 0.1
	_camera.far = 120.0

	var lich_dir: Vector2i = CBTypes.rotate_input_dir(Vector2i(0, -1), _camera_side)
	var target_size: float = 12.2
	var is_follow_hero: bool = (state.stage == CBTypes.Stage.ON_GAME) or (state.camera_mode == int(CBTypes.CameraMode.FOLLOW_HERO))
	if is_follow_hero:
		var follow_pt: Vector2i = state.window_center if state.stage == CBTypes.Stage.ON_GAME else state.player_pos
		target_size = (6.2 + float(state.window_radius) * 2.0) if state.stage == CBTypes.Stage.ON_GAME else 12.2
		var desired_anchor := Vector2(float(follow_pt.x) + float(lich_dir.x) * 0.85, float(follow_pt.y) + float(lich_dir.y) * 0.85)
		if immediate:
			_camera_anchor = desired_anchor
		else:
			var dx: float = (float(state.player_pos.x) + float(lich_dir.x) * 0.85) - _camera_anchor.x
			var dz: float = (float(state.player_pos.y) + float(lich_dir.y) * 0.85) - _camera_anchor.y
			if absf(dx) > CAMERA_DEADZONE_X or absf(dz) > CAMERA_DEADZONE_Z:
				_camera_anchor = desired_anchor
			else:
				_camera.size = target_size
				return
	else:
		var center_x: float = 0.5 * float(state.board_min.x + state.board_max.x) + float(lich_dir.x) * 1.1
		var center_z: float = 0.5 * float(state.board_min.y + state.board_max.y) + float(lich_dir.y) * 1.1
		var span_x: float = float(state.board_max.x - state.board_min.x + 1)
		var span_y: float = float(state.board_max.y - state.board_min.y + 4)
		target_size = maxf(11.5, maxf(span_x / 1.45, (span_y + 2.5) * 0.92))
		_camera_anchor = Vector2(center_x, center_z)

	_camera.size = target_size
	var arena_center := Vector3(_camera_anchor.x, 0.0, _camera_anchor.y)
	_camera_base_pos = arena_center + _camera.transform.basis.z * CAMERA_DIST

	if immediate or not is_inside_tree():
		if _camera_pan_tween != null and is_instance_valid(_camera_pan_tween):
			_camera_pan_tween.kill()
			_camera_pan_tween = null
		_camera_current_pos = _camera_base_pos
		if _camera.is_inside_tree():
			_camera.global_position = _camera_base_pos
		else:
			_camera.position = _camera_base_pos
	else:
		if _camera_pan_tween != null and is_instance_valid(_camera_pan_tween):
			_camera_pan_tween.kill()
		_camera_pan_tween = create_tween()
		_camera_pan_tween.tween_property(
			self,
			"_camera_current_pos",
			_camera_base_pos,
			CAMERA_PAN_DURATION
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func set_camera_side(side: int, duration: float = 0.45) -> void:
	var s: int = posmod(side, 4)
	_camera_side = s
	sequencer.state.camera_side = s
	var lich_dir: Vector2i = CBTypes.rotate_input_dir(Vector2i(0, -1), _camera_side)
	if sequencer.state.stage == CBTypes.Stage.ON_GAME:
		_camera_anchor = Vector2(float(sequencer.state.window_center.x) + float(lich_dir.x) * 0.85, float(sequencer.state.window_center.y) + float(lich_dir.y) * 0.85)
	else:
		var cx: float = 0.5 * float(sequencer.state.board_min.x + sequencer.state.board_max.x) + float(lich_dir.x) * 1.1
		var cz: float = 0.5 * float(sequencer.state.board_min.y + sequencer.state.board_max.y) + float(lich_dir.y) * 1.1
		_camera_anchor = Vector2(cx, cz)
	var snap: bool = duration <= 0.0 or not is_inside_tree()
	_lich_presence.frame_for_board(sequencer.state, snap, _camera_side)
	var target_yaw: float = CBTypes.camera_side_yaw_deg(_camera_side)
	if _camera_pan_tween != null and is_instance_valid(_camera_pan_tween):
		_camera_pan_tween.kill()
		_camera_pan_tween = null
	if snap:
		_apply_camera_orbit_yaw(target_yaw)
		return
	var start_yaw: float = _camera_yaw_deg
	_camera_pan_tween = create_tween()
	_camera_pan_tween.tween_method(func(t: float) -> void:
		var yaw: float = rad_to_deg(lerp_angle(deg_to_rad(start_yaw), deg_to_rad(target_yaw), t))
		_apply_camera_orbit_yaw(yaw)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _apply_camera_orbit_yaw(yaw_deg: float) -> void:
	_camera_yaw_deg = yaw_deg
	_camera.rotation_degrees = Vector3(-52.0, yaw_deg, 0.0)
	var arena_center := Vector3(_camera_anchor.x, 0.0, _camera_anchor.y)
	_camera_base_pos = arena_center + _camera.transform.basis.z * CAMERA_DIST
	_camera_current_pos = _camera_base_pos
	if _camera.is_inside_tree():
		_camera.global_position = _camera_current_pos
	else:
		_camera.position = _camera_current_pos
	if _arena_view != null:
		_arena_view.set_camera_orbit(_camera_side, yaw_deg)


func _on_camera_rotate_requested(delta: int) -> void:
	if _is_transitioning or _camera_director_active:
		return
	if sequencer.state.stage == CBTypes.Stage.MAIN_MENU or sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE:
		return
	set_camera_side(_camera_side + delta, 0.40)


func _on_director_camera_side(side: int, duration: float) -> void:
	set_camera_side(side, duration)


func set_camera_mode(mode: int, immediate: bool = false) -> void:
	sequencer.state.camera_mode = clampi(mode, 0, 1)
	_frame_camera(sequencer.state, immediate)


func _on_director_camera_mode(mode: int) -> void:
	set_camera_mode(mode, false)


func _on_debug_reset() -> void:
	if _is_transitioning:
		return
	_abort_active_cutscenes()
	_camera_director_active = false
	sequencer.debug_reset_current_stage()
	_rebuild_all(true)
	if sequencer.state.stage == CBTypes.Stage.TUTORIAL and sequencer.state.tutorial_etude == 0:
		_run_tutorial_reveal_stage_1()


func _on_debug_complete_beacons() -> void:
	if _is_transitioning:
		return
	var portal_pos: Vector2i = sequencer.debug_complete_beacons()
	if portal_pos != Vector2i.ZERO:
		_arena_view.sync_after_turn(sequencer.state, [
			CBTypes.TurnEvent.new(CBTypes.EventType.PORTAL_OPENED, portal_pos, portal_pos)
		])
		_sfx_player.play_file("sfx_portal_open.wav")
		if sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and _minimal_hud != null:
			_minimal_hud.set_sacrifice_preview_cost(0)
		_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())


func _on_debug_skip_tutorial() -> void:
	if _is_transitioning or (sequencer.state.stage != CBTypes.Stage.TUTORIAL and sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and sequencer.state.stage != CBTypes.Stage.CUTSCENE):
		return
	_abort_active_cutscenes()
	_camera_director_active = false
	_sync_contract_table_force_close()
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()
	call_deferred("_begin_transition_deferred", "SKIP_TUTORIAL")


func _on_debug_jump_castle() -> void:
	if _is_transitioning:
		return
	_abort_active_cutscenes()
	_camera_director_active = false
	_sync_contract_table_force_close()
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()
	call_deferred("_begin_transition_deferred", "JUMP_CASTLE")


func _on_debug_jump_dungeon() -> void:
	if _is_transitioning:
		return
	_abort_active_cutscenes()
	_camera_director_active = false
	_sync_contract_table_force_close()
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()
	call_deferred("_begin_transition_deferred", "JUMP_DUNGEON")


func _on_debug_toggle_mind() -> void:
	_minimal_hud.toggle_mind_overlay()
	_minimal_hud.sync_mind_state(sequencer.state)


func _on_debug_cycle_mind_preset() -> void:
	var cur_id: String = sequencer.state.mind.config.preset_id if sequencer.state.mind.config != null else "default"
	var next_cfg: CBLichMindConfig = CBLichMindConfig.cycle_preset(cur_id)
	sequencer.pacing.lich_mind_config = next_cfg
	sequencer.state.mind.config = next_cfg
	_minimal_hud.sync_mind_state(sequencer.state)
	if _lich_presence != null:
		_lich_presence.show_speech(CBLocale.pick("Характер: %s" % next_cfg.preset_id, "Temperament: %s" % next_cfg.preset_id), CBTypes.VoiceTone.MOCKING)


func _on_debug_open_table() -> void:
	if _is_transitioning:
		return
	_abort_active_cutscenes()
	_camera_director_active = false
	sequencer.debug_open_contract_table()
	_sync_contract_table_state(false)


func _on_debug_test_cutscene() -> void:
	if _is_transitioning:
		return
	_sync_contract_table_force_close()
	var sc: CBTransitionScenario = CBTransitionScenario.create_debug_scripted_corridor()
	sequencer.start_interactive_scenario(sc, CBTypes.Stage.ON_GAME)
	_rebuild_all(true)
	_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
	_stage_director.play_sequence(sc.id, sc.build_intro_sequence(sequencer.state))


func _on_debug_start_bridge() -> void:
	if _is_transitioning:
		return
	_abort_active_cutscenes()
	_camera_director_active = false
	_pending_collapse_outro = false
	_sync_contract_table_force_close()
	sequencer.debug_start_castle_bridge()
	_rebuild_all(true)
	_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
	_input_gateway.clear_buffer()


func _on_debug_start_collapse() -> void:
	if _is_transitioning:
		return
	_abort_active_cutscenes()
	_camera_director_active = false
	_pending_collapse_outro = false
	_sync_contract_table_force_close()
	sequencer.debug_start_dungeon_collapse()
	_rebuild_all(true)
	_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
	_input_gateway.clear_buffer()


func _on_debug_jump_boss() -> void:
	if _is_transitioning:
		return
	_abort_active_cutscenes()
	_camera_director_active = false
	_sync_contract_table_force_close()
	if _lich_presence != null:
		_lich_presence.reset_to_default_state()
	var evs: Array[CBTypes.TurnEvent] = sequencer.debug_jump_to_boss()
	if _lich_presence != null:
		_lich_presence.frame_for_board(sequencer.state, true)
		_lich_presence.sync_pose_from_state(sequencer.state)
	_process_meta_events(evs)
	_rebuild_all(true)
	_process_lich_feedback(evs)


func _on_debug_boss_next_phase() -> void:
	if _is_transitioning:
		return
	var evs: Array[CBTypes.TurnEvent] = sequencer.debug_advance_boss_phase()
	var boss_victory: bool = false
	for ev: CBTypes.TurnEvent in evs:
		if ev.type == CBTypes.EventType.BOSS_VICTORY:
			boss_victory = true
			break
	if boss_victory and _lich_presence != null:
		_lich_presence.reset_to_default_state()
	_process_meta_events(evs)
	_rebuild_all(true)
	_process_lich_feedback(evs)


func _on_menu_nav(delta: int) -> void:
	if _main_menu_ui != null:
		_main_menu_ui.navigate(delta)


func _on_menu_confirm() -> void:
	if _main_menu_ui != null:
		_main_menu_ui.confirm_selected()


func _make_run_seed() -> int:
	if DisplayServer.get_name() == "headless":
		return 104729
	var r := RandomNumberGenerator.new()
	r.randomize()
	return maxi(1, absi(int(r.randi())))


func _get_save_manager() -> Node:
	if Engine.is_editor_hint() or not is_inside_tree():
		return null
	return get_node_or_null("/root/SaveManager")


func _get_locale() -> String:
	var sm: Node = _get_save_manager()
	if sm != null and sm.has_method("get_locale"):
		return String(sm.call("get_locale"))
	return CBLocale.current()


func _can_emit_combat_speech(is_contract_first_react: bool = false) -> bool:
	if sequencer.state.stage != CBTypes.Stage.ON_GAME:
		return true
	if is_contract_first_react:
		return _combat_speech_cd_sec <= (COMBAT_SPEECH_COOLDOWN_SEC - COMBAT_CONTRACT_PRIORITY_MIN_SEC) and (sequencer.state.turn_index != _combat_speech_last_turn or _combat_speech_streak < 2)
	var turn_gap: int = sequencer.state.turn_index - _combat_speech_last_turn
	if turn_gap >= 5:
		_combat_speech_streak = 0
		return _combat_speech_cd_sec <= 0.0
	return false


func _try_emit_combat_reaction(events: Array[CBTypes.TurnEvent]) -> bool:
	if _lich_presence == null or events.is_empty():
		return false
	var candidates: Array[Dictionary] = []
	for ev: CBTypes.TurnEvent in events:
		var glitch_tag: String = String(ev.extra.get("glitch", ""))
		if (ev.type == CBTypes.EventType.SWAP_EXECUTED or ev.type == CBTypes.EventType.LICH_TELEGRAPHED) and bool(ev.extra.get("relocate_player", false)):
			candidates.append({"prio": 1, "kind": "CONTRACT_MASTER_HAND", "contract": true})
		elif ev.type == CBTypes.EventType.OBSTACLE_DESTROYED and bool(ev.extra.get("player_broke", false)):
			candidates.append({"prio": 2, "kind": "CONTRACT_FRAGILE_BEING", "contract": true})
		elif glitch_tag == "PHANTOM_TELEPORT":
			candidates.append({"prio": 3, "kind": "CONTRACT_GLITCH_PHANTOM", "contract": true})
		elif glitch_tag == "FREEZE":
			candidates.append({"prio": 3, "kind": "CONTRACT_GLITCH_FREEZE", "contract": true})
		elif glitch_tag == "RANDOM_SWAP":
			candidates.append({"prio": 3, "kind": "CONTRACT_GLITCH_SWAP", "contract": true})
		elif (ev.type == CBTypes.EventType.SWAP_BLOCKED or ev.type == CBTypes.EventType.TRAP_BLOCKED or ev.type == CBTypes.EventType.SUMMON_BLOCKED) and sequencer.state.rules.has_contract("glitch_cascade"):
			candidates.append({"prio": 4, "kind": "CONTRACT_GLITCH_CASCADE", "contract": true})
		elif ev.type == CBTypes.EventType.INCUBATOR_CRUSHED and sequencer.state.rules.has_contract("shrapnel_clutch"):
			candidates.append({"prio": 5, "kind": "CONTRACT_SHRAPNEL_CRUSH", "contract": true})
		elif ev.type == CBTypes.EventType.RICOCHET_HIT_ENEMY and sequencer.state.rules.has_contract("lightning_rod"):
			candidates.append({"prio": 6, "kind": "CONTRACT_LIGHTNING_KILL", "contract": true})
		elif ev.type == CBTypes.EventType.RICOCHET_JUMPED and sequencer.state.rules.has_contract("grounding") and CBTypes.manhattan(ev.target, sequencer.state.player_pos) <= 2:
			candidates.append({"prio": 7, "kind": "CONTRACT_GROUNDING_SAFE", "contract": true})
		elif ev.type == CBTypes.EventType.ENEMY_FRIENDLY_FIRE and bool(ev.extra.get("killed", false)):
			candidates.append({"prio": 8, "kind": "COMBAT_FF_KILL", "contract": false})
		elif ev.type == CBTypes.EventType.ENEMY_FELL_ABYSS:
			candidates.append({"prio": 9, "kind": "COMBAT_ABYSS_KILL", "contract": false})
		elif ev.type == CBTypes.EventType.TREE_HIT_ENEMY:
			candidates.append({"prio": 10, "kind": "COMBAT_TREE_HIT_ENEMY", "contract": false})
		elif ev.type == CBTypes.EventType.SWAP_BLOCKED or ev.type == CBTypes.EventType.SUMMON_BLOCKED or ev.type == CBTypes.EventType.TRAP_BLOCKED:
			candidates.append({"prio": 11, "kind": "COMBAT_CAST_BROKEN", "contract": false})
		elif ev.type == CBTypes.EventType.INCUBATOR_CRUSHED:
			candidates.append({"prio": 12, "kind": "COMBAT_INCUBATOR_CRUSHED", "contract": false})
		elif ev.type == CBTypes.EventType.LICH_TRICKSTER_ACT and String(ev.extra.get("trickster_id", "")) == "TRICKSTER_FINISH_ENEMY":
			candidates.append({"prio": 13, "kind": "COMBAT_TRICKSTER_FINISH", "contract": false})
		elif ev.type == CBTypes.EventType.LICH_RESPECT_PAUSE:
			candidates.append({"prio": 14, "kind": "COMBAT_TRICKSTER_RESPECT", "contract": false})
		elif ev.type == CBTypes.EventType.PLAYER_DAMAGED:
			candidates.append({"prio": 7, "kind": "COMBAT_PLAYER_HURT", "contract": true})
		elif ev.type == CBTypes.EventType.TRAP_TRIGGERED:
			candidates.append({"prio": 8, "kind": "COMBAT_TRAP_STEP", "contract": false})
		elif ev.type == CBTypes.EventType.ENEMY_KILLED:
			candidates.append({"prio": 10, "kind": "COMBAT_ENEMY_KILLED", "contract": false})
		elif ev.type == CBTypes.EventType.CLOSE_CALL:
			candidates.append({"prio": 11, "kind": "COMBAT_CLOSE_CALL", "contract": false})
		elif ev.type == CBTypes.EventType.PLAYER_BUMPED_TREE or ev.type == CBTypes.EventType.PLAYER_BUMPED_WALL:
			candidates.append({"prio": 15, "kind": "COMBAT_BUMP_OBSTACLE", "contract": false})
		elif ev.type == CBTypes.EventType.LICH_TELEGRAPHED:
			candidates.append({"prio": 16, "kind": "COMBAT_LICH_ATTACK", "contract": false})
	if candidates.is_empty():
		return false
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["prio"]) < int(b["prio"])
	)
	for cand: Dictionary in candidates:
		var is_contract_react: bool = bool(cand["contract"])
		if not _can_emit_combat_speech(is_contract_react):
			continue
		var kind: String = String(cand["kind"])
		var min_kind_gap: int = int(COMBAT_KIND_TURN_COOLDOWNS.get(kind, 0))
		if min_kind_gap > 0 and _combat_last_turn_by_kind.has(kind):
			var prev_kind_turn: int = int(_combat_last_turn_by_kind[kind])
			if sequencer.state.turn_index >= prev_kind_turn and (sequencer.state.turn_index - prev_kind_turn) < min_kind_gap:
				continue
		var picked: Dictionary = _pick_dialogue("COMBAT_REACT", {"react_kind": kind})
		var text: String = String(picked.get("text", "")).strip_edges()
		if text.is_empty():
			continue
		var emotion: String = String(picked.get("emotion", "")).strip_edges()
		if not emotion.is_empty():
			_lich_presence.set_director_emotion(emotion)
		var tone: CBTypes.VoiceTone = int(picked.get("voice_tone", int(CBTypes.VoiceTone.MOCKING))) as CBTypes.VoiceTone
		_lich_presence.show_speech(text, tone)
		_combat_speech_cd_sec = COMBAT_SPEECH_COOLDOWN_SEC
		_combat_speech_last_turn = sequencer.state.turn_index
		_combat_last_turn_by_kind[kind] = sequencer.state.turn_index
		_combat_speech_streak += 1
		return true
	return false


func _pick_dialogue(context: String, extra_ctx: Dictionary = {}) -> Dictionary:
	return CBLichNarrativeEngine.pick_dialogue(context, sequencer.state, extra_ctx, _get_locale())


func _show_picked_dialogue(context: String, extra_ctx: Dictionary = {}, fallback_text: String = "") -> void:
	if _lich_presence == null:
		return
	var picked: Dictionary = _pick_dialogue(context, extra_ctx)
	var text: String = String(picked.get("text", ""))
	if text.is_empty():
		text = fallback_text
	if text.is_empty():
		return
	var tone: CBTypes.VoiceTone = int(picked.get("voice_tone", int(CBTypes.VoiceTone.MOCKING))) as CBTypes.VoiceTone
	_lich_presence.show_speech(text, tone)


func _process_meta_events(events: Array[CBTypes.TurnEvent]) -> void:
	var meta: CBMetaMemory = sequencer.state.meta
	if meta == null:
		return
	var meta_dirty: bool = meta.record_turn_events(sequencer.state, events)
	var sm: Node = _get_save_manager()
	if sm != null:
		sm.call("evaluate_and_unlock_achievements", sequencer.state, events)
		if meta_dirty:
			sm.call("save_meta")
	var has_narrative_intro: bool = false
	for ev_intro: CBTypes.TurnEvent in events:
		if not String(ev_intro.extra.get("narrative_intro", "")).is_empty():
			has_narrative_intro = true
			break
	for ev: CBTypes.TurnEvent in events:
		if ev.type == CBTypes.EventType.BOSS_PHASE_ADVANCED:
			if sequencer.state.boss_phase == 3 or sequencer.state.boss_phase == 4:
				_auto_save_run()
			if not has_narrative_intro:
				call_deferred("_show_boss_phase_dialogue")


func _show_boss_phase_dialogue() -> void:
	if _cutscene_director != null and _cutscene_director.is_playing():
		return
	_show_picked_dialogue("BOSS_PHASE_START")


func _auto_save_run() -> void:
	var sm: Node = _get_save_manager()
	if sm == null:
		return
	var stage: int = int(sequencer.state.stage)
	if stage == int(CBTypes.Stage.ON_GAME) or stage == int(CBTypes.Stage.BOSS_FIGHT):
		sm.call("save_run", sequencer.to_save_dict())


func _clear_run_save() -> void:
	var sm: Node = _get_save_manager()
	if sm != null:
		sm.call("clear_run")


func _record_signed_contract(def: CBContractDef) -> void:
	if sequencer.state.meta == null:
		return
	sequencer.state.meta.record_contract_signed(def)
	var sm: Node = _get_save_manager()
	if sm != null:
		sm.call("save_meta")
		var empty_events: Array[CBTypes.TurnEvent] = []
		sm.call("evaluate_and_unlock_achievements", sequencer.state, empty_events)


func _apply_save_settings() -> void:
	var sm: Node = _get_save_manager()
	if sm == null:
		return
	var crt_enabled: bool = bool(sm.call("is_crt_enabled"))
	var pixel_size: int = int(sm.call("get_pixel_size"))
	var rect: ColorRect = get_node_or_null("PixelPostProcess/PixelateRect") as ColorRect
	if rect != null and rect.material is ShaderMaterial:
		var mat: ShaderMaterial = rect.material as ShaderMaterial
		mat.set_shader_parameter("u_crt_strength", 0.35 if crt_enabled else 0.0)
		mat.set_shader_parameter("u_enabled", 1.0 if crt_enabled else 0.0)
		mat.set_shader_parameter("u_pixel_size", float(pixel_size))
	if is_inside_tree():
		CBUiFonts.set_pixel_font_enabled(bool(sm.call("is_pixel_font")), get_tree())


func _on_settings_changed() -> void:
	_apply_save_settings()


func _lich_busy_with_cutscene() -> bool:
	if _stage_director != null and _stage_director.is_playing():
		return true
	if _cutscene_director != null and _cutscene_director.is_playing():
		return true
	return false


func _on_achievement_unlocked(entry: Dictionary) -> void:
	var locale: String = _get_locale()
	var title: String = ""
	var desc: String = ""
	if locale == "en":
		title = String(entry.get("title_en", ""))
		desc = String(entry.get("desc_en", ""))
	if title.is_empty():
		title = String(entry.get("title", entry.get("title_ru", "")))
	if desc.is_empty():
		desc = String(entry.get("desc", entry.get("desc_ru", "")))
	if _minimal_hud != null:
		_minimal_hud.show_achievement_toast(title, desc)
	if _lich_busy_with_cutscene():
		return
	var achievement_id: String = String(entry.get("id", ""))
	var extra: Dictionary = {"achievement_id": achievement_id, "achievement_title": title}
	_show_picked_dialogue("ACHIEVEMENT_REACT", extra)


func _build_table_intro_lines(table_mode: String) -> Array:
	var context: String = "VOW_INTRO" if table_mode == "VOW" else "TABLE_INTRO"
	var picked: Dictionary = _pick_dialogue(context)
	if picked.is_empty():
		return []
	var tone_value: int = int(picked.get("voice_tone", int(CBTypes.VoiceTone.MOCKING)))
	var out: Array = []
	for line: Variant in (picked.get("lines", []) as Array):
		out.append({"text": String(line), "tone": tone_value, "delay": 10.0})
	return out


func _make_table_opts(skip_intro: bool) -> Dictionary:
	var opts: Dictionary = {
		"state": sequencer.state,
		"skip_intro": skip_intro,
		"locale": _get_locale(),
		"outro_resolver": Callable(self, "_resolve_table_outro_line"),
	}
	var intro_lines: Array = _build_table_intro_lines(sequencer.state.table_mode)
	if not intro_lines.is_empty():
		opts["intro_lines"] = intro_lines
	return opts


func _resolve_table_outro_line(signed_def: CBContractDef) -> Dictionary:
	var context: String = "VOW_OUTRO" if sequencer.state.table_mode == "VOW" else "TABLE_OUTRO"
	var hp_cost: int = signed_def.hp_sacrifice_cost if signed_def != null else 0
	var picked: Dictionary = _pick_dialogue(context, {
		"contract_id": signed_def.id if signed_def != null else "",
		"contract_title": signed_def.get_localized_title() if signed_def != null else "",
		"contract_category": signed_def.category if signed_def != null else "",
		"hp_sacrifice_cost": hp_cost,
		"poke_count": _table_poke_count,
		"ejection_count": _table_poke_ejections,
	})
	if picked.is_empty():
		if signed_def != null and not signed_def.get_localized_taunt().is_empty():
			var local_taunt: String = signed_def.get_localized_taunt()
			return {
				"text": local_taunt,
				"lines": [local_taunt],
				"tone": int(CBTypes.VoiceTone.MOCKING),
			}
		return {}
	return {
		"text": String(picked.get("text", "")),
		"lines": picked.get("lines", []),
		"tone": int(picked.get("voice_tone", int(CBTypes.VoiceTone.MOCKING))),
	}


func _show_transition_dialogue(transition_id: String) -> void:
	match transition_id:
		"SKIP_TUTORIAL":
			_show_picked_dialogue("TUTORIAL_SKIP_REPEAT")
		"RESPAWN_ROUND", "BOSS_CHECKPOINT_RESPAWN":
			_show_picked_dialogue("DEATH_RESPAWN")


func _on_reload_dialogues_requested() -> void:
	CBLichNarrativeEngine.reload_from_disk()
	if _lich_presence != null:
		_lich_presence.show_speech(CBLocale.pick("Диалоги перезагружены", "Dialogues reloaded"), CBTypes.VoiceTone.MOCKING)


func _on_reset_progress_requested() -> void:
	var sm: Node = _get_save_manager()
	if sm != null:
		sm.call("reset_progress")
		var sm_meta: Variant = sm.get("meta")
		if sm_meta is CBMetaMemory:
			sequencer.set_meta_memory(sm_meta as CBMetaMemory)
		_apply_save_settings()
	return_to_main_menu()


func _on_hard_wipe_saves_requested() -> void:
	var sm: Node = _get_save_manager()
	if sm != null:
		sm.call("hard_wipe_all_saves")
		var sm_meta: Variant = sm.get("meta")
		if sm_meta is CBMetaMemory:
			sequencer.set_meta_memory(sm_meta as CBMetaMemory)
		_apply_save_settings()
	return_to_main_menu()


func _on_winter_easter_egg_triggered() -> void:
	if sequencer.state.meta != null:
		sequencer.state.meta.record_santa_hat_found()
	var sm: Node = _get_save_manager()
	if sm != null:
		sm.call("save_meta")
		var empty_winter_events: Array[CBTypes.TurnEvent] = []
		sm.call("evaluate_and_unlock_achievements", sequencer.state, empty_winter_events)
	if _lich_presence == null:
		return
	var picked: Dictionary = _pick_dialogue("WINTER_EASTER_EGG")
	var text: String = String(picked.get("text", ""))
	if text.is_empty():
		text = CBLocale.pick("Ёлка в моём лесу? Праздник среди мёртвых деревьев.", "A Christmas tree in my forest? A celebration among dead trees.")
	var tone: CBTypes.VoiceTone = int(picked.get("voice_tone", int(CBTypes.VoiceTone.ANNOYED))) as CBTypes.VoiceTone
	_lich_presence.show_speech(text, tone)


func _on_menu_start_story() -> void:
	if _is_transitioning:
		return
	_spoken_taunts_this_run.clear()
	_combat_last_turn_by_kind.clear()
	if _main_menu_ui != null:
		_main_menu_ui.hide_menu(false)
	if _lich_presence != null:
		_lich_presence.reset_to_default_state()
	var sm: Node = _get_save_manager()
	if sm != null:
		sm.call("clear_run")
	var difficulty_id: String = "hard"
	if _main_menu_ui != null and _main_menu_ui.has_method("get_selected_difficulty"):
		difficulty_id = String(_main_menu_ui.call("get_selected_difficulty"))
	sequencer.start_story_from_menu(-1, true, difficulty_id)
	if _lich_presence != null:
		_lich_presence.frame_for_board(sequencer.state, true)
		_lich_presence.sync_pose_from_state(sequencer.state)
	_rebuild_all(false, true)


func _on_menu_continue_run() -> void:
	if _is_transitioning:
		return
	var sm: Node = _get_save_manager()
	if sm == null:
		return
	var d: Variant = sm.call("load_run")
	if not (d is Dictionary):
		return
	if _lich_presence != null:
		_lich_presence.reset_to_default_state()
	if sequencer.from_save_dict(d as Dictionary):
		if _main_menu_ui != null:
			_main_menu_ui.hide_menu(true)
		if _lich_presence != null:
			_lich_presence.frame_for_board(sequencer.state, true)
			_lich_presence.sync_pose_from_state(sequencer.state)
		_rebuild_all(true)


func _on_menu_start_tutorial() -> void:
	if _is_transitioning:
		return
	if _main_menu_ui != null:
		_main_menu_ui.hide_menu(true)
	if _lich_presence != null:
		_lich_presence.reset_to_default_state()
	sequencer.start_tutorial_from_menu()
	if _lich_presence != null:
		_lich_presence.frame_for_board(sequencer.state, true)
		_lich_presence.sync_pose_from_state(sequencer.state)
	_rebuild_all(true)
	_start_tutorial_intro()


func _on_menu_quit() -> void:
	if is_inside_tree():
		get_tree().quit()


func return_to_main_menu() -> void:
	_set_paused(false)
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()
	_abort_active_cutscenes()
	if _arena_view != null:
		_arena_view.kill_all_tweens()
	if _lich_presence != null:
		_lich_presence.reset_to_default_state()
	_camera_director_active = false
	_sync_contract_table_force_close()
	sequencer.return_to_main_menu()
	_rebuild_all(false)
	_is_transitioning = false
	_input_gateway.external_blocked = false
	_input_gateway.clear_buffer()


func _on_cutscene_confirm() -> void:
	if _stage_director != null and _stage_director.is_interactive_tear_active():
		_stage_director.confirm_interactive_tear()
		return
	if _cutscene_director != null and _cutscene_director.is_playing():
		_cutscene_director.on_confirm_pressed()
		return
	if _stage_director != null:
		_stage_director.on_confirm_pressed()


func _on_cutscene_skip_hold_changed(held: bool) -> void:
	if _cutscene_director != null and _cutscene_director.is_playing():
		_cutscene_director.set_skip_held(held)
		return
	if _stage_director != null:
		_stage_director.set_skip_held(held)


func _resolve_world_target(target: Variant) -> Vector3:
	if target is String:
		var s: String = String(target)
		if s == "LICH":
			if _lich_presence != null and _lich_presence.is_inside_tree():
				return Vector3(_lich_presence.global_position.x, 1.45, _lich_presence.global_position.z)
			return Vector3(float(sequencer.state.window_center.x), 1.45, float(sequencer.state.window_center.y - sequencer.state.window_radius) - 2.8)
		if s == "PLAYER":
			return CBMeshFactory.tile_to_world(sequencer.state.player_pos, 0.4)
		if s == "CENTER":
			return Vector3(float(sequencer.state.window_center.x), 0.0, float(sequencer.state.window_center.y))
	if target is Vector2i:
		return CBMeshFactory.tile_to_world(target as Vector2i, 0.4)
	return Vector3(_camera_anchor.x, 0.0, _camera_anchor.y)


func _on_director_camera_direct(target: Variant, zoom_mul: float, duration: float) -> void:
	_camera_director_active = true
	var focus: Vector3 = _resolve_world_target(target)
	var base_size: float = (6.2 + float(sequencer.state.window_radius) * 2.0) if sequencer.state.stage == CBTypes.Stage.ON_GAME else 12.2
	var target_size: float = base_size * clampf(zoom_mul, 0.55, 1.5)
	var target_cam_pos: Vector3 = Vector3(focus.x, 0.0, focus.z - 0.5) + _camera.transform.basis.z * CAMERA_DIST
	if _camera_pan_tween != null and is_instance_valid(_camera_pan_tween):
		_camera_pan_tween.kill()
	if duration <= 0.0 or not is_inside_tree():
		_camera.size = target_size
		_camera_current_pos = target_cam_pos
		if _camera.is_inside_tree():
			_camera.global_position = target_cam_pos
		return
	_camera_pan_tween = create_tween()
	_camera_pan_tween.tween_property(self, "_camera_current_pos", target_cam_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_camera_pan_tween.parallel().tween_property(_camera, "size", target_size, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _on_director_camera_release(duration: float) -> void:
	_camera_director_active = false
	var base_size: float = (6.2 + float(sequencer.state.window_radius) * 2.0) if sequencer.state.stage == CBTypes.Stage.ON_GAME else 12.2
	var arena_center := Vector3(_camera_anchor.x, 0.0, _camera_anchor.y)
	_camera_base_pos = arena_center + _camera.transform.basis.z * CAMERA_DIST
	if _camera_pan_tween != null and is_instance_valid(_camera_pan_tween):
		_camera_pan_tween.kill()
	if duration <= 0.0 or not is_inside_tree():
		_camera.size = base_size
		_camera_current_pos = _camera_base_pos
		if _camera.is_inside_tree():
			_camera.global_position = _camera_base_pos
		return
	_camera_pan_tween = create_tween()
	_camera_pan_tween.tween_property(self, "_camera_current_pos", _camera_base_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_camera_pan_tween.parallel().tween_property(_camera, "size", base_size, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _on_director_lich_pose(pose: String, world_target: Variant) -> void:
	if pose == "DRAMATIC_RAISE":
		_lich_presence.play_dramatic_raise_pose()
		return
	if _lich_presence == null:
		return
	if pose == "SWEEP_ARC":
		_lich_presence.play_sweep_pose()
	elif pose == "ACTION_GESTURE":
		_lich_presence.play_action_gesture()
	elif pose == "APPLAUSE_SHRUG":
		_lich_presence.play_applause_shrug()
	elif pose == "POINT_TELEGRAPH":
		_lich_presence.sync_hands(true, _resolve_world_target(world_target))
	else:
		_lich_presence.sync_hands(false, Vector3.ZERO)


func _on_director_hud_visibility(is_visible: bool) -> void:
	if _minimal_hud != null:
		_minimal_hud.set_hud_combat_visible(is_visible)


func _on_director_arena_signal(action: String, payload: Dictionary) -> void:
	if action == "TUTORIAL_REVEAL_STAGE_1":
		_run_tutorial_reveal_stage_1()
		return
	if action == "CRUMBLE_ALL":
		var dur: float = float(payload.get("duration", 0.45))
		_sfx_player.play_file("sfx_sweep.wav")
		_lich_presence.play_sweep_pose()
		_arena_view.play_sweep_animation(dur)
	elif action == "GROW_NEXT":
		if sequencer.active_scenario != null:
			if _pending_collapse_outro or not sequencer.active_scenario.is_interactive:
				_pending_collapse_outro = false
				var post_evs: Array[CBTypes.TurnEvent] = sequencer.complete_active_scenario()
				_rebuild_all(true)
				for ev: CBTypes.TurnEvent in post_evs:
					if not ev.taunt.is_empty():
						_lich_presence.show_speech(ev.taunt, CBTypes.VoiceTone.DRAMATIC)
						break
			else:
				sequencer.active_scenario.setup_grid(sequencer.state)
				_rebuild_all(true)
	elif action == "RESOLVE_SPOTLIGHT":
		var wp: Vector3 = _resolve_world_target(payload.get("target", "LICH"))
		_stage_director.update_spotlight_world(wp)


func _start_ending_epilogue(ending_id: String) -> void:
	if _lich_presence != null:
		_lich_presence.reset_to_default_state()
		_lich_presence.set_director_stage_slot("CENTER_NORTH", _resolve_cutscene_board_center(), 0.0)
		_lich_presence.set_director_emotion("curious")
		_lich_presence.visible = true
	_on_director_camera_direct("LICH", 0.85, 0.0)
	var steps: Array[Dictionary] = CBEndingCatalog.build_epilogue_sequence(ending_id)
	for step: Dictionary in steps:
		if String(step.get("cmd", "")) == "LICH_SAY":
			step["wait_confirm"] = true
	_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
	if _stage_director != null:
		_stage_director.play_sequence("ENDING_EPILOGUE", steps)


func _on_director_sequence_finished(seq_id: String) -> void:
	_camera_director_active = false
	if _camera != null and is_instance_valid(_camera) and _camera.is_inside_tree():
		_camera_current_pos = _camera.global_position
	if seq_id == "ENDING_EPILOGUE":
		call_deferred("return_to_main_menu")
		return
	if seq_id == "DUNGEON_COLLAPSE_OUTRO":
		if _pending_collapse_outro:
			_pending_collapse_outro = false
			sequencer.complete_active_scenario()
			_rebuild_all(true)
		_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
		_input_gateway.clear_buffer()
		return
	if sequencer.active_scenario != null:
		if not sequencer.active_scenario.is_interactive:
			sequencer.complete_active_scenario()
			_rebuild_all(true)
		elif sequencer.state.stage == CBTypes.Stage.CUTSCENE:
			if is_inside_tree() and DisplayServer.get_name() != "headless":
				_is_transitioning = true
				_input_gateway.external_blocked = true
				_input_gateway.clear_buffer()
				call_deferred("_sweep_into_active_scenario")
				return
			sequencer.active_scenario.setup_grid(sequencer.state)
			_rebuild_all(true)
	if sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE:
		_input_gateway.input_mode = CBInputGateway.InputMode.TABLE
	else:
		_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
	_input_gateway.clear_buffer()


func _sweep_into_active_scenario() -> void:
	if not is_inside_tree():
		return
	_sfx_player.play_file("sfx_sweep.wav")
	_lich_presence.play_sweep_pose()
	_arena_view.play_sweep_animation(0.45)
	var timer: SceneTreeTimer = get_tree().create_timer(0.45)
	await timer.timeout
	if not is_inside_tree():
		return
	if sequencer.active_scenario != null and sequencer.state.stage == CBTypes.Stage.CUTSCENE:
		sequencer.active_scenario.setup_grid(sequencer.state)
		_rebuild_all(true)
	_is_transitioning = false
	_input_gateway.external_blocked = false
	_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
	_input_gateway.clear_buffer()


func _on_contracts_peek_changed(is_visible: bool) -> void:
	if _is_paused:
		return
	_minimal_hud.set_contracts_peek_visible(is_visible)


func _on_pause_toggle_requested() -> void:
	_set_paused(not _is_paused)


func _on_pause_resume_requested() -> void:
	_set_paused(false)


func _on_pause_main_menu_requested() -> void:
	return_to_main_menu()


func _set_paused(paused: bool) -> void:
	if paused:
		if _is_transitioning or _is_paused:
			return
		if sequencer != null and sequencer.state != null and sequencer.state.stage == CBTypes.Stage.MAIN_MENU:
			return
		if _minimal_hud != null:
			_minimal_hud.set_contracts_peek_visible(false)
		_is_paused = true
		if _input_gateway != null:
			_input_gateway.external_blocked = true
			_input_gateway.clear_buffer()
		if _pause_menu_ui != null:
			_pause_menu_ui.show_pause()
		if is_inside_tree() and get_tree() != null:
			get_tree().paused = true
	else:
		if not _is_paused and (_pause_menu_ui == null or not _pause_menu_ui.is_pause_open()):
			return
		_is_paused = false
		if _pause_menu_ui != null:
			_pause_menu_ui.hide_pause()
		if is_inside_tree() and get_tree() != null:
			get_tree().paused = false
		if _input_gateway != null:
			_input_gateway.external_blocked = false
			_input_gateway.clear_buffer()


func _on_table_nav(delta: int) -> void:
	_contract_table_ui.navigate(delta)


func _on_table_select_index(idx: int) -> void:
	_contract_table_ui.select_index(idx)


func _on_table_confirm() -> void:
	_contract_table_ui.confirm_selected()


func _on_table_card_hovered(screen_center: Vector2, card_index: int) -> void:
	if _camera == null or _old_table == null:
		return
	if not _camera.is_inside_tree():
		var card_offset_x: float = float(card_index - 1) * 2.2 if sequencer.state.table_mode != "VOW" else 0.0
		_last_table_hover_world = Vector3(_camera_anchor.x + card_offset_x, _old_table.get_table_top_y(), _camera_anchor.y)
		_lich_presence.point_at_table_world(_last_table_hover_world)
		return
	var ray_origin: Vector3 = _camera.project_ray_origin(screen_center)
	var ray_dir: Vector3 = _camera.project_ray_normal(screen_center)
	var hit: Variant = Plane(Vector3.UP, _old_table.get_table_top_y()).intersects_ray(ray_origin, ray_dir)
	if hit != null:
		_last_table_hover_world = hit as Vector3
		_lich_presence.point_at_table_world(_last_table_hover_world)


func _on_table_card_unhovered() -> void:
	if sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE:
		_lich_presence.sync_hands(false, Vector3.ZERO)


func _on_table_card_selected(card_index: int) -> void:
	if _is_transitioning or _is_looking_up or sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE:
		return
	if sequencer.state.table_mode == "ENDING":
		_is_transitioning = true
		_input_gateway.external_blocked = true
		_input_gateway.clear_buffer()
		var ending_id: String = sequencer.select_ending_at(card_index)
		_clear_run_save()
		_lich_presence.play_table_stamp_gesture(_last_table_hover_world)
		_sfx_player.play_file("sfx_counterplay.wav")
		_sync_contract_table_state(false)
		_is_transitioning = false
		_input_gateway.external_blocked = false
		_start_ending_epilogue(ending_id)
		return
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()

	var round_before: int = sequencer.state.round_index
	var stage_before: CBTypes.Stage = sequencer.state.table_return_stage

	var signed: CBContractDef = sequencer.sign_contract_at(card_index)
	_record_signed_contract(signed)
	_lich_presence.play_table_stamp_gesture(_last_table_hover_world)
	if signed != null and not signed.lich_sign_taunt.is_empty():
		_lich_presence.show_speech(signed.lich_sign_taunt)
	_sfx_player.play_file("sfx_counterplay.wav")
	if sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and _minimal_hud != null:
		_minimal_hud.set_sacrifice_preview_cost(0)
	_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())
	_minimal_hud.sync_mind_state(sequencer.state)
	_sync_lightning_hum()
	_sync_biome_music()
	var advanced_after_sign: bool = signed != null and (
		sequencer.state.round_index != round_before
		or sequencer.state.stage != stage_before
		or sequencer.state.stage == CBTypes.Stage.CUTSCENE
		or sequencer.state.stage == CBTypes.Stage.BOSS_FIGHT
	)
	if advanced_after_sign:
		_rebuild_all(true)
		_auto_save_run()
		if sequencer.state.stage == CBTypes.Stage.CUTSCENE and sequencer.active_scenario != null:
			_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
			var scenario_id: String = sequencer.active_scenario.id
			if _cutscene_director != null and (scenario_id == "transition_to_castle" or scenario_id == "transition_to_dungeon"):
				_play_transition_cutscene(scenario_id)
			else:
				_stage_director.play_sequence(
					scenario_id,
					sequencer.active_scenario.build_intro_sequence(sequencer.state)
				)
			_is_transitioning = false
			_input_gateway.external_blocked = false
			_input_gateway.clear_buffer()
			return
	call_deferred("_finish_contract_table_close")


func _finish_contract_table_close() -> void:
	_sync_contract_table_state(false)
	_sync_biome_music()
	_auto_save_run()
	_is_transitioning = false
	_input_gateway.external_blocked = false
	_input_gateway.clear_buffer()


func _capture_viewport_snapshot() -> Texture2D:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	var vp: Viewport = get_viewport()
	if vp == null or vp.get_texture() == null:
		return null
	var img: Image = vp.get_texture().get_image()
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


func _sync_contract_table_force_close() -> void:
	if _flip_tween != null and is_instance_valid(_flip_tween):
		_flip_tween.kill()
		_flip_tween = null
	if _look_up_tween != null and is_instance_valid(_look_up_tween):
		_look_up_tween.kill()
		_look_up_tween = null
	if _flip_transition != null:
		_flip_transition.cancel_transition()
		_flip_transition.visible = false
	_is_looking_up = false
	_table_poke_count = 0
	if _input_gateway != null:
		_input_gateway.input_mode = CBInputGateway.InputMode.ARENA
	if _contract_table_ui != null:
		_contract_table_ui.hide_cards()
	if _old_table != null:
		_old_table.visible = false
	if _arena_view != null:
		_arena_view.visible = true
		_arena_view.rotation_degrees.x = 0.0
	if _lich_presence != null:
		_lich_presence.visible = true


func set_table_look_up(looking_up: bool, instant: bool = false) -> void:
	if sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and looking_up:
		return
	_is_looking_up = looking_up
	if _contract_table_ui != null:
		_contract_table_ui.set_looking_up(looking_up, instant)


func _on_table_look_up_requested(looking_up: bool) -> void:
	if _is_transitioning or sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE:
		return
	if _contract_table_ui != null and _contract_table_ui.is_signing():
		return
	set_table_look_up(looking_up, not is_inside_tree())


func _on_table_lich_poked(poke_count: int) -> void:
	_table_poke_count = poke_count
	var sm: Node = _get_save_manager()
	if sequencer.state.meta != null:
		sequencer.state.meta.record_table_poke()
		if sm != null:
			sm.call("save_meta")
			var empty_poke_events: Array[CBTypes.TurnEvent] = []
			sm.call("evaluate_and_unlock_achievements", sequencer.state, empty_poke_events)
	var is_eject: bool = (poke_count >= 5) if _table_poke_ejections == 0 else (poke_count >= 2)
	var picked: Dictionary = _pick_dialogue("TABLE_POKE", {
		"poke_count": poke_count,
		"ejection_count": _table_poke_ejections,
		"is_eject": is_eject,
	})
	var text: String = String(picked.get("text", "")).strip_edges()
	var tone: CBTypes.VoiceTone = int(picked.get("voice_tone", int(CBTypes.VoiceTone.ANNOYED if poke_count < 4 else CBTypes.VoiceTone.DRAMATIC))) as CBTypes.VoiceTone
	if _contract_table_ui != null:
		_contract_table_ui.set_gaze_mood(sequencer.state.mind.mood, poke_count)
		_contract_table_ui.pulse_gaze_jaw(true)
	if _lich_voice != null:
		_lich_voice.play_blip(tone, _sfx_player)
	var on_done := Callable()
	if is_eject:
		_table_poke_ejections += 1
		if sequencer.state.mind != null:
			sequencer.state.mind.apply_table_poke_anger(_table_poke_ejections)
		on_done = func() -> void:
			set_table_look_up(false, not is_inside_tree())
	if _contract_table_ui != null and not is_headless_or_detached():
		_contract_table_ui.show_poke_dialogue(text, tone, 0.9 if is_eject else 1.65, on_done, is_eject)
	elif on_done.is_valid():
		on_done.call()


func is_headless_or_detached() -> bool:
	return DisplayServer.get_name() == "headless" or not is_inside_tree()


func _sync_contract_table_state(immediate: bool = false, direct_to_table_intro: bool = false) -> void:
	if _flip_tween != null and is_instance_valid(_flip_tween):
		_flip_tween.kill()
		_flip_tween = null
	if _old_table != null:
		_old_table.visible = false
	if sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE:
		_is_looking_up = false
		_table_poke_count = 0
		_table_poke_ejections = 0
		_input_gateway.input_mode = CBInputGateway.InputMode.TABLE
		_input_gateway.clear_buffer()
		if _contract_table_ui != null:
			_contract_table_ui.apply_mind_state(sequencer.state.mind.mood, sequencer.state.mind.respect)
			_contract_table_ui.set_gaze_mood(sequencer.state.mind.mood, 0)
		var do_instant: bool = immediate or DisplayServer.get_name() == "headless" or not is_inside_tree()
		var enter_prof: Dictionary = CBFlipTransition.resolve_enter_profile(sequencer.state, sequencer.state.table_mode)
		var can_fade: bool = (not direct_to_table_intro) and (not do_instant) and _flip_transition != null and not _flip_transition.is_transitioning()
		if can_fade:
			_flip_transition.play_fade(
				enter_prof,
				func() -> void:
					if _lich_presence != null:
						_lich_presence.visible = false
					if _arena_view != null:
						_arena_view.visible = false
					if _contract_table_ui != null:
						_contract_table_ui.show_cards(
							sequencer.state.table_cards,
							sequencer.state.table_mode,
							sequencer.state.player_max_hp,
							_make_table_opts(do_instant)
						),
				Callable(),
				do_instant
			)
		else:
			if _lich_presence != null:
				_lich_presence.visible = false
			if _arena_view != null:
				_arena_view.visible = false
			if _contract_table_ui != null:
				_contract_table_ui.show_cards(
					sequencer.state.table_cards,
					sequencer.state.table_mode,
					sequencer.state.player_max_hp,
					_make_table_opts(do_instant)
				)
	else:
		var was_table_open: bool = _contract_table_ui != null and _contract_table_ui._active
		var do_instant: bool = immediate or not was_table_open or DisplayServer.get_name() == "headless" or not is_inside_tree()
		var target_mode: CBInputGateway.InputMode = CBInputGateway.InputMode.ARENA
		if sequencer.state.stage == CBTypes.Stage.MAIN_MENU:
			target_mode = CBInputGateway.InputMode.MENU
		elif (
			(_stage_director != null and _stage_director.is_playing())
			or (_cutscene_director != null and _cutscene_director.is_playing())
		):
			target_mode = CBInputGateway.InputMode.CUTSCENE
		_input_gateway.input_mode = target_mode
		var can_fade: bool = (not direct_to_table_intro) and (not do_instant) and _flip_transition != null and not _flip_transition.is_transitioning()
		if can_fade:
			_flip_transition.play_fade(
				CBFlipTransition.make_profile("CALM"),
				func() -> void:
					if _contract_table_ui != null:
						_contract_table_ui.hide_cards()
					if _arena_view != null:
						_arena_view.visible = true
						_arena_view.rotation_degrees.x = 0.0
					if _lich_presence != null:
						_lich_presence.visible = true,
				Callable(),
				do_instant
			)
		else:
			if _contract_table_ui != null:
				_contract_table_ui.hide_cards()
			if _arena_view != null:
				_arena_view.visible = true
				_arena_view.rotation_degrees.x = 0.0
			if _lich_presence != null:
				_lich_presence.visible = true


func _on_table_outro_snap_requested(card_index: int, exit_profile: Dictionary) -> void:
	if _is_transitioning or sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE:
		return
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()
	var was_ending: bool = (sequencer.state.table_mode == "ENDING")
	var kind: String = String(exit_profile.get("kind", "CALM"))
	if not was_ending:
		if kind == "PLAYFUL" or kind == "SHARP":
			_sfx_player.play_file("sfx_counterplay.wav")
		else:
			_sfx_player.play_file("sfx_sweep.wav")
	var do_instant: bool = DisplayServer.get_name() == "headless" or not is_inside_tree()
	var ending_holder: Array[String] = [""]
	if _flip_transition != null:
		_flip_transition.play_fade(
			exit_profile,
			func() -> void:
				if was_ending:
					ending_holder[0] = sequencer.select_ending_at(card_index)
					_clear_run_save()
					if _contract_table_ui != null:
						_contract_table_ui.hide_cards()
					if _arena_view != null:
						_arena_view.visible = true
					if _lich_presence != null:
						_lich_presence.visible = true
				else:
					var outro_signed: CBContractDef = sequencer.sign_contract_at(card_index)
					_record_signed_contract(outro_signed)
					if _contract_table_ui != null:
						_contract_table_ui.hide_cards()
					if _arena_view != null:
						_arena_view.visible = true
					if _lich_presence != null:
						_lich_presence.visible = true
					if sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and _minimal_hud != null:
						_minimal_hud.set_sacrifice_preview_cost(0)
					_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())
					_minimal_hud.sync_mind_state(sequencer.state)
					_rebuild_all(false)
					_auto_save_run()
					if (
						not do_instant
						and _arena_view != null
						and not (sequencer.state.stage == CBTypes.Stage.CUTSCENE and sequencer.active_scenario != null)
					):
						_arena_view.play_staged_reveal(sequencer.state),
			func() -> void:
				_is_transitioning = false
				_input_gateway.external_blocked = false
				_input_gateway.clear_buffer()
				if was_ending:
					_start_ending_epilogue(ending_holder[0])
				elif sequencer.state.stage == CBTypes.Stage.CUTSCENE and sequencer.active_scenario != null:
					_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
					var scenario_id: String = sequencer.active_scenario.id
					if _cutscene_director != null and (scenario_id == "transition_to_castle" or scenario_id == "transition_to_dungeon"):
						_play_transition_cutscene(scenario_id)
					else:
						_stage_director.play_sequence(scenario_id, sequencer.active_scenario.build_intro_sequence(sequencer.state))
				else:
					_apply_post_table_input_mode(),
			do_instant
		)
	else:
		if was_ending:
			ending_holder[0] = sequencer.select_ending_at(card_index)
			_clear_run_save()
		else:
			var snap_signed: CBContractDef = sequencer.sign_contract_at(card_index)
			_record_signed_contract(snap_signed)
		if _contract_table_ui != null:
			_contract_table_ui.hide_cards()
		if _arena_view != null:
			_arena_view.visible = true
		if _lich_presence != null:
			_lich_presence.visible = true
		if was_ending:
			_start_ending_epilogue(ending_holder[0])
		else:
			if sequencer.state.stage != CBTypes.Stage.CONTRACT_TABLE and _minimal_hud != null:
				_minimal_hud.set_sacrifice_preview_cost(0)
			_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())
			_minimal_hud.sync_mind_state(sequencer.state)
			_rebuild_all(false)
			_auto_save_run()
			_apply_post_table_input_mode()
		_is_transitioning = false
		_input_gateway.external_blocked = false
		_input_gateway.clear_buffer()
