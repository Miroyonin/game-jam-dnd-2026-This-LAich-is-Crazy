class_name CBWorldState
extends RefCounted

## Pure sparse-grid game state with sliding window tracking and zero engine scene dependencies.

var stage: CBTypes.Stage = CBTypes.Stage.TUTORIAL
var biome: CBTypes.Biome = CBTypes.Biome.FOREST
var round_index: int = 1
var tutorial_etude: int = 1

var grid: Dictionary = {}
var board_min: Vector2i = Vector2i.ZERO
var board_max: Vector2i = Vector2i.ZERO

var window_center: Vector2i = Vector2i.ZERO
var window_radius: int = 3
var window_shape_seed: int = 0

var player_pos: Vector2i = Vector2i.ZERO
var prev_player_pos: Vector2i = Vector2i.ZERO
var last_move_dir: Vector2i = Vector2i(1, 0)
var player_hp: int = 5
var player_max_hp: int = 5
var biome_max_hp_bonus: int = 0
var total_hp_sacrificed: int = 0

var turns_since_lich: int = 0
var turns_since_progress: int = 0
var turn_index: int = 0
var lich_cooldown: int = 0

var beacons_claimed: int = 0
var beacons_required: int = 2
var active_goal_pos: Vector2i = Vector2i.ZERO
var active_goal_tile_type: CBTypes.TileType = CBTypes.TileType.FOREST_BEACON
var has_active_goal: bool = false
var best_goal_bfs_dist: int = 999
var last_goal_dir_index: int = -1
var enemies_spawned_in_round: int = 0

var enemies: Array[CBTypes.EnemyState] = []
var active_ricochet: Variant = null
var incubators: Array[Dictionary] = []
var next_incubator_id: int = 1
var pending_lich_move: CBTypes.PendingLichMove = null
var next_enemy_id: int = 1
var has_last_swap: bool = false
var last_swap_a: Vector2i = Vector2i.ZERO
var last_swap_b: Vector2i = Vector2i.ZERO
var has_last_push: bool = false
var last_push_dest: Vector2i = Vector2i.ZERO
var has_last_shift: bool = false
var last_shift_dir: Vector2i = Vector2i.ZERO
var last_shift_line: int = 0
var last_lich_move: CBTypes.LichMove = CBTypes.LichMove.NONE
var torn_cells: Dictionary = {}
var permanent_holes: Dictionary = {}
var last_tear_cells: Array[Vector2i] = []
var chasm_active: bool = false
var chasm_axis: int = 0
var chasm_gap_width: int = 1
var chasm_seam_map: Dictionary = {}
var chasm_torn_cells: Array[Vector2i] = []
var chasm_bridge_cells: Array[Vector2i] = []
var chasm_age: int = 0
var queued_lich_moves: Array[CBTypes.PendingLichMove] = []
var mind: CBLichMind = CBLichMind.new()
var meta: CBMetaMemory = CBMetaMemory.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var rules: CBContractRuleset = CBContractRuleset.new()
var table_mode: String = ""
var table_return_stage: CBTypes.Stage = CBTypes.Stage.TUTORIAL
var table_cards: Array[CBContractDef] = []
var return_stage_after_cutscene: CBTypes.Stage = CBTypes.Stage.ON_GAME
var active_sequence_id: String = ""
var active_scenario_id: String = ""

var boss_active_telegraphs: Array[CBTypes.PendingLichMove] = []
var boss_phase: int = 1
var boss_act_index: int = 0
var boss_checkpoint_phase: int = 1
var boss_beacons_claimed: int = 0
var boss_beacons_required: int = 0
var boss_avatar_spawned: bool = false
var boss_stunned_active: bool = false
var boss_waiting_tear_confirm: bool = false
var boss_arena_mask: String = "WALLED_9X9"
var boss_initial_contracts: Array[CBContractDef] = []
var boss_last_torn_contract: CBContractDef = null
var boss_completed: bool = false
var boss_playlist_runtime: Dictionary = {}
var selected_ending_id: String = ""
var camera_side: int = 0
var camera_mode: int = 0
var lich_perch_side: CBTypes.CameraSide = CBTypes.CameraSide.NORTH
var tile_visual_biome: Dictionary = {}


func clear_chasm() -> void:
	chasm_active = false
	chasm_axis = 0
	chasm_gap_width = 1
	chasm_seam_map.clear()
	chasm_torn_cells.clear()
	chasm_bridge_cells.clear()
	chasm_age = 0


