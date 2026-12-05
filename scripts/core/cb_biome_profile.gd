class_name CBBiomeProfile
extends Resource

## Cumulative biome ladder profile (FOREST implemented in v1.1; CASTLE/DUNGEON slots reserved).

@export var biome: CBTypes.Biome = CBTypes.Biome.FOREST
@export var display_name: String = "ЛЕС"
@export var implemented: bool = true
@export var unlocked_moves: Array[CBTypes.LichMove] = []


static func for_biome(p_biome: CBTypes.Biome) -> CBBiomeProfile:
	var profile := CBBiomeProfile.new()
	profile.biome = p_biome
	match p_biome:
		CBTypes.Biome.FOREST:
			profile.display_name = CBLocale.pick("ЛЕС", "FOREST")
			profile.implemented = true
			profile.unlocked_moves = [
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.LichMove.PUSH_TREE,
				CBTypes.LichMove.SUMMON_RARE_ENEMY,
			]
		CBTypes.Biome.CASTLE:
			profile.display_name = CBLocale.pick("ЗАМОК", "CASTLE")
			profile.implemented = true
			profile.unlocked_moves = [
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.LichMove.PUSH_TREE,
				CBTypes.LichMove.SUMMON_RARE_ENEMY,
				CBTypes.LichMove.SHIFT_ROW,
				CBTypes.LichMove.PLACE_TRAP,
			]
		CBTypes.Biome.DUNGEON:
			profile.display_name = CBLocale.pick("ТЕМНИЦА", "DUNGEON")
			profile.implemented = true
			profile.unlocked_moves = [
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.LichMove.PUSH_TREE,
				CBTypes.LichMove.SUMMON_RARE_ENEMY,
				CBTypes.LichMove.SHIFT_ROW,
				CBTypes.LichMove.PLACE_TRAP,
				CBTypes.LichMove.TEAR_ARENA,
				CBTypes.LichMove.COMPRESS_ARENA,
			]
		CBTypes.Biome.BOSS_SANCTUM:
			profile.display_name = CBLocale.pick("ЧЕРТОГ ЛИЧА", "LICH SANCTUM")
			profile.implemented = true
			profile.unlocked_moves = []
	return profile
