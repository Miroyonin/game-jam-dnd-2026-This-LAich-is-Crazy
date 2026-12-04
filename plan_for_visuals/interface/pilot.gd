# scripts/ui/CharacterMenuSprite.gd
class_name CharacterMenuSprite
extends AnimatedSprite2D

const ANIM_MAIN: StringName = &"idle"
const ANIM_RARE_1: StringName = &"blinking"
const ANIM_RARE_2: StringName = &"reading"
const ANIM_START_GAME: StringName = &"start_game"

const CHANCE_MAIN: int = 60
const CHANCE_RARE_1: int = 20
const CHANCE_RARE_2: int = 20

var _is_cutscene_active: bool = false

func _ready() -> void:
	if PaletteManager:
		PaletteManager.palette_changed.connect(_on_palette_changed)
		PaletteManager.apply_to_object(self)
		
	animation_finished.connect(_on_animation_finished)
	play(ANIM_MAIN)

func _on_palette_changed(_accent: Color, _normal: Color, char_row: int, accent_row: int, bg_row: int) -> void:
	if PaletteManager:
		PaletteManager.apply_shader_params(self, char_row, accent_row, bg_row)

func _on_animation_finished() -> void:
	# Если запущена катсцена старта, рандомные фоновые анимации не возобновляются
	if _is_cutscene_active:
		return
		
	var roll: int = randi() % 100
	if roll < CHANCE_MAIN:
		play(ANIM_MAIN)
	elif roll < CHANCE_MAIN + CHANCE_RARE_1:
		play(ANIM_RARE_1)
	else:
		play(ANIM_RARE_2)

## Запуск сюжетной анимации с отключением рандомайзера
func play_start_cutscene() -> void:
	_is_cutscene_active = true
	if sprite_frames and sprite_frames.has_animation(ANIM_START_GAME):
		play(ANIM_START_GAME)
	else:
		push_warning("Анимация '%s' отсутствует в SpriteFrames!" % ANIM_START_GAME)
