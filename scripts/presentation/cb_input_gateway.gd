class_name CBInputGateway
extends Node

## Physical WASD/Arrows gateway with buffer=1 and Telegraph Input Guard (0.14s lock on new threats).

enum InputMode {
	ARENA,
	TABLE,
	CUTSCENE,
	MENU,
}

signal move_requested(dir: Vector2i)
signal camera_rotate_requested(delta: int)
signal debug_reset_requested()
signal debug_complete_beacons_requested()
signal debug_skip_tutorial_requested()
signal debug_jump_castle_requested()
signal debug_jump_dungeon_requested()
signal debug_toggle_mind_requested()
signal debug_cycle_mind_preset_requested()
signal debug_open_table_requested()
signal debug_test_cutscene_requested()
signal debug_start_bridge_requested()
signal debug_start_collapse_requested()
signal debug_jump_boss_requested()
signal debug_boss_next_phase_requested()
signal contracts_peek_changed(visible: bool)
signal table_nav_requested(delta: int)
signal table_select_index_requested(idx: int)
signal table_confirm_requested()
signal table_look_up_requested(looking_up: bool)
signal cutscene_confirm_requested()
signal cutscene_skip_hold_changed(held: bool)
signal pause_toggle_requested()
signal menu_nav_requested(delta: int)
signal menu_confirm_requested()
signal reload_dialogues_requested()
signal hard_wipe_saves_requested()

const MAX_BUFFER: int = 1
const DEFAULT_GUARD_SECONDS: float = 0.14

var _buffered_dirs: Array[Vector2i] = []
var _guard_timer: float = 0.0
var external_blocked: bool = false
var input_mode: InputMode = InputMode.ARENA


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if _guard_timer > 0.0:
		_guard_timer = maxf(0.0, _guard_timer - delta)
	if not external_blocked and not is_locked() and not _buffered_dirs.is_empty():
		var next_dir: Vector2i = consume_next_dir()
		if next_dir != Vector2i.ZERO:
			move_requested.emit(next_dir)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event.physical_keycode == KEY_TAB and not key_event.is_echo():
		contracts_peek_changed.emit(key_event.is_pressed())
		return
	if key_event.physical_keycode == KEY_ESCAPE and not key_event.is_echo():
		if input_mode == InputMode.CUTSCENE:
			cutscene_skip_hold_changed.emit(key_event.is_pressed())
		elif key_event.is_pressed() and input_mode != InputMode.MENU:
			pause_toggle_requested.emit()
		return
	if not key_event.is_pressed() or key_event.is_echo():
		return

	match key_event.physical_keycode:
		KEY_R:
			if input_mode != InputMode.MENU:
				debug_reset_requested.emit()
			return
		KEY_F1:
			debug_complete_beacons_requested.emit()
			return
		KEY_F2:
			debug_skip_tutorial_requested.emit()
			return
		KEY_F3:
			debug_jump_castle_requested.emit()
			return
		KEY_F4:
			debug_jump_dungeon_requested.emit()
			return
		KEY_F5:
			if key_event.shift_pressed:
				debug_cycle_mind_preset_requested.emit()
			else:
				debug_toggle_mind_requested.emit()
			return
		KEY_F6:
			reload_dialogues_requested.emit()
			return
		KEY_F12:
			if key_event.ctrl_pressed and key_event.shift_pressed:
				hard_wipe_saves_requested.emit()
			return
		KEY_F7:
			debug_open_table_requested.emit()
			return
		KEY_F8:
			if key_event.ctrl_pressed:
				debug_start_collapse_requested.emit()
			elif key_event.shift_pressed:
				debug_start_bridge_requested.emit()
			else:
				debug_test_cutscene_requested.emit()
			return
		KEY_F9:
			if key_event.shift_pressed:
				debug_boss_next_phase_requested.emit()
			else:
				debug_jump_boss_requested.emit()
			return

	if input_mode == InputMode.MENU:
		match key_event.physical_keycode:
			KEY_W, KEY_UP:
				menu_nav_requested.emit(-1)
			KEY_S, KEY_DOWN:
				menu_nav_requested.emit(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				menu_confirm_requested.emit()
		return

	if input_mode == InputMode.TABLE:
		match key_event.physical_keycode:
			KEY_A, KEY_LEFT:
				table_nav_requested.emit(-1)
			KEY_D, KEY_RIGHT:
				table_nav_requested.emit(1)
			KEY_W, KEY_UP:
				table_look_up_requested.emit(true)
			KEY_S, KEY_DOWN:
				table_look_up_requested.emit(false)
			KEY_1:
				table_select_index_requested.emit(0)
			KEY_2:
				table_select_index_requested.emit(1)
			KEY_3:
				table_select_index_requested.emit(2)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				table_confirm_requested.emit()
		return

	if input_mode == InputMode.CUTSCENE:
		if key_event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			cutscene_confirm_requested.emit()
		return

	match key_event.physical_keycode:
		KEY_W, KEY_UP:
			push_dir(Vector2i(0, -1))
		KEY_S, KEY_DOWN:
			push_dir(Vector2i(0, 1))
		KEY_A, KEY_LEFT:
			push_dir(Vector2i(-1, 0))
		KEY_D, KEY_RIGHT:
			push_dir(Vector2i(1, 0))
		KEY_Q:
			camera_rotate_requested.emit(-1)
		KEY_E:
			camera_rotate_requested.emit(1)


func push_dir(dir: Vector2i) -> bool:
	if dir == Vector2i.ZERO:
		return false
	if is_locked() or external_blocked:
		return false
	if _buffered_dirs.size() >= MAX_BUFFER:
		_buffered_dirs[0] = dir
	else:
		_buffered_dirs.append(dir)
	return true


func consume_next_dir() -> Vector2i:
	if is_locked() or external_blocked or _buffered_dirs.is_empty():
		return Vector2i.ZERO
	var next_dir: Vector2i = _buffered_dirs[0]
	_buffered_dirs.remove_at(0)
	return next_dir


func flush_and_lock(duration: float = DEFAULT_GUARD_SECONDS) -> void:
	_buffered_dirs.clear()
	_guard_timer = maxf(_guard_timer, duration)


func clear_buffer() -> void:
	_buffered_dirs.clear()


func is_locked() -> bool:
	return _guard_timer > 0.0


func get_buffer_size() -> int:
	return _buffered_dirs.size()
