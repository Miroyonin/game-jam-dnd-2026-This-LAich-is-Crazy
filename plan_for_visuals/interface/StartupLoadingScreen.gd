class_name StartupLoadingScreen
extends Control

const TARGET_SCENE_PATH: String = "res://interface/main_menu.tscn"
const FRAME_COUNT: int = 18
const FPS: float = 12.0
const MIN_DISPLAY_TIME: float = 1.6

@onready var bg: ColorRect = $Background
@onready var texture_rect: TextureRect = $CenterContainer/TextureRect

var _frames: Array[Texture2D] = []
var _current_frame_index: int = 0
var _anim_timer: float = 0.0
var _elapsed_time: float = 0.0
var _is_transitioning: bool = false
var _target_scene_loaded: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_load_frames()
	if _frames.size() > 0 and texture_rect:
		texture_rect.texture = _frames[0]

	# Запуск фоновой подгрузки ресурсов главного меню
	var err: Error = ResourceLoader.load_threaded_request(TARGET_SCENE_PATH)
	if err != OK:
		push_warning("ResourceLoader.load_threaded_request failed with error %d, fallback to direct change." % err)
		_target_scene_loaded = true


func _load_frames() -> void:
	_frames.clear()
	for i in range(1, FRAME_COUNT + 1):
		var path: String = "res://assets/UI/laoding_frame%d.png" % i
		if ResourceLoader.exists(path):
			var tex: Texture2D = load(path) as Texture2D
			if tex:
				_frames.append(tex)


func _process(delta: float) -> void:
	if _is_transitioning:
		return

	_elapsed_time += delta

	# Покадровая смена анимации
	if _frames.size() > 0 and texture_rect:
		_anim_timer += delta
		var frame_duration: float = 1.0 / FPS
		if _anim_timer >= frame_duration:
			_anim_timer -= frame_duration
			_current_frame_index = (_current_frame_index + 1) % _frames.size()
			texture_rect.texture = _frames[_current_frame_index]

	# Проверка готовности главного меню
	if not _target_scene_loaded:
		var progress: Array = []
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(TARGET_SCENE_PATH, progress)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_target_scene_loaded = true
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("Не удалось асинхронно загрузить сцену главного меню.")
			_target_scene_loaded = true

	# Переход к игре/меню после окончания анимации загрузки
	if _elapsed_time >= MIN_DISPLAY_TIME and _target_scene_loaded:
		_finish_loading()


func _unhandled_input(event: InputEvent) -> void:
	if _is_transitioning:
		return
	if event is InputEventKey or event is InputEventMouseButton:
		if event.is_pressed() and _elapsed_time >= 1.0 and _target_scene_loaded:
			_finish_loading()


func _finish_loading() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_OUT)
	await tween.finished

	var packed: PackedScene = ResourceLoader.load_threaded_get(TARGET_SCENE_PATH) as PackedScene
	if packed:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(TARGET_SCENE_PATH)
