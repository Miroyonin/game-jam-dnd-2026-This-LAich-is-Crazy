class_name CBPalette
extends RefCounted

## Frozen 4-role Zughy 32 palette for 2.5D blocking (gl_compatibility safe).

const PLAYER := Color("#41a6f6")
const FLOOR_FOREST := Color("#4a5a48")
const FLOOR_CASTLE := Color("#464b59")
const FLOOR_DUNGEON := Color("#2f2a3a")
const FLOOR_BOSS_SANCTUM := Color("#231c2e")
const FLOOR_INTERMISSION := Color("#5a5353")
const FLOOR_SKIP_WARNING := Color("#4e3b5c")
const WALL := Color("#262326")
const TREE_TRUNK := Color("#6b4433")
const TREE_CANOPY := Color("#397b44")
const CASTLE_PILLAR := Color("#7a7d8a")
const CASTLE_PILLAR_TRIM := Color("#9da3b0")
const DUNGEON_OBELISK := Color("#4f4663")
const DUNGEON_OBELISK_TRIM := Color("#7f6ba6")
const BOSS_WARN_AMBER := Color("#f4b41b")
const TRAP_PLATE := Color("#2f2326")
const BLAST_RUNE_PLATE := Color("#36253b")
const CHARGER_ARMOR := Color("#3a3544")
const TELEGRAPH := Color("#f4b41b")
const TELEGRAPH_DANGER := Color("#e6482e")
const TELEGRAPH_DANGER_ACCENT := Color("#f4b41b")
const TELEGRAPH_LICH_MAGIC := Color("#a25ddc")
const TELEGRAPH_LICH_GOLD := Color("#f4b41b")
const ENEMY := Color("#e6482e")
const ENEMY_PIP_EMPTY := Color("#2f2326")
const PORTAL_NEXT := Color("#73eff7")
const PORTAL_SKIP := Color("#a25ddc")
const LICH_BODY := Color("#a25ddc")
const LICH_BONE := Color("#cfc6b8")
const PEDESTAL_SLOT := Color("#6e686b")
const SPARRING_RUNE := Color("#d47459")
const ABYSS_BG := Color("#141218")
const FLASH_WHITE := Color("#ffffff")


static func make_mat(
	color: Color,
	emission_strength: float = 0.0,
	alpha: float = 1.0,
	unshaded: bool = false
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.roughness = 0.82
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 0.999:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission_strength > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_strength
	return mat
