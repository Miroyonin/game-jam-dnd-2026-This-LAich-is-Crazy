class_name CBTableTheme
extends Resource

## Single artist-facing Resource for the 2.5D coin-flip contract table, cards, hand rig, and Lich gaze rig.
## When any texture slot is null, presentation falls back cleanly to procedural Zughy 32 placeholders.

const DEFAULT_THEME_PATH: String = "res://assets/table/table_theme_default.tres"

@export_group("Table 2.5D (XZ Sprites)")
@export var table_cloth_tex: Texture2D = null
@export var table_frame_tex: Texture2D = null

@export_group("Contract Cards & Seals (2D)")
@export var card_vow_tex: Texture2D = null
@export var card_contract_tex: Texture2D = null
@export var stamp_signed_tex: Texture2D = null
@export var wax_seal_tectonic_tex: Texture2D = null
@export var wax_seal_predation_tex: Texture2D = null
@export var wax_seal_sabotage_tex: Texture2D = null
@export var wax_seal_temperament_tex: Texture2D = null

@export_group("Lich Hand Rig (2D, Pivot 0.5 x 0.92)")
@export var hand_point_tex: Texture2D = null
@export var hand_press_tex: Texture2D = null

@export_group("Lich Gaze Rig (3D Sprite3D Layers)")
@export var lich_torso_tex: Texture2D = null
@export var lich_head_neutral_tex: Texture2D = null
@export var lich_head_annoyed_tex: Texture2D = null
@export var lich_head_amused_tex: Texture2D = null
@export var lich_eyes_tex: Texture2D = null
@export var lich_jaw_tex: Texture2D = null

@export_group("Fallback Palette (Zughy 32)")
@export var cloth_color: Color = Color("#262b44")
@export var frame_color: Color = Color("#5d4332")
@export var card_bg_color: Color = Color("#181425")
@export var card_vow_bg_color: Color = Color("#241734")
@export var hand_bone_color: Color = Color("#ead4aa")
@export var hand_sleeve_color: Color = Color("#262b44")
@export var lich_cloak_color: Color = Color("#1e1a2e")
@export var lich_bone_color: Color = Color("#e8dfd2")
@export var lich_eye_color: Color = Color("#a25ddc")


func get_wax_seal(contract_class: int) -> Texture2D:
	match contract_class:
		CBTypes.ContractClass.TECTONIC:
			return wax_seal_tectonic_tex
		CBTypes.ContractClass.PREDATION:
			return wax_seal_predation_tex
		CBTypes.ContractClass.SABOTAGE:
			return wax_seal_sabotage_tex
		CBTypes.ContractClass.TEMPERAMENT:
			return wax_seal_temperament_tex
	return null


static func load_or_default() -> CBTableTheme:
	if ResourceLoader.exists(DEFAULT_THEME_PATH):
		var loaded: Resource = ResourceLoader.load(DEFAULT_THEME_PATH)
		if loaded is CBTableTheme:
			return loaded as CBTableTheme
	return CBTableTheme.new()


static func make_solid_texture(size: Vector2i, col: Color) -> ImageTexture:
	var w: int = maxi(2, size.x)
	var h: int = maxi(2, size.y)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(col)
	return ImageTexture.create_from_image(img)
