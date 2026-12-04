class_name PauseMenu
extends Control

## Меню паузы во время забега (PauseMenu).
## - Активируется по клавише "P" (или Escape).
## - Повторное нажатие "P" или клик "Продолжить" возвращает в игру.
## - Включает встроенные настройки звука (SettingsMenu).
## - Включает диалог выхода в главное меню с подтверждением и предупреждением о несохранении прогресса.

signal resumed
signal quit_to_main_menu_confirmed

@onready var dim_overlay: ColorRect = $DimOverlay

@onready var main_pause_panel: Control = %MainPausePanel
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel

@onready var resume_btn: SonnesteinButton = %ResumeButton
@onready var settings_btn: SonnesteinButton = %SettingsButton
@onready var quit_btn: SonnesteinButton = %MainMenuButton

@onready var settings_menu: SettingsMenu = %SettingsMenu

@onready var quit_dialog: Control = %QuitConfirmDialog
@onready var warning_title: Label = %WarningTitle
@onready var warning_text: Label = %WarningText
@onready var confirm_quit_btn: SonnesteinButton = %ConfirmQuitButton
@onready var cancel_quit_btn: SonnesteinButton = %CancelQuitButton

var is_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	if PaletteManager:
		PaletteManager.palette_changed.connect(_on_palette_changed)
		PaletteManager.apply_to_object(self)

	if LocalizationManager:
		LocalizationManager.language_changed.connect(_on_language_changed)
	_apply_localization()

	# Кнопки главного меню паузы
	if resume_btn:
		resume_btn.pressed.connect(resume_game)
	if settings_btn:
		settings_btn.pressed.connect(_on_settings_pressed)
	if quit_btn:
		quit_btn.pressed.connect(_on_quit_pressed)

	# Настройки звука
	if settings_menu:
		settings_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		settings_menu.visible = false
		settings_menu.back_pressed.connect(_on_settings_back_pressed)

	# Диалог подтверждения выхода
	if confirm_quit_btn:
		confirm_quit_btn.pressed.connect(_on_confirm_quit_pressed)
	if cancel_quit_btn:
		cancel_quit_btn.pressed.connect(_on_cancel_quit_pressed)

	_show_main_panel()


func _exit_tree() -> void:
	if PaletteManager and PaletteManager.palette_changed.is_connected(_on_palette_changed):
		PaletteManager.palette_changed.disconnect(_on_palette_changed)
	if LocalizationManager and LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: int) -> void:
	_apply_localization()


func _apply_localization() -> void:
	if not LocalizationManager:
		return
	if title_label:
		title_label.text = LocalizationManager.get_text("pause_title")
	if subtitle_label:
		subtitle_label.text = LocalizationManager.get_text("pause_subtitle")
	if resume_btn:
		resume_btn.button_text = LocalizationManager.get_text("pause_resume")
	if settings_btn:
		settings_btn.button_text = LocalizationManager.get_text("pause_settings")
	if quit_btn:
		quit_btn.button_text = LocalizationManager.get_text("pause_main_menu")
	if warning_title:
		warning_title.text = LocalizationManager.get_text("pause_warn_title")
	if warning_text:
		warning_text.text = LocalizationManager.get_text("pause_warn_text")
	if confirm_quit_btn:
		confirm_quit_btn.button_text = LocalizationManager.get_text("pause_confirm_yes")
	if cancel_quit_btn:
		cancel_quit_btn.button_text = LocalizationManager.get_text("pause_confirm_cancel")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# Переключение паузы по клавише P (первичная для веб-экспорта) или Escape
		if event.keycode == KEY_P or event.keycode == KEY_ESCAPE:
			if BunkerStateManager and BunkerStateManager.is_destroyed:
				return
			if GameSequenceManager and GameSequenceManager.current_phase == GameSequenceManagerAutoload.Phase.GAME_OVER:
				return
			_handle_pause_toggle_key()
			get_viewport().set_input_as_handled()


func _handle_pause_toggle_key() -> void:
	if not is_paused:
		pause_game()
	else:
		# Если открыто подменю — возвращаемся на один уровень назад к главному меню паузы
		if settings_menu and settings_menu.visible:
			_on_settings_back_pressed()
		elif quit_dialog and quit_dialog.visible:
			_on_cancel_quit_pressed()
		else:
			resume_game()


func pause_game() -> void:
	if is_paused:
		return
	if BunkerStateManager and BunkerStateManager.is_destroyed:
		return
	if GameSequenceManager and GameSequenceManager.current_phase == GameSequenceManagerAutoload.Phase.GAME_OVER:
		return
	is_paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_show_main_panel()
	visible = true

	if AudioManager and AudioManager.has_method("play_lever_click"):
		AudioManager.play_lever_click()


func resume_game() -> void:
	if not is_paused:
		return
	is_paused = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	visible = false

	if AudioManager and AudioManager.has_method("play_lever_click"):
		AudioManager.play_lever_click()

	resumed.emit()


func _show_main_panel() -> void:
	if main_pause_panel:
		main_pause_panel.visible = true
	if settings_menu:
		settings_menu.visible = false
	if quit_dialog:
		quit_dialog.visible = false


func _on_settings_pressed() -> void:
	if AudioManager and AudioManager.has_method("play_lever_click"):
		AudioManager.play_lever_click()
	if main_pause_panel:
		main_pause_panel.visible = false
	if quit_dialog:
		quit_dialog.visible = false
	if settings_menu:
		settings_menu.visible = true
		settings_menu.refresh_sliders_from_audio_server()


func _on_settings_back_pressed() -> void:
	if settings_menu:
		settings_menu.visible = false
	if main_pause_panel:
		main_pause_panel.visible = true


func _on_quit_pressed() -> void:
	if AudioManager and AudioManager.has_method("play_lever_click"):
		AudioManager.play_lever_click()
	if main_pause_panel:
		main_pause_panel.visible = false
	if settings_menu:
		settings_menu.visible = false
	if quit_dialog:
		quit_dialog.visible = true


func _on_cancel_quit_pressed() -> void:
	if AudioManager and AudioManager.has_method("play_lever_click"):
		AudioManager.play_lever_click()
	if quit_dialog:
		quit_dialog.visible = false
	if main_pause_panel:
		main_pause_panel.visible = true


func _on_confirm_quit_pressed() -> void:
	if AudioManager and AudioManager.has_method("play_lever_click"):
		AudioManager.play_lever_click()

	quit_to_main_menu_confirmed.emit()

	# Обязательно снимаем паузу перед сменой сцены
	is_paused = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Полный сброс директоров и игрового состояния для предотвращения утечек
	if ThreatDirector:
		ThreatDirector.reset_state()
	if BunkerStateManager:
		BunkerStateManager.reset_state()
	if GameSequenceManager:
		GameSequenceManager.reset_state()
	if AudioManager:
		AudioManager.stop_all_gameplay_audio()
	if CCTVController:
		CCTVController.reset_camera()

	# Переход в главное меню
	if SceneManager:
		SceneManager.fade_and_switch_scene("res://interface/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://interface/main_menu.tscn")


func _on_palette_changed(accent: Color, normal: Color, char_row: int, accent_row: int, bg_row: int) -> void:
	if PaletteManager:
		PaletteManager.apply_shader_params(self, char_row, accent_row, bg_row)
		for p in find_children("*", "Panel", true, false):
			PaletteManager.apply_shader_params(p, char_row, accent_row, bg_row)
	if title_label:
		title_label.add_theme_color_override("font_color", accent)
	if subtitle_label:
		subtitle_label.add_theme_color_override("font_color", normal.lightened(0.2))
