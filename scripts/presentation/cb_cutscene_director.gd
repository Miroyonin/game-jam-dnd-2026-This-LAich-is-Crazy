class_name CBCutsceneDirector
extends Node

## Token-guarded beat player orchestrating the Lich, camera facade and stage overlays.

const SKIP_HOLD_SECONDS: float = 0.45

var _lich: CBLichPresence3D = null
var _camera_dir: CBCameraDirector = null
var _stage_dir: CBStageDirector = null
var _voice: CBLichVoice = null
var _sfx: CBSfxPlayer = null
var _input_gateway: CBInputGateway = null

var _anchor_resolver: Callable = Callable()
var _cell_world_resolver: Callable = Callable()
var _board_command_handler: Callable = Callable()

var _active: bool = false
var _run_token: int = 0
var _beats: Array[Dictionary] = []
var _beat_index: int = -1
var _on_complete: Callable = Callable()

var _beat_timer: float = 0.0
var _waiting_auto_delay: bool = false
var _waiting_input: bool = false

var _skip_held: bool = false
var _skip_hold_timer: float = 0.0

var _executed_board_indices: Dictionary = {}


func bind(
	lich: CBLichPresence3D,
	camera_dir: CBCameraDirector,
	stage_dir: CBStageDirector,
	voice: CBLichVoice,
	sfx: CBSfxPlayer,
	input_gateway: CBInputGateway = null
) -> void:
	_lich = lich
	_camera_dir = camera_dir
	_stage_dir = stage_dir
	_voice = voice
	_sfx = sfx
	_input_gateway = input_gateway


func set_resolvers(anchor_resolver: Callable, cell_world_resolver: Callable = Callable()) -> void:
	_anchor_resolver = anchor_resolver
	_cell_world_resolver = cell_world_resolver


func set_board_command_handler(handler: Callable) -> void:
	_board_command_handler = handler


func is_playing() -> bool:
	return _active


func play_cutscene(
	beats: Array[Dictionary],
	on_complete: Callable = Callable(),
	options: Dictionary = {}
) -> void:
	if _active:
		skip_cutscene()

	_run_token += 1
	_active = true
	_beats.clear()
	for beat: Dictionary in beats:
		_beats.append(beat.duplicate(true) as Dictionary)
	_beat_index = -1
	_on_complete = on_complete
	_executed_board_indices.clear()
	_beat_timer = 0.0
	_waiting_auto_delay = false
	_waiting_input = false
	_skip_held = false
	_skip_hold_timer = 0.0

	if _input_gateway != null:
		_input_gateway.external_blocked = true
		_input_gateway.input_mode = CBInputGateway.InputMode.CUTSCENE
	if _lich != null:
		_lich.director_override = true
	if _camera_dir != null:
		_camera_dir.director_camera_override = true
	if _stage_dir != null:
		_stage_dir.set_skip_hint_visible(true, 0.0)

	if not _beats.is_empty() and bool(options.get("auto_center_lich", true)):
		var first: Dictionary = _beats[0]
		var lich_var: Variant = first.get("lich", {})
		var lich_dict: Dictionary = {}
		if typeof(lich_var) == TYPE_DICTIONARY:
			lich_dict = lich_var as Dictionary
		first["lich"] = lich_dict
		if not bool(lich_dict.get("keep_slot", false)) and String(lich_dict.get("slot", "")).is_empty():
			lich_dict["slot"] = "CENTER_NORTH"
		_beats[0] = first

	_advance_beat()


func on_confirm_pressed() -> void:
	if not _active:
		return
	if _stage_dir != null and _stage_dir.is_bubble_typing():
		_stage_dir.finish_typing_immediately()
		if _lich != null:
			_lich.close_jaw()
		return
	if _waiting_input:
		_waiting_input = false
		_advance_beat()


func set_skip_held(held: bool) -> void:
	_skip_held = held
	if not held:
		_skip_hold_timer = 0.0
		if _stage_dir != null:
			_stage_dir.set_skip_hint_visible(_active, 0.0)


