class_name SettingsMenu
extends Control

signal back_pressed

@onready var title_label: Label = $CenterContainer/Panel/MarginContainer/VBoxContainer/TitleLabel
@onready var language_label: Label = %LanguageLabel
@onready var ru_lang_btn: SonnesteinButton = %RuLangButton
@onready var en_lang_btn: SonnesteinButton = %EnLangButton
@onready var master_name_label: Label = $CenterContainer/Panel/MarginContainer/VBoxContainer/MasterGroup/HBoxContainer/Label
@onready var sfx_name_label: Label = $CenterContainer/Panel/MarginContainer/VBoxContainer/SFXGroup/HBoxContainer/Label
@onready var music_name_label: Label = $CenterContainer/Panel/MarginContainer/VBoxContainer/MusicGroup/HBoxContainer/Label

@onready var master_slider: HSlider = %MasterSlider
@onready var master_label: Label = %MasterValueLabel
@onready var master_mute_btn: Button = %MasterMuteButton

@onready var sfx_slider: HSlider = %SFXSlider
@onready var sfx_label: Label = %SFXValueLabel
@onready var sfx_mute_btn: Button = %SFXMuteButton

@onready var music_slider: HSlider = %MusicSlider
@onready var music_label: Label = %MusicValueLabel
@onready var music_mute_btn: Button = %MusicMuteButton

@onready var back_button: SonnesteinButton = %BackButton
@onready var default_button: SonnesteinButton = %DefaultButton

var _is_updating_ui: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if PaletteManager:
		PaletteManager.palette_changed.connect(_on_palette_changed)
		PaletteManager.apply_to_object(self)

	if LocalizationManager:
		LocalizationManager.language_changed.connect(_on_language_changed)
	_apply_localization()

	# Подключение слайдеров
	if master_slider:
		master_slider.value_changed.connect(_on_master_slider_changed)
	if sfx_slider:
		sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	if music_slider:
		music_slider.value_changed.connect(_on_music_slider_changed)

	# Подключение чекбоксов глушения (Mute)
	if master_mute_btn:
		master_mute_btn.toggled.connect(_on_master_mute_toggled)
	if sfx_mute_btn:
		sfx_mute_btn.toggled.connect(_on_sfx_mute_toggled)
	if music_mute_btn:
		music_mute_btn.toggled.connect(_on_music_mute_toggled)

	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	if default_button:
		default_button.pressed.connect(_on_default_pressed)

	if ru_lang_btn:
		ru_lang_btn.pressed.connect(func() -> void: _set_language(LocalizationManagerAutoload.Lang.RU))
	if en_lang_btn:
		en_lang_btn.pressed.connect(func() -> void: _set_language(LocalizationManagerAutoload.Lang.EN))

	refresh_sliders_from_audio_server()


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
		title_label.text = LocalizationManager.get_text("settings_title")
	if language_label:
		language_label.text = LocalizationManager.get_text("settings_language")
	if master_name_label:
		master_name_label.text = LocalizationManager.get_text("settings_master")
	if sfx_name_label:
		sfx_name_label.text = LocalizationManager.get_text("settings_sfx")
	if music_name_label:
		music_name_label.text = LocalizationManager.get_text("settings_music")

	var mute_str: String = LocalizationManager.get_text("settings_mute")
	if master_mute_btn:
		master_mute_btn.text = mute_str
	if sfx_mute_btn:
		sfx_mute_btn.text = mute_str
	if music_mute_btn:
		music_mute_btn.text = mute_str

	if default_button:
		default_button.button_text = LocalizationManager.get_text("settings_reset")
	if back_button:
		back_button.button_text = LocalizationManager.get_text("settings_back")

	_update_language_buttons_visuals()


func _set_language(lang: LocalizationManagerAutoload.Lang) -> void:
	if AudioManager and AudioManager.has_method("play_lever_put"):
		AudioManager.play_lever_put()
	if LocalizationManager:
		LocalizationManager.set_language(lang)


func _update_language_buttons_visuals() -> void:
	var is_ru: bool = LocalizationManager.is_russian() if LocalizationManager else true
	var accent_col: Color = PaletteManager.current_accent_color if PaletteManager else Color(0.3, 0.95, 0.5)
	var normal_col: Color = PaletteManager.current_normal_color if PaletteManager else Color(0.2, 0.25, 0.3)

	if ru_lang_btn:
		ru_lang_btn.border_normal_color = accent_col if is_ru else normal_col
		ru_lang_btn.button_text = "● РУССКИЙ" if is_ru else "РУССКИЙ"
	if en_lang_btn:
		en_lang_btn.border_normal_color = accent_col if not is_ru else normal_col
		en_lang_btn.button_text = "● ENGLISH" if not is_ru else "ENGLISH"


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_on_back_pressed()
			get_viewport().set_input_as_handled()


