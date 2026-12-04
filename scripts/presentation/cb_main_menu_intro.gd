class_name CBMainMenuIntro
extends Control

## Animated 128x128 main-menu character + interactive eyes & mouse layers for the intro cutscene.

signal start_cycle_entered()
signal intro_cutscene_finished()

enum Mode {
	MENU_IDLE,
	WAITING_FOR_IDLE_END,
	PLAY_START_1,
	CYCLE_START_1,
	PLAY_START_2,
	PLAY_START_3,
	FINISHED,
}

const INTRO_DIR: String = "res://assets/cutscenes/intro"
const SPRITE_BASE_PX: float = 128.0
const SPRITE_SCALE: float = 4.0

const ANIM_SPECS: Dictionary = {
	"idle": { "prefix": "idle", "frames": 8, "fps": 7.0, "has_eyes": true, "has_mouse": true },
	"blink": { "prefix": "blink", "frames": 2, "fps": 9.0, "has_eyes": false, "has_mouse": true },
	"blinking": { "prefix": "blinking", "frames": 9, "fps": 8.0, "has_eyes": true, "has_mouse": true },
	"mousework": { "prefix": "mousework", "frames": 15, "fps": 8.0, "has_eyes": true, "has_mouse": true },
	"start_game_1": { "prefix": "start_game_1", "frames": 6, "fps": 8.0, "has_eyes": false, "has_mouse": false },
	"start_game_1_cycle": { "prefix": "start_game_1_cycle", "frames": 6, "fps": 7.0, "has_eyes": true, "has_mouse": true },
	"game_start_2": { "prefix": "game_start_2", "frames": 12, "fps": 8.0, "has_eyes": false, "has_mouse": false },
	"game_start_3": { "prefix": "game_start_3", "frames": 10, "fps": 8.0, "has_eyes": false, "has_mouse": false },
}

static var _frame_cache: Dictionary = {}
static var _mouse_tex: Texture2D = null
static var _mouse_clicked_tex: Texture2D = null

var _body_rect: TextureRect = null
var _eyes_rect: TextureRect = null
var _mouse_rect: TextureRect = null

var _mode: Mode = Mode.MENU_IDLE
var _current_anim: String = "idle"
var _last_menu_anim: String = "idle"
var _anim_time: float = 0.0
var _frame_idx: int = -1
var _intro_sfx_player: AudioStreamPlayer = null
var _intro_hum_player: AudioStreamPlayer = null
var _intro_audio_cache: Dictionary = {}
var _last_sfx_frame_key: String = ""


func _ready() -> void:
	ensure_visuals()
	reset_to_menu()


func ensure_visuals() -> void:
	if _body_rect != null:
		return
	var target_size := Vector2(SPRITE_BASE_PX * SPRITE_SCALE, SPRITE_BASE_PX * SPRITE_SCALE)
	custom_minimum_size = target_size
	size = target_size
	pivot_offset = target_size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_body_rect = TextureRect.new()
	_body_rect.name = "BodyRect"
	_body_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_body_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_body_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body_rect)

	_eyes_rect = TextureRect.new()
	_eyes_rect.name = "EyesRect"
	_eyes_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eyes_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_eyes_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_eyes_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_eyes_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyes_rect.z_index = 1
	add_child(_eyes_rect)

	_mouse_rect = TextureRect.new()
	_mouse_rect.name = "MouseRect"
	_mouse_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mouse_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mouse_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mouse_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mouse_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mouse_rect.z_index = 2
	add_child(_mouse_rect)


func reset_to_menu() -> void:
	ensure_visuals()
	_stop_intro_audio()
	_mode = Mode.MENU_IDLE
	_last_menu_anim = "idle"
	_last_sfx_frame_key = ""
	_play_anim("idle")


func _ensure_intro_audio() -> void:
	if _intro_sfx_player != null:
		return
	_intro_sfx_player = AudioStreamPlayer.new()
	_intro_sfx_player.name = "IntroCutsceneSfx"
	_intro_sfx_player.bus = &"SFX"
	add_child(_intro_sfx_player)
	_intro_hum_player = AudioStreamPlayer.new()
	_intro_hum_player.name = "IntroCutsceneHum"
	_intro_hum_player.bus = &"SFX"
	_intro_hum_player.volume_db = -8.0
	add_child(_intro_hum_player)


func _stop_intro_audio() -> void:
	if _intro_sfx_player != null and _intro_sfx_player.playing:
		_intro_sfx_player.stop()
	if _intro_hum_player != null and _intro_hum_player.playing:
		_intro_hum_player.stop()


