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

var _is_transitioning: bool = false
var _camera_anchor: Vector2 = Vector2.ZERO
var _camera_base_pos: Vector3 = Vector3(0.0, 18.9, 14.8)
var _camera_current_pos: Vector3 = Vector3(0.0, 18.9, 14.8)
var _camera_pan_tween: Tween = null


func _exit_tree() -> void:
	if _camera_pan_tween != null and is_instance_valid(_camera_pan_tween):
		_camera_pan_tween.kill()
		_camera_pan_tween = null


func get_camera_anchor() -> Vector2:
	return _camera_anchor


func _ready() -> void:
	_resolve_children()
	if not _input_gateway.move_requested.is_connected(_on_move_requested):
		_input_gateway.move_requested.connect(_on_move_requested)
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

	_lich_presence.set_camera(_camera)
	sequencer.start_new_game(CBPacingProfile.create_on_game())
	_rebuild_all(false)


func _process(_delta: float) -> void:
	if _camera != null and _arena_view != null and _camera.is_inside_tree():
		_camera.global_position = _camera_current_pos + _arena_view.get_camera_shake_offset()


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


func _on_move_requested(dir: Vector2i) -> void:
	if _is_transitioning:
		return
	var result: Dictionary = sequencer.step_direction(dir)
	var events: Array[CBTypes.TurnEvent] = result["events"] as Array[CBTypes.TurnEvent]
	var transition_id: String = String(result["transition"])
	var new_danger: bool = bool(result["new_dangerous_telegraph"])

	_arena_view.sync_after_turn(sequencer.state, events)
	_sfx_player.play_turn_events(events)
	_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())
	_minimal_hud.sync_mind_state(sequencer.state)
	_process_lich_feedback(events)

	for ev: CBTypes.TurnEvent in events:
		if ev.type == CBTypes.EventType.ENEMY_FELL_ABYSS:
			enemy_fell_abyss.emit(ev.enemy_id, ev.pos)

	if sequencer.state.stage == CBTypes.Stage.ON_GAME:
		_lich_presence.frame_for_board(sequencer.state, false)
		_frame_camera(sequencer.state, false)

	if new_danger:
		_input_gateway.flush_and_lock(CBInputGateway.DEFAULT_GUARD_SECONDS)

	if transition_id != "":
		_is_transitioning = true
		_input_gateway.external_blocked = true
		_input_gateway.clear_buffer()
		call_deferred("_begin_transition_deferred", transition_id)


func _begin_transition_deferred(transition_id: String) -> void:
	if not is_inside_tree():
		return
	_sfx_player.play_file("sfx_sweep.wav")
	_lich_presence.play_sweep_pose()
	_arena_view.play_sweep_animation(0.45)

	var timer: SceneTreeTimer = get_tree().create_timer(0.45)
	await timer.timeout
	if not is_inside_tree():
		return

	var post_events: Array[CBTypes.TurnEvent] = sequencer.apply_transition(transition_id)
	_rebuild_all(true)
	for ev: CBTypes.TurnEvent in post_events:
		if not ev.taunt.is_empty():
			_lich_presence.show_speech(ev.taunt)
			break

	_is_transitioning = false
	_input_gateway.external_blocked = false
	_input_gateway.clear_buffer()


func _process_lich_feedback(events: Array[CBTypes.TurnEvent]) -> void:
	var executed_lich_action: bool = false
	for ev: CBTypes.TurnEvent in events:
		if not ev.taunt.is_empty():
			_lich_presence.show_speech(ev.taunt)
		if (
			ev.type == CBTypes.EventType.SWAP_EXECUTED
			or ev.type == CBTypes.EventType.TREE_PUSHED
			or ev.type == CBTypes.EventType.ENEMY_SUMMONED
			or ev.type == CBTypes.EventType.ROW_SHIFTED
			or ev.type == CBTypes.EventType.TRAP_PLACED
			or ev.type == CBTypes.EventType.ARENA_TORN
			or ev.type == CBTypes.EventType.BLAST_TRAP_PLACED
			or ev.type == CBTypes.EventType.ARENA_COMPRESSED
			or ev.type == CBTypes.EventType.ARENA_SPLIT
		):
			executed_lich_action = true

	var mv: CBTypes.PendingLichMove = sequencer.state.pending_lich_move
	if mv != null:
		_lich_presence.sync_hands(true, CBMeshFactory.tile_to_world(mv.target_a, 0.25))
	elif executed_lich_action:
		_lich_presence.play_action_gesture()
	else:
		_lich_presence.sync_hands(false, Vector3.ZERO)


func _rebuild_all(cascade_in: bool) -> void:
	_arena_view.rebuild_from_state(sequencer.state, cascade_in)
	_lich_presence.frame_for_board(sequencer.state, true)
	_lich_presence.sync_hands(false, Vector3.ZERO)
	_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())
	_minimal_hud.sync_mind_state(sequencer.state)
	_frame_camera(sequencer.state, true)


func _frame_camera(state: CBWorldState, immediate: bool = true) -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation_degrees = Vector3(-52.0, 0.0, 0.0)
	_camera.near = 0.1
	_camera.far = 120.0

	var target_size: float = 12.2
	if state.stage == CBTypes.Stage.ON_GAME:
		target_size = 6.2 + float(state.window_radius) * 2.0
		var desired_anchor := Vector2(float(state.window_center.x), float(state.window_center.y) - 0.85)
		if immediate:
			_camera_anchor = desired_anchor
		else:
			var dx: float = float(state.player_pos.x) - _camera_anchor.x
			var dz: float = (float(state.player_pos.y) - 0.85) - _camera_anchor.y
			if absf(dx) > CAMERA_DEADZONE_X or absf(dz) > CAMERA_DEADZONE_Z:
				_camera_anchor = desired_anchor
			else:
				_camera.size = target_size
				return
	else:
		var center_x: float = 0.5 * float(state.board_min.x + state.board_max.x)
		var center_z: float = 0.5 * float(state.board_min.y + state.board_max.y) - 1.1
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


func _on_debug_reset() -> void:
	if _is_transitioning:
		return
	sequencer.debug_reset_current_stage()
	_rebuild_all(true)


func _on_debug_complete_beacons() -> void:
	if _is_transitioning:
		return
	var portal_pos: Vector2i = sequencer.debug_complete_beacons()
	if portal_pos != Vector2i.ZERO:
		_arena_view.sync_after_turn(sequencer.state, [
			CBTypes.TurnEvent.new(CBTypes.EventType.PORTAL_OPENED, portal_pos, portal_pos)
		])
		_sfx_player.play_file("sfx_portal_open.wav")
		_minimal_hud.sync_state(sequencer.state, sequencer.get_current_biome_display_name())


func _on_debug_skip_tutorial() -> void:
	if _is_transitioning or sequencer.state.stage != CBTypes.Stage.TUTORIAL:
		return
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()
	call_deferred("_begin_transition_deferred", "SKIP_TUTORIAL")


func _on_debug_jump_castle() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()
	call_deferred("_begin_transition_deferred", "JUMP_CASTLE")


func _on_debug_jump_dungeon() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_input_gateway.external_blocked = true
	_input_gateway.clear_buffer()
	call_deferred("_begin_transition_deferred", "JUMP_DUNGEON")


func _on_debug_toggle_mind() -> void:
	_minimal_hud.toggle_mind_overlay()
	_minimal_hud.sync_mind_state(sequencer.state)
