extends Panel


func _ready() -> void:
	if PaletteManager:
		PaletteManager.palette_changed.connect(_on_palette_changed)
		PaletteManager.apply_to_object(self)


func _on_palette_changed(_accent: Color, _normal: Color, char_row: int, accent_row: int, bg_row: int) -> void:
	if PaletteManager:
		PaletteManager.apply_shader_params(self, char_row, accent_row, bg_row)