func _play_intro_wav(filename: String, volume_db: float = -2.0, on_hum: bool = false) -> void:
	if not is_inside_tree():
		return
	_ensure_intro_audio()
	var stream: AudioStream = _intro_audio_cache.get(filename, null) as AudioStream
	if stream == null:
		var res_path: String = "res://audio/cutscene 1/" + filename
		if ResourceLoader.exists(res_path):
			stream = ResourceLoader.load(res_path) as AudioStream
		else:
			var abs_path: String = ProjectSettings.globalize_path(res_path)
			if FileAccess.file_exists(abs_path):
				stream = AudioStreamWAV.load_from_file(abs_path)
		if stream != null:
			_intro_audio_cache[filename] = stream
	if stream == null:
		return
	var pl: AudioStreamPlayer = _intro_hum_player if on_hum else _intro_sfx_player
	if pl != null and pl.is_inside_tree():
		pl.stream = stream
		pl.volume_db = volume_db
		pl.play()


func _trigger_cutscene_frame_sfx(anim_name: String, frame: int) -> void:
	var key: String = "%s:%d" % [anim_name, frame]
	if key == _last_sfx_frame_key:
		return
	_last_sfx_frame_key = key
	if anim_name == "start_game_1" and frame == 0:
		_play_intro_wav("amb_intro_hum.wav", -8.0, true)
		_play_intro_wav("sfx_intro_click.wav", -2.0, false)
	elif anim_name == "game_start_2":
		if frame == 0:
			if _intro_hum_player != null and _intro_hum_player.playing:
				_intro_hum_player.stop()
			_play_intro_wav("sfx_intro_grab.wav", -1.0, false)
		elif frame == 4:
			_play_intro_wav("sfx_intro_suck.wav", -1.0, false)
		elif frame == 8:
			_play_intro_wav("sfx_intro_glasses.wav", -3.0, false)
	elif anim_name == "game_start_3":
		if frame == 0:
			_play_intro_wav("sfx_intro_whoosh.wav", -1.0, false)
		elif frame == 5:
			_play_intro_wav("sfx_intro_warp.wav", -2.0, false)
		elif frame == 8:
			_play_intro_wav("sfx_intro_skull_boom.wav", 0.0, false)


func request_start_sequence() -> void:
	ensure_visuals()
	if _mode != Mode.MENU_IDLE:
		return
	_mode = Mode.WAITING_FOR_IDLE_END


func continue_after_choice() -> void:
	ensure_visuals()
	if _mode != Mode.CYCLE_START_1:
		return
	_mode = Mode.PLAY_START_2
	_play_anim("game_start_2")


func _process(delta: float) -> void:
	if not visible or _body_rect == null or _mode == Mode.FINISHED:
		return
	var spec: Dictionary = ANIM_SPECS.get(_current_anim, ANIM_SPECS["idle"]) as Dictionary
	var frame_count: int = int(spec.get("frames", 1))
	var fps: float = float(spec.get("fps", 7.0))

	_anim_time += delta
	var raw_frame: int = int(floor(_anim_time * fps))
	if raw_frame >= frame_count:
		_on_anim_cycle_completed()
		spec = ANIM_SPECS.get(_current_anim, ANIM_SPECS["idle"]) as Dictionary
		frame_count = int(spec.get("frames", 1))
		fps = float(spec.get("fps", 7.0))
		raw_frame = int(floor(_anim_time * fps)) % maxi(frame_count, 1)

	if raw_frame != _frame_idx:
		_apply_frame(raw_frame)
		_trigger_cutscene_frame_sfx(_current_anim, raw_frame)

	if is_inside_tree() and get_viewport() != null:
		_update_interactive_layers(spec)


func _on_anim_cycle_completed() -> void:
	match _mode:
		Mode.MENU_IDLE:
			var next_anim: String = _roll_next_menu_anim()
			_last_menu_anim = next_anim
			_play_anim(next_anim)
		Mode.WAITING_FOR_IDLE_END:
			if _current_anim != "idle":
				_play_anim("idle")
			else:
				_mode = Mode.PLAY_START_1
				_play_anim("start_game_1")
		Mode.PLAY_START_1:
			_mode = Mode.CYCLE_START_1
			_play_anim("start_game_1_cycle")
			start_cycle_entered.emit()
		Mode.CYCLE_START_1:
			_play_anim("start_game_1_cycle")
		Mode.PLAY_START_2:
			_mode = Mode.PLAY_START_3
			_play_anim("game_start_3")
		Mode.PLAY_START_3:
			_mode = Mode.FINISHED
			_anim_time = float(int(ANIM_SPECS["game_start_3"]["frames"]) - 1) / float(ANIM_SPECS["game_start_3"]["fps"])
			_apply_frame(int(ANIM_SPECS["game_start_3"]["frames"]) - 1)
			intro_cutscene_finished.emit()
		Mode.FINISHED:
			pass