func refresh_sliders_from_audio_server() -> void:
	if not AudioManager:
		return
	_is_updating_ui = true

	var m_val: float = AudioManager.get_bus_volume_linear(AudioManager.BUS_MASTER)
	var s_val: float = AudioManager.get_bus_volume_linear(AudioManager.BUS_SFX)
	var mus_val: float = AudioManager.get_bus_volume_linear(AudioManager.BUS_MUSIC)

	var m_mute: bool = AudioManager.is_bus_muted(AudioManager.BUS_MASTER)
	var s_mute: bool = AudioManager.is_bus_muted(AudioManager.BUS_SFX)
	var mus_mute: bool = AudioManager.is_bus_muted(AudioManager.BUS_MUSIC)

	if master_slider:
		master_slider.value = roundi(m_val * 100.0)
	if master_label:
		master_label.text = "%d%%" % roundi(m_val * 100.0)
	if master_mute_btn:
		master_mute_btn.button_pressed = m_mute

	if sfx_slider:
		sfx_slider.value = roundi(s_val * 100.0)
	if sfx_label:
		sfx_label.text = "%d%%" % roundi(s_val * 100.0)
	if sfx_mute_btn:
		sfx_mute_btn.button_pressed = s_mute

	if music_slider:
		music_slider.value = roundi(mus_val * 100.0)
	if music_label:
		music_label.text = "%d%%" % roundi(mus_val * 100.0)
	if music_mute_btn:
		music_mute_btn.button_pressed = mus_mute

	_is_updating_ui = false


func _on_master_slider_changed(value: float) -> void:
	if _is_updating_ui or not AudioManager:
		return
	var linear: float = value / 100.0
	AudioManager.set_bus_volume_linear(AudioManager.BUS_MASTER, linear)
	if master_label:
		master_label.text = "%d%%" % roundi(value)
	AudioManager.save_audio_settings()


func _on_sfx_slider_changed(value: float) -> void:
	if _is_updating_ui or not AudioManager:
		return
	var linear: float = value / 100.0
	AudioManager.set_bus_volume_linear(AudioManager.BUS_SFX, linear)
	if sfx_label:
		sfx_label.text = "%d%%" % roundi(value)
	AudioManager.save_audio_settings()


func _on_music_slider_changed(value: float) -> void:
	if _is_updating_ui or not AudioManager:
		return
	var linear: float = value / 100.0
	AudioManager.set_bus_volume_linear(AudioManager.BUS_MUSIC, linear)
	if music_label:
		music_label.text = "%d%%" % roundi(value)
	AudioManager.save_audio_settings()


func _on_master_mute_toggled(button_pressed: bool) -> void:
	if _is_updating_ui or not AudioManager:
		return
	AudioManager.set_bus_muted(AudioManager.BUS_MASTER, button_pressed)
	AudioManager.save_audio_settings()


func _on_sfx_mute_toggled(button_pressed: bool) -> void:
	if _is_updating_ui or not AudioManager:
		return
	AudioManager.set_bus_muted(AudioManager.BUS_SFX, button_pressed)
	AudioManager.save_audio_settings()


func _on_music_mute_toggled(button_pressed: bool) -> void:
	if _is_updating_ui or not AudioManager:
		return
	AudioManager.set_bus_muted(AudioManager.BUS_MUSIC, button_pressed)
	AudioManager.save_audio_settings()


func _on_default_pressed() -> void:
	if not AudioManager:
		return
	AudioManager.set_bus_volume_linear(AudioManager.BUS_MASTER, 1.0)
	AudioManager.set_bus_volume_linear(AudioManager.BUS_SFX, 1.0)
	AudioManager.set_bus_volume_linear(AudioManager.BUS_MUSIC, 0.8)
	AudioManager.set_bus_muted(AudioManager.BUS_MASTER, false)
	AudioManager.set_bus_muted(AudioManager.BUS_SFX, false)
	AudioManager.set_bus_muted(AudioManager.BUS_MUSIC, false)
	AudioManager.save_audio_settings()
	refresh_sliders_from_audio_server()
	if AudioManager.has_method("play_lever_click"):
		AudioManager.play_lever_click()


func _on_back_pressed() -> void:
	if AudioManager and AudioManager.has_method("play_lever_click"):
		AudioManager.play_lever_click()
	back_pressed.emit()


func _on_palette_changed(accent: Color, normal: Color, char_row: int, accent_row: int, bg_row: int) -> void:
	if PaletteManager:
		PaletteManager.apply_shader_params(self, char_row, accent_row, bg_row)
	# Раскрашиваем акцентные надписи
	for lbl in find_children("*", "Label", true, false):
		if lbl.name.ends_with("ValueLabel") or lbl.name == "TitleLabel":
			lbl.add_theme_color_override("font_color", accent)
		else:
			lbl.add_theme_color_override("font_color", normal.lightened(0.2))
	_update_language_buttons_visuals()