func skip_cutscene() -> void:
	if not _active:
		return
	_run_token += 1
	for i: int in range(_beat_index + 1, _beats.size()):
		if _executed_board_indices.has(i):
			continue
		var beat: Dictionary = _beats[i]
		if beat.has("board") and typeof(beat["board"]) == TYPE_DICTIONARY:
			_executed_board_indices[i] = true
			var board: Dictionary = beat["board"] as Dictionary
			if _board_command_handler.is_valid():
				_board_command_handler.call(String(board.get("cmd", "")), board.get("params", {}))
	_apply_final_pose()
	_finish_cutscene(true)


func stop_cutscene() -> void:
	_run_token += 1
	_finish_cutscene(true)


func _process(delta: float) -> void:
	if not _active:
		return

	if _skip_held:
		_skip_hold_timer += delta
		if _stage_dir != null:
			_stage_dir.set_skip_hint_visible(true, _skip_hold_timer)
		if _skip_hold_timer >= SKIP_HOLD_SECONDS:
			skip_cutscene()
			return

	if _waiting_auto_delay:
		if _stage_dir != null and _stage_dir.is_bubble_typing():
			return
		_beat_timer -= delta
		if _beat_timer <= 0.0:
			_waiting_auto_delay = false
			_advance_beat()


func _advance_beat() -> void:
	if not _active:
		return
	_beat_index += 1
	if _beat_index >= _beats.size():
		_finish_cutscene(false)
		return
	_run_beat(_beats[_beat_index], _run_token)


func _run_beat(beat: Dictionary, tok: int) -> void:
	if tok != _run_token or not _active:
		return

	_waiting_auto_delay = false
	_waiting_input = false

	var board_center: Vector3 = _anchor_or_zero("BOARD_CENTER")

	if beat.has("board") and typeof(beat["board"]) == TYPE_DICTIONARY and not _executed_board_indices.has(_beat_index):
		_executed_board_indices[_beat_index] = true
		var board: Dictionary = beat["board"] as Dictionary
		if _board_command_handler.is_valid():
			_board_command_handler.call(String(board.get("cmd", "")), board.get("params", {}))

	if _lich != null:
		if beat.has("lich") and typeof(beat["lich"]) == TYPE_DICTIONARY:
			var lich_dict: Dictionary = beat["lich"] as Dictionary
			var keep_slot: bool = bool(lich_dict.get("keep_slot", false))
			var slot: String = String(lich_dict.get("slot", ""))
			var duration: float = float(lich_dict.get("duration", 0.4))
			if not keep_slot and not slot.is_empty():
				_lich.set_director_stage_slot(slot, board_center, duration)
			if lich_dict.has("emotion"):
				_lich.set_director_emotion(String(lich_dict.get("emotion", "idle")))
			var has_hands: bool = lich_dict.has("left_hand") or lich_dict.has("right_hand") or lich_dict.has("hand_mode") or lich_dict.has("hand_target_cell")
			if has_hands:
				var left_anim: String = String(lich_dict.get("left_hand", "idle"))
				var right_anim: String = String(lich_dict.get("right_hand", "idle"))
				var hand_mode: String = String(lich_dict.get("hand_mode", "DEFAULT"))
				var hand_target: Vector3 = Vector3.ZERO
				if lich_dict.has("hand_target_cell") and _cell_world_resolver.is_valid():
					hand_target = _cell_world_or_zero(lich_dict.get("hand_target_cell", Vector2i.ZERO))
				_lich.set_director_hands(left_anim, right_anim, hand_mode, hand_target, duration)

		if beat.has("say") and typeof(beat["say"]) == TYPE_DICTIONARY:
			var say_dict: Dictionary = beat["say"] as Dictionary
			var allow_side: bool = false
			if beat.has("lich") and typeof(beat["lich"]) == TYPE_DICTIONARY:
				allow_side = bool((beat["lich"] as Dictionary).get("allow_side_talk", false))
			if String(say_dict.get("speaker", "")).to_upper() == "LICH" and not allow_side and _lich.side_name != "front":
				_lich.set_director_stage_slot("CENTER_NORTH", board_center, 0.25)

	if _camera_dir != null and beat.has("camera") and typeof(beat["camera"]) == TYPE_DICTIONARY:
		_camera_dir.apply_director_shot(beat["camera"] as Dictionary, _anchor_resolver)

	if _stage_dir != null and beat.has("fx") and typeof(beat["fx"]) == TYPE_DICTIONARY:
		var fx: Dictionary = beat["fx"] as Dictionary
		if fx.has("letterbox"):
			_stage_dir.set_letterbox(bool(fx.get("letterbox", false)), float(fx.get("letterbox_duration", 0.25)))
		if fx.has("spotlight"):
			_apply_spotlight(String(fx.get("spotlight", "NONE")), fx.get("spotlight_cell", Vector2i.ZERO))
		if fx.has("glitch"):
			_stage_dir.set_screen_glitch(float(fx.get("glitch", 0.0)))
		if fx.has("flash"):
			_stage_dir.trigger_flash(fx.get("flash", Color(0.0, 0.0, 0.0, 0.0)) as Color, float(fx.get("flash_duration", 0.28)))
		if fx.has("sfx"):
			var sfx_name: String = String(fx.get("sfx", ""))
			if not sfx_name.is_empty() and _sfx != null:
				_sfx.play_file(sfx_name)

	var has_say: bool = beat.has("say") and typeof(beat["say"]) == TYPE_DICTIONARY and _stage_dir != null
	if has_say:
		var say: Dictionary = beat["say"] as Dictionary
		var speaker: String = String(say.get("speaker", "LICH")).to_upper()
		_apply_speech_anchor(speaker, say, beat)
		var text: String = String(say.get("text", ""))
		var cps: float = float(say.get("cps", 36.0))
		var wait_input: bool = bool(say.get("wait_input", true))
		var tone: CBTypes.VoiceTone = _resolve_voice_tone(say, beat)
		var blip_cb: Callable = Callable()
		if speaker == "LICH":
			blip_cb = func() -> void:
				if _voice != null:
					_voice.play_blip(tone, _sfx)
				if _lich != null:
					_lich.pulse_jaw(0.85)
		_stage_dir.show_director_bubble(text, cps, wait_input, blip_cb)
		if wait_input:
			_waiting_input = true
		else:
			_beat_timer = maxf(float(say.get("auto_delay", 0.8)), 0.0)
			_waiting_auto_delay = true
	else:
		if _stage_dir != null:
			_stage_dir.hide_director_bubble()
		_beat_timer = maxf(float(beat.get("min_duration", 0.0)), 0.01)
		_waiting_auto_delay = true


