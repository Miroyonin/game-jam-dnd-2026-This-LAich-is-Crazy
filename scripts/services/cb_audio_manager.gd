extends Node

## Autoload singleton: 4-bus volume control plus a ready music channel with fades.

const BUS_NAMES: Array[String] = ["Master", "Music", "SFX", "Voice"]
const BUS_GAIN_OFFSET_DB: Dictionary = {
	"Master": 0.0,
	"Music": 6.0,
	"SFX": -12.0,
	"Voice": 0.0,
}

var _music_player: AudioStreamPlayer = null
var _music_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_music_player()
	_apply_saved_volumes()


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func _ensure_music_player() -> void:
	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		_music_player.name = "MusicPlayer"
		_music_player.bus = &"Music"
		_music_player.volume_db = 0.0
		add_child(_music_player)


func _bus_index(bus_name: String) -> int:
	return AudioServer.get_bus_index(bus_name)


func _apply_saved_volumes() -> void:
	var saver: Node = _save_manager()
	if saver == null:
		return
	for bus_name: String in BUS_NAMES:
		if saver.has_method("get_bus_volume_setting"):
			_apply_linear(bus_name, float(saver.call("get_bus_volume_setting", bus_name)))


func _apply_linear(bus_name: String, linear: float) -> void:
	var idx: int = _bus_index(bus_name)
	if idx < 0:
		return
	var value: float = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, value <= 0.001)
	var offset_db: float = float(BUS_GAIN_OFFSET_DB.get(bus_name, 0.0))
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value, 0.0001)) + offset_db)


func set_bus_volume(bus_name: String, linear_0_to_1: float) -> void:
	var idx: int = _bus_index(bus_name)
	if idx < 0:
		return
	var value: float = clampf(linear_0_to_1, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, value <= 0.001)
	var offset_db: float = float(BUS_GAIN_OFFSET_DB.get(bus_name, 0.0))
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value, 0.0001)) + offset_db)
	var saver: Node = _save_manager()
	if saver != null and saver.has_method("set_bus_volume_setting"):
		saver.call("set_bus_volume_setting", bus_name, value)


func get_bus_volume(bus_name: String) -> float:
	var idx: int = _bus_index(bus_name)
	if idx < 0:
		return 0.0
	var saver: Node = _save_manager()
	if saver != null and saver.has_method("get_bus_volume_setting"):
		return clampf(float(saver.call("get_bus_volume_setting", bus_name)), 0.0, 1.0)
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.0, 1.0)


func set_bus_muted(bus_name: String, muted: bool) -> void:
	var idx: int = _bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, muted)


func is_bus_muted(bus_name: String) -> bool:
	var idx: int = _bus_index(bus_name)
	if idx < 0:
		return false
	return AudioServer.is_bus_mute(idx)


func play_music(stream: AudioStream, fade_sec: float = 0.6) -> void:
	_ensure_music_player()
	if stream == null:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = null

	_music_player.stream = stream
	if _is_headless() or fade_sec <= 0.0:
		_music_player.volume_db = 0.0
		_music_player.play()
		return

	_music_player.volume_db = -80.0
	_music_player.play()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", 0.0, fade_sec)


func stop_music(fade_sec: float = 0.5) -> void:
	_ensure_music_player()
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = null

	if _is_headless() or fade_sec <= 0.0:
		_music_player.stop()
		_music_player.volume_db = 0.0
		return

	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", -80.0, fade_sec)
	_music_tween.tween_callback(_finish_music_stop)


func _finish_music_stop() -> void:
	if _music_player != null:
		_music_player.stop()
		_music_player.volume_db = 0.0
	_music_tween = null
