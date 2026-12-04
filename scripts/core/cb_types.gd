class_name CBTypes
extends RefCounted

## Core enumerations, direction helpers, and pure data structures for contract_branch.

const BASE_MAX_HP: int = 5

enum Stage {
	MAIN_MENU,
	TUTORIAL,
	ON_GAME,
	INTERMISSION_FIELD,
	CONTRACT_TABLE,
	CUTSCENE,
	SCRIPTED_SCENARIO,
	BOSS_FIGHT,
}

enum VoiceTone {
	MOCKING,
	ANNOYED,
	DRAMATIC,
	WHISPER,
}

enum CameraSide {
	SOUTH = 0,
	EAST = 1,
	NORTH = 2,
	WEST = 3,
}

enum CameraMode {
	ARENA_CENTER = 0,
	FOLLOW_HERO = 1,
}

enum ContractClass {
	VOW,
	TECTONIC,
	PREDATION,
	SABOTAGE,
	TEMPERAMENT,
}

enum Biome {
	FOREST,
	CASTLE,
	DUNGEON,
	BOSS_SANCTUM,
}

enum EnemyArchetype {
	STALKER,
	CHARGER,
	LEAPER,
	SENTINEL,
	LICH_AVATAR,
}

enum TileType {
	FLOOR,
	WALL,
	TREE,
	TUTORIAL_BEACON,
	FOREST_BEACON,
	NEXT_ROUND_PORTAL,
	SKIP_WARNING,
	SKIP_PORTAL,
	SPARRING_RUNE,
	FUTURE_PEDESTAL_SLOT,
	SPIKE_TRAP,
	BLAST_TRAP,
	BOSS_BEACON,
}

enum LichMove {
	NONE,
	SWAP_BLOCKS,
	PUSH_TREE,
	SUMMON_RARE_ENEMY,
	SHIFT_ROW,
	PLACE_TRAP,
	TEAR_ARENA,
	COMPLEX_TRAP,
	COMPRESS_ARENA,
	COMPOSITE_ACT,
	SPLIT_TEAR,
	HAND_SLAM,
	ARENA_MORPH,
	STONE_BARRAGE,
	SYMMETRY_SHIFT,
	CUSTOM_TEAR,
	SPAWN_RICOCHET,
	SPAWN_INCUBATOR,
}

enum CauseId {
	NONE,
	CAUSE_TRAPPED,
	CAUSE_TREE_LINE,
	CAUSE_BEACON_GUARD,
	CAUSE_FREE_ROAM_OR_STALL,
	CAUSE_TUTORIAL,
	CAUSE_CASTLE_SHIFT,
	CAUSE_TRAP_PATH,
	CAUSE_DUNGEON_TEAR,
	CAUSE_COMPLEX_TRAP,
	CAUSE_DUNGEON_COMPRESS,
	CAUSE_FOREST_WALL,
	CAUSE_CASTLE_SPLIT,
	CAUSE_GUARD_ROOM,
	CAUSE_ABYSS_CASCADE,
	CAUSE_MIND_TACTIC,
	CAUSE_BOSS_PHASE,
}

enum EventType {
	PLAYER_STEP,
	PLAYER_BUMPED_WALL,
	PLAYER_BUMPED_TREE,
	LICH_TELEGRAPHED,
	ENEMY_TELEGRAPHED,
	SWAP_EXECUTED,
	SWAP_BLOCKED,
	TREE_PUSHED,
	TREE_FELL_ABYSS,
	ENEMY_SUMMONED,
	SUMMON_BLOCKED,
	CLOSE_CALL,
	ENEMY_HIT,
	TREE_HIT_ENEMY,
	ENEMY_KILLED,
	ENEMY_MOVED,
	ENEMY_FELL_ABYSS,
	TILES_CRUMBLED,
	TILES_GROWN,
	PLAYER_DAMAGED,
	PLAYER_DIED,
	BEACON_CLAIMED,
	PORTAL_OPENED,
	PORTAL_ENTERED,
	BOARD_SWEPT,
	LICH_TAUNT,
	ROW_SHIFTED,
	TRAP_PLACED,
	TRAP_BLOCKED,
	TRAP_TRIGGERED,
	ARENA_TORN,
	BLAST_TRAP_PLACED,
	BLAST_TRAP_PRIMED,
	BLAST_DETONATED,
	OBSTACLE_DESTROYED,
	ARENA_COMPRESSED,
	ARENA_SPLIT,
	ENEMY_FRIENDLY_FIRE,
	BOSS_HAND_SLAM,
	BOSS_ARENA_MORPHED,
	BOSS_BEACON_HEAL,
	BOSS_PHASE_ADVANCED,
	BOSS_CONTRACT_TORN,
	BOSS_VICTORY,
	LICH_POISED,
	LICH_BLUFFED,
	LICH_TRICKSTER_ACT,
	LICH_RESPECT_PAUSE,
	LICH_PERCH_MOVED,
	BRIDGE_GATE_SPAWN,
	SCENARIO_COLLAPSE_FALL,
	RICOCHET_SPAWNED,
	RICOCHET_JUMPED,
	RICOCHET_HIT_ENEMY,
	RICOCHET_FADED,
	INCUBATOR_SPAWNED,
	INCUBATOR_CRUSHED,
	INCUBATOR_HATCHED,
}