func _apply_final_pose() -> void:
	if _beats.is_empty() or _lich == null:
		return
	var final_lich: Dictionary = {}
	for i: int in range(_beats.size() - 1, -1, -1):
		var beat: Dictionary = _beats[i]
		if beat.has("lich") and typeof(beat["lich"]) == TYPE_DICTIONARY:
			final_lich = beat["lich"] as Dictionary
			break
	if final_lich.is_empty():
		return
	var board_center: Vector3 = _anchor_or_zero("BOARD_CENTER")
	var slot: String = String(final_lich.get("slot", ""))
	if not bool(final_lich.get("keep_slot", false)) and not slot.is_empty():
		_lich.set_director_stage_slot(slot, board_center, 0.0)
	if final_lich.has("emotion"):
		_lich.set_director_emotion(String(final_lich.get("emotion", "idle")))


func _finish_cutscene(instant: bool) -> void:
	_active = false
	_waiting_input = false
	_waiting_auto_delay = false
	_skip_held = false
	_skip_hold_timer = 0.0
	_beat_timer = 0.0

	if _stage_dir != null:
		_stage_dir.hide_director_bubble()
		_stage_dir.set_speech_anchor_provider(Callable())
		_stage_dir.set_letterbox(false, 0.0 if instant else 0.25)
		_stage_dir.set_spotlight_provider(Callable())
		_stage_dir.set_screen_glitch(0.0)
		_stage_dir.set_skip_hint_visible(false, 0.0)
	if _lich != null:
		_lich.close_jaw()
		_lich.set_director_emotion("idle")
		_lich.director_override = false
	if _camera_dir != null:
		_camera_dir.release_director_camera(0.0)
	if _input_gateway != null:
		_input_gateway.external_blocked = false
		_input_gateway.input_mode = CBInputGateway.InputMode.ARENA

	var cb: Callable = _on_complete
	_on_complete = Callable()
	if cb.is_valid():
		cb.call()


