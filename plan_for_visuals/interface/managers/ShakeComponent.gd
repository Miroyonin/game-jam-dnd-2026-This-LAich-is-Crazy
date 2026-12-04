# scripts/components/ShakeComponent.gd
class_name ShakeComponent
extends Node

## Целевой спрайт или CanvasItem для применения тряски
@export var target: CanvasItem

@export_group("Ambient Bumps")
@export var ambient_enabled: bool = true
@export var min_bump_time: float = 2.0
@export var max_bump_time: float = 5.0
@export var bump_force: float = 15.0

@export_group("Crash / Heavy Shake")
@export var crash_frequency: float = 0.04 # Интервал между ударами (сек)
@export var crash_force: float = 25.0

var _bump_timer: Timer
var _crash_timer: Timer
var _active_tween: Tween
var _is_crashing: bool = false

func _ready() -> void:
	if not target and get_parent() is CanvasItem:
		target = get_parent() as CanvasItem
		
	_setup_timers()
	if ambient_enabled:
		start_ambient()

func _setup_timers() -> void:
	# Таймер случайных фоновых кочек
	_bump_timer = Timer.new()
	_bump_timer.one_shot = true
	_bump_timer.timeout.connect(_on_bump_timeout)
	add_child(_bump_timer)
	
	# Высокочастотный таймер крушения
	_crash_timer = Timer.new()
	_crash_timer.wait_time = crash_frequency
	_crash_timer.timeout.connect(_on_crash_tick)
	add_child(_crash_timer)

# --- Фоновые редкие кочки ---

func start_ambient() -> void:
	_is_crashing = false
	_crash_timer.stop()
	_schedule_next_bump()

func _schedule_next_bump() -> void:
	if not ambient_enabled or _is_crashing:
		return
	_bump_timer.wait_time = randf_range(min_bump_time, max_bump_time)
	_bump_timer.start()

func _on_bump_timeout() -> void:
	var random_offset: Vector2 = Vector2(
		randf_range(-bump_force * 0.3, bump_force * 0.3),
		randf_range(-bump_force, -bump_force * 0.6)
	)
	_apply_offset_tween(random_offset, 0.05, 0.35, Tween.TRANS_ELASTIC)
	_schedule_next_bump()

# --- Высокочастотная тряска (Крушение корабля) ---

## Запуск частой тряски с возможностью переопределения силы и частоты
func start_crash_shake(custom_force: float = -1.0, custom_frequency: float = -1.0) -> void:
	_is_crashing = true
	ambient_enabled = false
	_bump_timer.stop()
	
	if custom_force > 0.0:
		crash_force = custom_force
	if custom_frequency > 0.0:
		_crash_timer.wait_time = custom_frequency
		
	_crash_timer.start()

func _on_crash_tick() -> void:
	# Хаотичный вектор отдачи во все стороны при крушении
	var crash_offset: Vector2 = Vector2(
		randf_range(-crash_force, crash_force),
		randf_range(-crash_force, crash_force)
	)
	# Быстрый шаг без задержки на интерполяцию пружины
	_set_target_offset(crash_offset)

# --- Применение смещения относительно текущего центра ---

func _set_target_offset(val: Vector2) -> void:
	if not target:
		return
	if "offset" in target:
		target.offset = val
	else:
		# Если это обычный Control или Node2D без свойства offset
		target.position = val

func _apply_offset_tween(offset_val: Vector2, time_in: float, time_out: float, trans: Tween.TransitionType) -> void:
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
		
	_active_tween = create_tween()
	var prop: String = "offset" if "offset" in target else "position"
	
	_active_tween.tween_property(target, prop, offset_val, time_in)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(target, prop, Vector2.ZERO, time_out)\
		.set_trans(trans).set_ease(Tween.EASE_OUT)

## Полный сброс смещения в центр
func stop_all() -> void:
	_is_crashing = false
	ambient_enabled = false
	_bump_timer.stop()
	_crash_timer.stop()
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	_set_target_offset(Vector2.ZERO)