static var DIRS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(0, 1),
	Vector2i(-1, 0),
	Vector2i(1, 0),
]


static func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


static func cause_name(cause: CauseId) -> String:
	match cause:
		CauseId.CAUSE_TRAPPED:
			return "CAUSE_TRAPPED"
		CauseId.CAUSE_TREE_LINE:
			return "CAUSE_TREE_LINE"
		CauseId.CAUSE_BEACON_GUARD:
			return "CAUSE_BEACON_GUARD"
		CauseId.CAUSE_FREE_ROAM_OR_STALL:
			return "CAUSE_FREE_ROAM_OR_STALL"
		CauseId.CAUSE_TUTORIAL:
			return "CAUSE_TUTORIAL"
		CauseId.CAUSE_CASTLE_SHIFT:
			return "CAUSE_CASTLE_SHIFT"
		CauseId.CAUSE_TRAP_PATH:
			return "CAUSE_TRAP_PATH"
		CauseId.CAUSE_DUNGEON_TEAR:
			return "CAUSE_DUNGEON_TEAR"
		CauseId.CAUSE_COMPLEX_TRAP:
			return "CAUSE_COMPLEX_TRAP"
		CauseId.CAUSE_DUNGEON_COMPRESS:
			return "CAUSE_DUNGEON_COMPRESS"
		CauseId.CAUSE_FOREST_WALL:
			return "CAUSE_FOREST_WALL"
		CauseId.CAUSE_CASTLE_SPLIT:
			return "CAUSE_CASTLE_SPLIT"
		CauseId.CAUSE_GUARD_ROOM:
			return "CAUSE_GUARD_ROOM"
		CauseId.CAUSE_ABYSS_CASCADE:
			return "CAUSE_ABYSS_CASCADE"
		CauseId.CAUSE_MIND_TACTIC:
			return "CAUSE_MIND_TACTIC"
		CauseId.CAUSE_BOSS_PHASE:
			return "CAUSE_BOSS_PHASE"
		_:
			return "NONE"


static func move_name(move: LichMove) -> String:
	match move:
		LichMove.SWAP_BLOCKS:
			return "SWAP_BLOCKS"
		LichMove.PUSH_TREE:
			return "PUSH_TREE"
		LichMove.SUMMON_RARE_ENEMY:
			return "SUMMON_RARE_ENEMY"
		LichMove.SHIFT_ROW:
			return "SHIFT_ROW"
		LichMove.PLACE_TRAP:
			return "PLACE_TRAP"
		LichMove.TEAR_ARENA:
			return "TEAR_ARENA"
		LichMove.COMPLEX_TRAP:
			return "COMPLEX_TRAP"
		LichMove.COMPRESS_ARENA:
			return "COMPRESS_ARENA"
		LichMove.COMPOSITE_ACT:
			return "COMPOSITE_ACT"
		LichMove.SPLIT_TEAR:
			return "SPLIT_TEAR"
		LichMove.HAND_SLAM:
			return "HAND_SLAM"
		LichMove.ARENA_MORPH:
			return "ARENA_MORPH"
		LichMove.STONE_BARRAGE:
			return "STONE_BARRAGE"
		LichMove.SYMMETRY_SHIFT:
			return "SYMMETRY_SHIFT"
		LichMove.CUSTOM_TEAR:
			return "CUSTOM_TEAR"
		_:
			return "NONE"


