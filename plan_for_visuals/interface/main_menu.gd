# scripts/ui/MainMenu.gd
extends Control

@export var move_duration: float = 0.6
@export var crash_shake_duration: float = 1.0

@onready var menu_controls: Control = $MenuControls
@onready var character_anchor: Marker2D = $CharacterAnchor
@onready var character_sprite: CharacterMenuSprite = $CharacterAnchor/CharacterSprite
@onready var shake_component: ShakeComponent = $CharacterAnchor/CharacterSprite/ShakeComponent
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var extras_menu: ExtrasMenu = get_node_or_null("ExtrasMenu") as ExtrasMenu
@onready var lang_select_menu: LanguageSelectMenu = get_node_or_null("LanguageSelectMenu") as LanguageSelectMenu

@onready var start_btn: SonnesteinButton = $MenuControls/MenuBorder/VBoxContainer2/StartButton
@onready var settings_btn: SonnesteinButton = $MenuControls/MenuBorder/VBoxContainer2/VBoxContainer/SettingsButton
@onready var extras_btn: SonnesteinButton = $MenuControls/MenuBorder/VBoxContainer2/VBoxContainer/ExtrasButton
@onready var exit_btn: SonnesteinButton = $MenuControls/MenuBorder/VBoxContainer2/VBoxContainer/ExitButton
@onready var jam_label: Label = %JamLabel

var _is_starting: bool = false


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if settings_menu:
		settings_menu.visible = false
		settings_menu.back_pressed.connect(_on_settings_back_pressed)

	if extras_menu:
		extras_menu.visible = false
		extras_menu.back_pressed.connect(_on_extras_back_pressed)

	if lang_select_menu:
		# Показываем полупрозрачное окно выбора языка перед главным меню, если язык еще не был выбран
		lang_select_menu.visible = not (LocalizationManager and LocalizationManager.has_selected_language)

	if LocalizationManager:
		LocalizationManager.language_changed.connect(_on_language_changed)
	_apply_localization()

	if AudioManager:
		AudioManager.play_main_theme(-16.0)


func _exit_tree() -> void:
	if LocalizationManager and LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: int) -> void:
	_apply_localization()


func _apply_localization() -> void:
	if not LocalizationManager:
		return
	if start_btn:
		start_btn.button_text = LocalizationManager.get_text("menu_start")
	if settings_btn:
		settings_btn.button_text = LocalizationManager.get_text("menu_settings")
	if extras_btn:
		extras_btn.button_text = LocalizationManager.get_text("menu_extras")
	if exit_btn:
		exit_btn.button_text = LocalizationManager.get_text("menu_exit")
	if jam_label:
		jam_label.text = LocalizationManager.get_text("menu_jam_dedication")


func _on_settings_button_pressed() -> void:
	if _is_starting or not settings_menu:
		return
	settings_menu.refresh_sliders_from_audio_server()
	settings_menu.visible = true
	menu_controls.visible = false


func _on_settings_back_pressed() -> void:
	if settings_menu:
		settings_menu.visible = false
	menu_controls.visible = true


func _on_extras_button_pressed() -> void:
	if _is_starting or not extras_menu:
		return
	extras_menu.visible = true
	menu_controls.visible = false


func _on_extras_back_pressed() -> void:
	if extras_menu:
		extras_menu.visible = false
	menu_controls.visible = true


func _on_exit_button_pressed() -> void:
	get_tree().quit()


func _on_start_button_pressed() -> void:
	if _is_starting:
		return
	_is_starting = true

	menu_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_execute_start_sequence()


func _execute_start_sequence() -> void:
	if AudioManager:
		AudioManager.stop_music(0.3)
		AudioManager.play_crush_start()

	var screen_center: Vector2 = get_viewport_rect().size * 0.5
	var menu_exit_x: float = -menu_controls.size.x - 60.0

	# 1. Сдвиг меню влево с растворением + выход спрайта в центр
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(menu_controls, "position:x", menu_exit_x, move_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(menu_controls, "modulate:a", 0.0, move_duration)

	tween.tween_property(character_anchor, "global_position", screen_center, move_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	await tween.finished

	# 2. Проигрывание анимации начала игры
	character_sprite.play_start_cutscene()
	await character_sprite.animation_finished

	# 3. Фаза крушения: запуск жесткой высокочастотной тряски
	shake_component.start_crash_shake(22.0, 0.03)

	# Выжидаем основной пик ударов
	await get_tree().create_timer(crash_shake_duration).timeout

	# 4. Затемнение: спрайт гаснет в силуэт/черноту, а синглтон перекрывает весь экран
	var fade_sprite_tween: Tween = create_tween()
	fade_sprite_tween.tween_property(character_sprite, "modulate", Color.BLACK, 0.6)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN)

	# Синглтон накрывает экран черным оверлеем и загружает TestRoom
	SceneManager.fade_and_switch_scene("res://scenes/TestRoom.tscn", 0.6)
