class_name CBInputGateway
extends Node

## Physical WASD/Arrows gateway with buffer=1 and Telegraph Input Guard (0.14s lock on new threats).

signal move_requested(dir: Vector2i)
signal debug_reset_requested()
signal debug_complete_beacons_requested()
signal debug_skip_tutorial_requested()
signal debug_jump_castle_requested()
signal debug_jump_dungeon_requested()
signal debug_toggle_mind_requested()

const MAX_BUFFER: int = 1
const DEFAULT_GUARD_SECONDS: float = 0.14

var _buffered_dirs: Array[Vector2i] = []
var _guard_timer: float = 0.0
var external_blocked: bool = false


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
	if not key_event.is_pressed() or key_event.is_echo():
		return

	match key_event.physical_keycode:
		KEY_R:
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
			debug_toggle_mind_requested.emit()
			return
		KEY_W, KEY_UP:
			push_dir(Vector2i(0, -1))
		KEY_S, KEY_DOWN:
			push_dir(Vector2i(0, 1))
		KEY_A, KEY_LEFT:
			push_dir(Vector2i(-1, 0))
		KEY_D, KEY_RIGHT:
			push_dir(Vector2i(1, 0))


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