func _resolve_voice_tone(say: Dictionary, beat: Dictionary) -> CBTypes.VoiceTone:
	var raw: String = String(say.get("voice_tone", "")).strip_edges().to_upper()
	match raw:
		"MOCKING":
			return CBTypes.VoiceTone.MOCKING
		"ANNOYED":
			return CBTypes.VoiceTone.ANNOYED
		"DRAMATIC":
			return CBTypes.VoiceTone.DRAMATIC
		"WHISPER":
			return CBTypes.VoiceTone.WHISPER

	var emotion: String = "idle"
	if beat.has("lich") and typeof(beat["lich"]) == TYPE_DICTIONARY:
		emotion = String((beat["lich"] as Dictionary).get("emotion", "idle")).strip_edges().to_lower()
	match emotion:
		"happy", "idle", "neutral", "":
			return CBTypes.VoiceTone.MOCKING
		"curious", "observe":
			return CBTypes.VoiceTone.WHISPER
		"angry", "annoyed", "rage":
			return CBTypes.VoiceTone.DRAMATIC
		"glitch":
			return CBTypes.VoiceTone.ANNOYED
	return CBTypes.VoiceTone.MOCKING


func _apply_speech_anchor(speaker: String, say: Dictionary, beat: Dictionary = {}) -> void:
	if _stage_dir == null:
		return
	match speaker:
		"LICH":
			if _lich != null:
				_stage_dir.set_speech_anchor_provider(func() -> Vector3: return _lich.get_speech_anchor_world_pos())
			else:
				_stage_dir.set_speech_anchor_provider(Callable())
		"HERO":
			_stage_dir.set_speech_anchor_provider(func() -> Vector3: return _anchor_or_zero("HERO") + Vector3(0.0, 1.5, 0.0))
		"CELL":
			var cell: Vector2i = Vector2i.ZERO
			var cell_var: Variant = say.get("cell", beat.get("cell", Vector2i.ZERO))
			if cell_var is Vector2i:
				cell = cell_var as Vector2i
			_stage_dir.set_speech_anchor_provider(func() -> Vector3: return _cell_world_or_zero(cell) + Vector3(0.0, 1.2, 0.0))
		_:
			_stage_dir.set_speech_anchor_provider(Callable())


func _apply_spotlight(kind: String, cell_var: Variant) -> void:
	if _stage_dir == null:
		return
	var key: String = kind.to_upper()
	match key:
		"LICH":
			if _lich != null:
				_stage_dir.set_spotlight_provider(func() -> Vector3: return _lich.get_face_anchor_world_pos())
			else:
				_stage_dir.set_spotlight_provider(Callable())
		"HERO":
			_stage_dir.set_spotlight_provider(func() -> Vector3: return _anchor_or_zero("HERO") + Vector3(0.0, 1.5, 0.0))
		"CELL":
			var cell: Vector2i = Vector2i.ZERO
			if cell_var is Vector2i:
				cell = cell_var as Vector2i
			_stage_dir.set_spotlight_provider(func() -> Vector3: return _cell_world_or_zero(cell) + Vector3(0.0, 1.2, 0.0))
		_:
			_stage_dir.set_spotlight_provider(Callable())


func _anchor_or_zero(target: String) -> Vector3:
	if _anchor_resolver.is_valid():
		var value: Variant = _anchor_resolver.call(target, Vector2i.ZERO)
		if value is Vector3:
			return value as Vector3
	return Vector3.ZERO


func _cell_world_or_zero(cell: Variant) -> Vector3:
	if _cell_world_resolver.is_valid():
		var value: Variant = _cell_world_resolver.call(cell)
		if value is Vector3:
			return value as Vector3
	return Vector3.ZERO