static func is_dangerous_move(move: LichMove) -> bool:
	return (
		move == LichMove.PUSH_TREE
		or move == LichMove.SUMMON_RARE_ENEMY
		or move == LichMove.SHIFT_ROW
		or move == LichMove.TEAR_ARENA
		or move == LichMove.COMPRESS_ARENA
		or move == LichMove.COMPOSITE_ACT
		or move == LichMove.SPLIT_TEAR
		or move == LichMove.HAND_SLAM
		or move == LichMove.ARENA_MORPH
		or move == LichMove.STONE_BARRAGE
		or move == LichMove.SYMMETRY_SHIFT
		or move == LichMove.CUSTOM_TEAR
	)


class EnemyState extends RefCounted:
	var id: int = 0
	var pos: Vector2i = Vector2i.ZERO
	var hp: int = 2
	var max_hp: int = 2
	var archetype: EnemyArchetype = EnemyArchetype.STALKER
	var just_spawned: bool = false
	var turns_alive: int = 0
	var has_telegraph: bool = false
	var telegraph_target: Vector2i = Vector2i.ZERO
	var telegraph_cells: Array[Vector2i] = []
	var telegraph_dir: Vector2i = Vector2i.ZERO
	var is_incubated: bool = false

	func _init(
		p_id: int = 0,
		p_pos: Vector2i = Vector2i.ZERO,
		p_hp: int = 2,
		p_just_spawned: bool = true,
		p_archetype: EnemyArchetype = EnemyArchetype.STALKER
	) -> void:
		id = p_id
		pos = p_pos
		hp = p_hp
		max_hp = p_hp
		just_spawned = p_just_spawned
		archetype = p_archetype


class PendingLichMove extends RefCounted:
	var move: LichMove = LichMove.NONE
	var cause_id: CauseId = CauseId.NONE
	var target_a: Vector2i = Vector2i.ZERO
	var target_b: Vector2i = Vector2i.ZERO
	var dir: Vector2i = Vector2i.ZERO
	var preview_cells: Array[Vector2i] = []
	var will_fall_off_edge: bool = false
	var bridge_cells: Array[Vector2i] = []
	var pull_cells: Array[Vector2i] = []
	var seam_map: Dictionary = {}
	var params: Dictionary = {}
	var countdown: int = 1

	func _init(
		p_move: LichMove = LichMove.NONE,
		p_cause_id: CauseId = CauseId.NONE,
		p_target_a: Vector2i = Vector2i.ZERO,
		p_target_b: Vector2i = Vector2i.ZERO,
		p_dir: Vector2i = Vector2i.ZERO,
		p_preview_cells: Array[Vector2i] = [],
		p_will_fall_off_edge: bool = false
	) -> void:
		move = p_move
		cause_id = p_cause_id
		target_a = p_target_a
		target_b = p_target_b
		dir = p_dir
		preview_cells = p_preview_cells.duplicate()
		will_fall_off_edge = p_will_fall_off_edge


class TurnEvent extends RefCounted:
	var type: EventType
	var pos: Vector2i = Vector2i.ZERO
	var target: Vector2i = Vector2i.ZERO
	var dir: Vector2i = Vector2i.ZERO
	var enemy_id: int = -1
	var cause_id: CauseId = CauseId.NONE
	var taunt: String = ""
	var extra: Dictionary = {}

	func _init(
		p_type: EventType,
		p_pos: Vector2i = Vector2i.ZERO,
		p_target: Vector2i = Vector2i.ZERO,
		p_dir: Vector2i = Vector2i.ZERO,
		p_enemy_id: int = -1,
		p_cause_id: CauseId = CauseId.NONE,
		p_taunt: String = "",
		p_extra: Dictionary = {}
	) -> void:
		type = p_type
		pos = p_pos
		target = p_target
		dir = p_dir
		enemy_id = p_enemy_id
		cause_id = p_cause_id
		taunt = p_taunt
		extra = p_extra.duplicate()


static func camera_side_yaw_deg(side: int) -> float:
	match posmod(side, 4):
		1:
			return 90.0
		2:
			return 180.0
		3:
			return -90.0
		_:
			return 0.0


static func rotate_input_dir(dir: Vector2i, side: int) -> Vector2i:
	match posmod(side, 4):
		1:
			return Vector2i(dir.y, -dir.x)
		2:
			return Vector2i(-dir.x, -dir.y)
		3:
			return Vector2i(-dir.y, dir.x)
		_:
			return dir