func _roll_next_menu_anim() -> String:
	if _last_menu_anim == "blink":
		var roll75: int = randi() % 75
		if roll75 < 55:
			return "idle"
		if roll75 < 65:
			return "blinking"
		return "mousework"
	var roll100: int = randi() % 100
	if roll100 < 55:
		return "idle"
	if roll100 < 80:
		return "blink"
	if roll100 < 90:
		return "blinking"
	return "mousework"


func _play_anim(anim_name: String) -> void:
	_current_anim = anim_name
	_anim_time = 0.0
	_frame_idx = -1
	_apply_frame(0)


func _apply_frame(idx: int) -> void:
	_frame_idx = idx
	var spec: Dictionary = ANIM_SPECS.get(_current_anim, ANIM_SPECS["idle"]) as Dictionary
	var prefix: String = String(spec.get("prefix", "idle"))
	var count: int = int(spec.get("frames", 1))
	var has_eyes: bool = bool(spec.get("has_eyes", false))
	var has_mouse: bool = bool(spec.get("has_mouse", false))

	var body_frames: Array[Texture2D] = _get_anim_frames(prefix, count)
	if _body_rect != null:
		_body_rect.texture = body_frames[idx] if idx >= 0 and idx < body_frames.size() else null

	if _eyes_rect != null:
		_eyes_rect.visible = has_eyes
		if has_eyes:
			var eye_frames: Array[Texture2D] = _get_anim_frames("%s_eyes" % prefix, count)
			_eyes_rect.texture = eye_frames[idx] if idx >= 0 and idx < eye_frames.size() else null
		else:
			_eyes_rect.texture = null

	if _mouse_rect != null:
		_mouse_rect.visible = has_mouse
		if not has_mouse:
			_mouse_rect.texture = null


func _update_interactive_layers(spec: Dictionary) -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var mpos: Vector2 = vp.get_mouse_position()

	if bool(spec.get("has_eyes", false)) and _eyes_rect != null and _eyes_rect.visible:
		# Gaze origin: top-center of viewport (character looks down at the laptop screen).
		var dx: float = clampf((mpos.x - vp_size.x * 0.5) / maxf(vp_size.x * 0.5, 1.0), -1.0, 1.0)
		var px: int = clampi(int(round(dx * 2.2)), -2, 2)
		_eyes_rect.position = Vector2(float(px) * SPRITE_SCALE, 0.0)

	if bool(spec.get("has_mouse", false)) and _mouse_rect != null and _mouse_rect.visible:
		var pressed: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		_mouse_rect.texture = _get_mouse_tex(pressed)
		var nx: float = clampf((mpos.x / vp_size.x) * 2.0 - 1.0, -1.0, 1.0)
		var ny: float = clampf((mpos.y / vp_size.y) * 2.0 - 1.0, -1.0, 1.0)
		var mx: int = clampi(int(round(nx * 4.0)), -4, 4)
		var my: int = clampi(int(round(ny * 8.0)), 0, 8) if ny >= 0.0 else clampi(int(round(ny * 2.0)), -2, 0)
		_mouse_rect.position = Vector2(float(mx) * SPRITE_SCALE, float(my) * SPRITE_SCALE)


static func _get_anim_frames(prefix: String, count: int) -> Array[Texture2D]:
	if _frame_cache.has(prefix):
		return _frame_cache[prefix] as Array[Texture2D]
	var arr: Array[Texture2D] = []
	for i: int in range(1, count + 1):
		var path: String = "%s/%s_%d.png" % [INTRO_DIR, prefix, i]
		var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
		arr.append(tex)
	_frame_cache[prefix] = arr
	return arr


static func _get_mouse_tex(clicked: bool) -> Texture2D:
	if clicked:
		if _mouse_clicked_tex == null:
			var p: String = "%s/clicked_mouse_1.png" % INTRO_DIR
			if ResourceLoader.exists(p):
				_mouse_clicked_tex = load(p) as Texture2D
		return _mouse_clicked_tex
	if _mouse_tex == null:
		var p: String = "%s/mouse_1.png" % INTRO_DIR
		if ResourceLoader.exists(p):
			_mouse_tex = load(p) as Texture2D
	return _mouse_tex