func clear_for_new_board() -> void:
	grid.clear()
	board_min = Vector2i.ZERO
	board_max = Vector2i.ZERO
	window_center = Vector2i.ZERO
	window_shape_seed = 0
	player_pos = Vector2i.ZERO
	prev_player_pos = Vector2i.ZERO
	last_move_dir = Vector2i(1, 0)
	turns_since_lich = 0
	turns_since_progress = 0
	turn_index = 0
	lich_cooldown = 0
	beacons_claimed = 0
	active_goal_pos = Vector2i.ZERO
	active_goal_tile_type = CBTypes.TileType.FOREST_BEACON
	has_active_goal = false
	best_goal_bfs_dist = 999
	last_goal_dir_index = -1
	enemies_spawned_in_round = 0
	enemies.clear()
	active_ricochet = null
	incubators.clear()
	next_incubator_id = 1
	pending_lich_move = null
	has_last_swap = false
	last_swap_a = Vector2i.ZERO
	last_swap_b = Vector2i.ZERO
	has_last_push = false
	last_push_dest = Vector2i.ZERO
	has_last_shift = false
	last_shift_dir = Vector2i.ZERO
	last_shift_line = 0
	last_lich_move = CBTypes.LichMove.NONE
	torn_cells.clear()
	permanent_holes.clear()
	last_tear_cells.clear()
	queued_lich_moves.clear()
	boss_active_telegraphs.clear()
	boss_stunned_active = false
	boss_waiting_tear_confirm = false
	boss_playlist_runtime.clear()
	lich_perch_side = CBTypes.CameraSide.NORTH
	tile_visual_biome.clear()
	clear_chasm()
	mind.reset_for_new_board(round_index, biome)


func reset_boss_state() -> void:
	boss_active_telegraphs.clear()
	boss_phase = 1
	boss_act_index = 0
	boss_checkpoint_phase = 1
	boss_beacons_claimed = 0
	boss_beacons_required = 0
	boss_avatar_spawned = false
	boss_stunned_active = false
	boss_waiting_tear_confirm = false
	boss_arena_mask = "WALLED_9X9"
	boss_initial_contracts.clear()
	boss_last_torn_contract = null
	boss_completed = false
	selected_ending_id = ""
	camera_side = 0
	camera_mode = 0


func reset_mind_for_new_run() -> void:
	biome_max_hp_bonus = 0
	total_hp_sacrificed = 0
	mind.reset_for_new_run()
	if meta != null:
		meta.start_new_run()
		meta.seed_mind_habits(mind)
	rules.clear_for_new_run(self)
	table_mode = ""
	table_cards.clear()
	boss_playlist_runtime.clear()
	reset_boss_state()


func get_tile(pos: Vector2i) -> int:
	if not grid.has(pos):
		return int(CBTypes.TileType.WALL)
	return int(grid[pos])


func get_visual_biome(pos: Vector2i) -> CBTypes.Biome:
	if tile_visual_biome.has(pos):
		return int(tile_visual_biome[pos]) as CBTypes.Biome
	return biome


func set_tile(pos: Vector2i, tile: int) -> void:
	grid[pos] = tile


static func is_passable_tile(tile: int) -> bool:
	return (
		tile != int(CBTypes.TileType.WALL)
		and tile != int(CBTypes.TileType.TREE)
		and tile != int(CBTypes.TileType.BOSS_STUNNED)
	)


func is_walkable(pos: Vector2i) -> bool:
	if not grid.has(pos):
		return false
	return is_passable_tile(int(grid[pos]))


func is_cell_free_for_actor(pos: Vector2i) -> bool:
	if not is_walkable(pos):
		return false
	if pos == player_pos:
		return false
	return get_enemy_at(pos) == null


func get_enemy_at(pos: Vector2i) -> CBTypes.EnemyState:
	for enemy: CBTypes.EnemyState in enemies:
		if enemy.hp > 0 and enemy.pos == pos:
			return enemy
	return null


func remove_enemy(target_enemy: CBTypes.EnemyState) -> void:
	for i: int in range(enemies.size()):
		if enemies[i] == target_enemy:
			enemies.remove_at(i)
			return


func add_enemy(
	pos: Vector2i,
	hp: int = 2,
	just_spawned: bool = true,
	archetype: CBTypes.EnemyArchetype = CBTypes.EnemyArchetype.STALKER
) -> CBTypes.EnemyState:
	var enemy := CBTypes.EnemyState.new(next_enemy_id, pos, hp, just_spawned, archetype)
	next_enemy_id += 1
	enemies.append(enemy)
	return enemy


func recompute_bounds() -> void:
	if grid.is_empty():
		board_min = Vector2i.ZERO
		board_max = Vector2i.ZERO
		return
	var first: bool = true
	var min_x: int = 0
	var max_x: int = 0
	var min_y: int = 0
	var max_y: int = 0
	for key: Variant in grid.keys():
		var p: Vector2i = key as Vector2i
		if first:
			min_x = p.x
			max_x = p.x
			min_y = p.y
			max_y = p.y
			first = false
		else:
			min_x = mini(min_x, p.x)
			max_x = maxi(max_x, p.x)
			min_y = mini(min_y, p.y)
			max_y = maxi(max_y, p.y)
	board_min = Vector2i(min_x, min_y)
	board_max = Vector2i(max_x, max_y)


func clone_grid() -> Dictionary:
	return grid.duplicate()
