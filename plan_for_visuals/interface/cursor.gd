extends Node2D


# Настройки треугольников: (минимальный размер при клике, максимальный размер в покое, скорость вращения, начальный угол)
var triangles = [
	{"min_size": 0.5, "max_size": 5.0, "speed": 1.5, "angle": 0.0, "current_size": 0.5},
	{"min_size": 15.0, "max_size": 20.0, "speed": -1.0, "angle": 0.0, "current_size": 20.0},
	{"min_size": 1.0, "max_size": 25.0, "speed": 2.2, "angle": 0.0, "current_size": 25.0}
]

# Скорость плавного изменения размера (lerp)
@export var lerp_speed: float = 12.0

# Толщина линии контура
@export var line_width: float = 1.0

# Цвет контура (по умолчанию)
@export var cursor_color: Color = Color.WHITE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	# Скрываем стандартный системный курсор мыши
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	
	# Подключаемся к менеджеру палитр
	if PaletteManager:
		PaletteManager.palette_changed.connect(_on_palette_changed)
		PaletteManager.apply_to_object(self)

func _on_palette_changed(accent: Color, _normal: Color, _char_row: int, _accent_row: int, _bg_row: int) -> void:
	# Обновляем цвет векторных линий напрямую
	cursor_color = accent

func _process(delta: float) -> void:
	# Центрируем по позиции курсора
	global_position = get_global_mouse_position()
	
	var is_pressed: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	
	for t in triangles:
		var target_size: float = t["min_size"] if is_pressed else t["max_size"]
		t["current_size"] = lerp(t["current_size"], target_size, lerp_speed * delta)
		t["angle"] += t["speed"] * delta
		
	queue_redraw()

func _draw() -> void:
	for t in triangles:
		draw_hollow_triangle(Vector2.ZERO, t["angle"], t["current_size"], cursor_color)

func draw_hollow_triangle(center: Vector2, angle: float, size: float, color: Color) -> void:
	var p1 = Vector2(size, 0).rotated(angle) + center
	var p2 = Vector2(-size / 2.0, size * 0.866).rotated(angle) + center
	var p3 = Vector2(-size / 2.0, -size * 0.866).rotated(angle) + center
	var points = PackedVector2Array([p1, p2, p3, p1])
	
	# Рисуем сглаженную линию цвета акцента
	draw_polyline(points, color, line_width, true)
