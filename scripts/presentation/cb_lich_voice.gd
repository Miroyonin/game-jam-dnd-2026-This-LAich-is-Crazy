class_name CBLichVoice
extends Node

## Undertale-style Lich voice blip player with 4 VoiceTone registers, max_polyphony=4, and cadence filtering.

const SILENT_CHARS: String = " .,!?:;—-\n\t\"'()[]"
const LONG_PAUSE_CHARS: String = ".!?…"
const SHORT_PAUSE_CHARS: String = ",:;—"

var _player: AudioStreamPlayer = null
var _rng := RandomNumberGenerator.new()
var blips_emitted: int = 0


func _ready() -> void:
	_rng.randomize()
	ensure_initialized()


func ensure_initialized() -> void:
	if _player == null:
		_player = AudioStreamPlayer.new()
		_player.name = "LichVoicePlayer"
		_player.max_polyphony = 4
		_player.bus = &"Voice"
		add_child(_player)


static func get_tone_spec(tone: CBTypes.VoiceTone) -> Dictionary:
	match tone:
		CBTypes.VoiceTone.ANNOYED:
			return {
				"file": "sfx_lich_voice_b.wav",
				"pitch_min": 0.81,
				"pitch_max": 0.91,
				"db": 0.0,
				"char_step": 0.022,
			}
		CBTypes.VoiceTone.DRAMATIC:
			return {
				"file": "sfx_lich_voice_b.wav",
				"pitch_min": 0.69,
				"pitch_max": 0.75,
				"db": 0.5,
				"char_step": 0.045,
			}
		CBTypes.VoiceTone.WHISPER:
			return {
				"file": "sfx_lich_voice_a.wav",
				"pitch_min": 1.18,
				"pitch_max": 1.26,
				"db": -6.0,
				"char_step": 0.035,
			}
		_:
			return {
				"file": "sfx_lich_voice_a.wav",
				"pitch_min": 0.92,
				"pitch_max": 1.08,
				"db": -1.0,
				"char_step": 0.028,
			}


static func should_emit_blip_for_char(ch: String, spoken_count_before: int) -> Dictionary:
	if ch.is_empty() or SILENT_CHARS.find(ch) != -1:
		var pause: float = 0.0
		if LONG_PAUSE_CHARS.find(ch) != -1:
			pause = 0.14
		elif SHORT_PAUSE_CHARS.find(ch) != -1:
			pause = 0.07
		return {"is_spoken": false, "emit_blip": false, "extra_pause": pause}
	var emit_now: bool = (spoken_count_before % 2 == 0)
	return {"is_spoken": true, "emit_blip": emit_now, "extra_pause": 0.0}


func play_blip(tone: CBTypes.VoiceTone, sfx_player: CBSfxPlayer) -> void:
	ensure_initialized()
	blips_emitted += 1
	if sfx_player == null:
		return
	var spec: Dictionary = get_tone_spec(tone)
	var stream: AudioStream = sfx_player.get_stream(String(spec["file"]))
	if stream == null:
		return
	_player.stream = stream
	_player.volume_db = float(spec["db"])
	_player.pitch_scale = _rng.randf_range(float(spec["pitch_min"]), float(spec["pitch_max"]))
	if _player.is_inside_tree():
		_player.play()
