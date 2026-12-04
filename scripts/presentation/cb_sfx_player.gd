class_name CBSfxPlayer
extends Node

## 6-player AudioStreamPlayer pool enforcing AUDIO_MANIFEST.md priorities and per-turn deduplication.

const SFX_DIR: String = "res://audio/sfx/"
const POOL_SIZE: int = 6
const MAX_SOUNDS_PER_TURN: int = 3

const EVENT_SPECS: Dictionary = {
	CBTypes.EventType.PLAYER_STEP: {"file": "sfx_step.wav", "db": -6.0, "jitter": true, "prio": 1},
	CBTypes.EventType.PLAYER_BUMPED_WALL: {"file": "sfx_bump.wav", "db": -1.5, "jitter": true, "prio": 2},
	CBTypes.EventType.PLAYER_BUMPED_TREE: {"file": "sfx_bump.wav", "db": -1.5, "jitter": true, "prio": 2},
	CBTypes.EventType.LICH_TELEGRAPHED: {"file": "sfx_telegraph.wav", "db": -1.0, "jitter": false, "prio": 2},
	CBTypes.EventType.ENEMY_TELEGRAPHED: {"file": "sfx_telegraph.wav", "db": -1.0, "jitter": false, "prio": 2},
	CBTypes.EventType.SWAP_EXECUTED: {"file": "sfx_swap.wav", "db": -1.5, "jitter": false, "prio": 2},
	CBTypes.EventType.TREE_PUSHED: {"file": "sfx_tree_push.wav", "db": -1.0, "jitter": false, "prio": 2},
	CBTypes.EventType.TREE_FELL_ABYSS: {"file": "sfx_tree_push.wav", "db": -0.5, "jitter": false, "prio": 2},
	CBTypes.EventType.ROW_SHIFTED: {"file": "sfx_tree_push.wav", "db": -0.5, "jitter": false, "prio": 2},
	CBTypes.EventType.TRAP_PLACED: {"file": "sfx_swap.wav", "db": -1.5, "jitter": false, "prio": 2},
	CBTypes.EventType.TILES_CRUMBLED: {"file": "sfx_sweep.wav", "db": -10.0, "jitter": false, "prio": 1},
	CBTypes.EventType.ARENA_TORN: {"file": "sfx_sweep.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.ARENA_COMPRESSED: {"file": "sfx_tree_push.wav", "db": 0.5, "jitter": false, "prio": 4},
	CBTypes.EventType.OBSTACLE_DESTROYED: {"file": "sfx_tree_push.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.ENEMY_SUMMONED: {"file": "sfx_summon.wav", "db": -1.0, "jitter": false, "prio": 2},
	CBTypes.EventType.CLOSE_CALL: {"file": "sfx_dodge.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.SWAP_BLOCKED: {"file": "sfx_counterplay.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.SUMMON_BLOCKED: {"file": "sfx_counterplay.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.TRAP_BLOCKED: {"file": "sfx_counterplay.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.ENEMY_HIT: {"file": "sfx_enemy_hit.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.ENEMY_FRIENDLY_FIRE: {"file": "sfx_enemy_hit.wav", "db": 0.0, "jitter": true, "prio": 3},
	CBTypes.EventType.TREE_HIT_ENEMY: {"file": "sfx_enemy_hit.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.TRAP_TRIGGERED: {"file": "sfx_enemy_hit.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.BEACON_CLAIMED: {"file": "sfx_beacon_claim.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.ENEMY_KILLED: {"file": "sfx_enemy_kill.wav", "db": 0.5, "jitter": false, "prio": 4},
	CBTypes.EventType.PLAYER_DAMAGED: {"file": "sfx_player_hurt.wav", "db": 0.5, "jitter": false, "prio": 4},
	CBTypes.EventType.PLAYER_DIED: {"file": "sfx_player_hurt.wav", "db": 0.5, "jitter": false, "prio": 4},
	CBTypes.EventType.PORTAL_OPENED: {"file": "sfx_portal_open.wav", "db": 0.0, "jitter": false, "prio": 4},
	CBTypes.EventType.PORTAL_ENTERED: {"file": "sfx_portal_open.wav", "db": 0.0, "jitter": false, "prio": 4},
	CBTypes.EventType.BOARD_SWEPT: {"file": "sfx_sweep.wav", "db": 0.0, "jitter": false, "prio": 4},
	CBTypes.EventType.BOSS_HAND_SLAM: {"file": "sfx_hand_slam.wav", "db": 1.0, "jitter": false, "prio": 4},
	CBTypes.EventType.BOSS_CONTRACT_TORN: {"file": "sfx_paper_tear.wav", "db": 1.0, "jitter": false, "prio": 4},
	CBTypes.EventType.BOSS_BEACON_HEAL: {"file": "sfx_beacon_claim.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.BOSS_PHASE_ADVANCED: {"file": "sfx_counterplay.wav", "db": 0.5, "jitter": false, "prio": 4},
	CBTypes.EventType.BOSS_ARENA_MORPHED: {"file": "sfx_sweep.wav", "db": -1.0, "jitter": false, "prio": 3},
	CBTypes.EventType.BOSS_VICTORY: {"file": "sfx_portal_open.wav", "db": 1.0, "jitter": false, "prio": 4},
	CBTypes.EventType.RICOCHET_SPAWNED: {"file": "sfx_telegraph.wav", "db": -1.0, "jitter": false, "prio": 2},
	CBTypes.EventType.RICOCHET_JUMPED: {"file": "sfx_lightning_jump.wav", "db": -0.5, "jitter": true, "prio": 2},
	CBTypes.EventType.RICOCHET_HIT_ENEMY: {"file": "sfx_enemy_hit.wav", "db": 0.0, "jitter": false, "prio": 3},
	CBTypes.EventType.INCUBATOR_SPAWNED: {"file": "sfx_summon.wav", "db": -1.0, "jitter": false, "prio": 2},
	CBTypes.EventType.INCUBATOR_HATCHED: {"file": "sfx_summon.wav", "db": 0.0, "jitter": false, "prio": 2},
	CBTypes.EventType.INCUBATOR_CRUSHED: {"file": "sfx_counterplay.wav", "db": 0.0, "jitter": false, "prio": 3},
}

const REQUIRED_FILES: Array[String] = [
	"sfx_step.wav",
	"sfx_bump.wav",
	"sfx_telegraph.wav",
	"sfx_swap.wav",
	"sfx_tree_push.wav",
	"sfx_summon.wav",
	"sfx_dodge.wav",
	"sfx_counterplay.wav",
	"sfx_enemy_hit.wav",
	"sfx_enemy_kill.wav",
	"sfx_player_hurt.wav",
	"sfx_beacon_claim.wav",
	"sfx_portal_open.wav",
	"sfx_sweep.wav",
	"sfx_lich_voice_a.wav",
	"sfx_lich_voice_b.wav",
	"sfx_hand_slam.wav",
	"sfx_paper_tear.wav",
	"sfx_lightning_jump.wav",
	"sfx_lightning_hum.wav",
	"sfx_lightning_hit.wav",
	"mouse_click_on.wav",
	"mouse_click_off.wav",
	"sfx_hero_fall.wav",
]

var _pool: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _pool_cursor: int = 0
var _rng := RandomNumberGenerator.new()
var _lightning_hum_player: AudioStreamPlayer = null
var _lightning_hum_active: bool = false


func _ready() -> void:
	_rng.randomize()
	ensure_initialized()


func ensure_initialized() -> void:
	if _pool.is_empty():
		for i: int in range(POOL_SIZE):
			var player := AudioStreamPlayer.new()
			player.name = "SfxVoice_%d" % i
			player.bus = &"SFX"
			add_child(player)
			_pool.append(player)

	if _streams.is_empty():
		for filename: String in REQUIRED_FILES:
			var stream: AudioStream = _load_wav(SFX_DIR + filename)
			if stream != null:
				_streams[filename] = stream

	if _lightning_hum_player == null:
		_lightning_hum_player = AudioStreamPlayer.new()
		_lightning_hum_player.name = "LightningHumPlayer"
		_lightning_hum_player.bus = &"SFX"
		_lightning_hum_player.volume_db = -14.0
		var hum_stream: AudioStream = _streams.get("sfx_lightning_hum.wav", null) as AudioStream
		if hum_stream is AudioStreamWAV:
			var hum_wav: AudioStreamWAV = hum_stream as AudioStreamWAV
			hum_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			hum_wav.loop_begin = 0
			if hum_wav.loop_end <= 0:
				hum_wav.loop_end = maxi(1, int(hum_wav.get_length() * float(hum_wav.mix_rate)))
		_lightning_hum_player.stream = hum_stream
		add_child(_lightning_hum_player)


func set_lightning_hum_active(active: bool) -> void:
	ensure_initialized()
	if _lightning_hum_active == active:
		return
	_lightning_hum_active = active
	if _lightning_hum_player == null or not _lightning_hum_player.is_inside_tree():
		return
	if active:
		if not _lightning_hum_player.playing and _lightning_hum_player.stream != null:
			_lightning_hum_player.play()
	else:
		if _lightning_hum_player.playing:
			_lightning_hum_player.stop()


func verify_all_streams_loaded() -> bool:
	ensure_initialized()
	for filename: String in REQUIRED_FILES:
		if not _streams.has(filename) or _streams[filename] == null:
			return false
	return _streams.size() == REQUIRED_FILES.size()


func get_stream(filename: String) -> AudioStream:
	ensure_initialized()
	return _streams.get(filename, null) as AudioStream


func play_turn_events(events: Array[CBTypes.TurnEvent]) -> void:
	ensure_initialized()
	var by_file: Dictionary = {}
	var has_high_accent: bool = false

	for ev: CBTypes.TurnEvent in events:
		if not EVENT_SPECS.has(ev.type):
			continue
		var spec: Dictionary = EVENT_SPECS[ev.type] as Dictionary
		if ev.type == CBTypes.EventType.PLAYER_DAMAGED and String(ev.extra.get("source", "")) == "ricochet":
			spec = {"file": "sfx_lightning_hit.wav", "db": 1.0, "jitter": false, "prio": 4}
		var filename: String = String(spec["file"])
		var prio: int = int(spec["prio"])
		if prio >= 3:
			has_high_accent = true
		if not by_file.has(filename):
			by_file[filename] = spec

	if has_high_accent and by_file.has("sfx_step.wav") and by_file.size() > 1:
		by_file.erase("sfx_step.wav")

	var ordered: Array[Dictionary] = []
	for spec_var: Variant in by_file.values():
		ordered.append(spec_var as Dictionary)

	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["prio"]) > int(b["prio"])
	)

	var played: int = 0
	for spec: Dictionary in ordered:
		if played >= MAX_SOUNDS_PER_TURN:
			break
		_play_spec(spec)
		played += 1


func play_file(filename: String, volume_db: float = 0.0, jitter: bool = false) -> void:
	ensure_initialized()
	_play_spec({"file": filename, "db": volume_db, "jitter": jitter})


func _play_spec(spec: Dictionary) -> void:
	var filename: String = String(spec["file"])
	if not _streams.has(filename):
		return
	var stream: AudioStream = _streams[filename] as AudioStream
	if stream == null or _pool.is_empty():
		return

	var player: AudioStreamPlayer = _pool[_pool_cursor % _pool.size()]
	_pool_cursor = (_pool_cursor + 1) % _pool.size()
	player.stream = stream
	player.volume_db = float(spec.get("db", 0.0))
	if bool(spec.get("jitter", false)):
		player.pitch_scale = _rng.randf_range(0.95, 1.05)
	else:
		player.pitch_scale = 1.0
	if player.is_inside_tree():
		player.play()


func _load_wav(res_path: String) -> AudioStream:
	if ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is AudioStream:
			return loaded as AudioStream
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	var wav: AudioStreamWAV = AudioStreamWAV.load_from_file(abs_path)
	return wav
