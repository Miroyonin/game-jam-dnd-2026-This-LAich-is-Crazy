class_name LanguageSelectMenu
extends Control

## Полупрозрачное меню выбора языка (Русский / Английский),
## открывающееся поверх главного меню при запуске игры.

signal language_selected

@onready var title_label: Label = %TitleLabel
@onready var ru_button: SonnesteinButton = %RussianButton
@onready var en_button: SonnesteinButton = %EnglishButton
@onready var panel_node: Panel = $CenterContainer/Panel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if PaletteManager:
		PaletteManager.palette_changed.connect(_on_palette_changed)
		PaletteManager.apply_to_object(self)

	if ru_button:
		ru_button.pressed.connect(_on_ru_pressed)
	if en_button:
		en_button.pressed.connect(_on_en_pressed)


func _exit_tree() -> void:
	if PaletteManager and PaletteManager.palette_changed.is_connected(_on_palette_changed):
		PaletteManager.palette_changed.disconnect(_on_palette_changed)


func _on_ru_pressed() -> void:
	_select_lang(LocalizationManagerAutoload.Lang.RU)


func _on_en_pressed() -> void:
	_select_lang(LocalizationManagerAutoload.Lang.EN)


func _select_lang(lang: LocalizationManagerAutoload.Lang) -> void:
	if AudioManager and AudioManager.has_method("play_lever_put"):
		AudioManager.play_lever_put()
	if LocalizationManager:
		LocalizationManager.set_language(lang)
	language_selected.emit()

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(func() -> void:
		visible = false
		modulate.a = 1.0
		mouse_filter = Control.MOUSE_FILTER_STOP
	)


func _on_palette_changed(accent: Color, _normal: Color, char_row: int, accent_row: int, bg_row: int) -> void:
	if PaletteManager:
		PaletteManager.apply_shader_params(self, char_row, accent_row, bg_row)
		if panel_node:
			PaletteManager.apply_shader_params(panel_node, char_row, accent_row, bg_row)
	if title_label:
		title_label.add_theme_color_override("font_color", accent)
