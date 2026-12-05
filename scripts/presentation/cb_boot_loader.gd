extends Control

const TARGET_SCENE := "res://contract_main.tscn"
const SHEET_TEXTURE: Texture2D = preload("res://assets/ui/loading_lich_sheet.png")

const FRAME_WIDTH := 1280
const FRAME_HEIGHT := 720
const SHEET_COLS := 5
const FRAME_COUNT := 10
const FRAME_DURATION := 0.1
const MIN_SHOW_TIME := 1.0

@onready var _anim_rect: TextureRect = $LoadingAnimation

var _atlas: AtlasTexture
var _elapsed := 0.0
var _frame_timer := 0.0
var _current_frame := 0
var _transitioning := false


func _ready() -> void:
	_atlas = AtlasTexture.new()
	_atlas.atlas = SHEET_TEXTURE
	_apply_frame(0)
	_anim_rect.texture = _atlas

	var err := ResourceLoader.load_threaded_request(TARGET_SCENE)
	if err != OK:
		push_warning("BootLoader: threaded load request failed (%d), falling back." % err)
		get_tree().change_scene_to_file.call_deferred(TARGET_SCENE)
		_transitioning = true


func _process(delta: float) -> void:
	_elapsed += delta
	_frame_timer += delta

	while _frame_timer >= FRAME_DURATION:
		_frame_timer -= FRAME_DURATION
		_current_frame = (_current_frame + 1) % FRAME_COUNT
		_apply_frame(_current_frame)

	if _transitioning or _elapsed < MIN_SHOW_TIME:
		return

	var status := ResourceLoader.load_threaded_get_status(TARGET_SCENE)
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			var packed := ResourceLoader.load_threaded_get(TARGET_SCENE) as PackedScene
			if packed != null:
				_transitioning = true
				get_tree().change_scene_to_packed(packed)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_transitioning = true
			get_tree().change_scene_to_file(TARGET_SCENE)


func _apply_frame(frame_index: int) -> void:
	var col := frame_index % SHEET_COLS
	var row := frame_index / SHEET_COLS
	_atlas.region = Rect2(col * FRAME_WIDTH, row * FRAME_HEIGHT, FRAME_WIDTH, FRAME_HEIGHT)
