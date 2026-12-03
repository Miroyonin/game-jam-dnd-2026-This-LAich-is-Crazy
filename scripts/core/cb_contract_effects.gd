class_name CBContractEffects
extends RefCounted

## Pure v1.11.0 contract effects. All logic is static and operates only on CBWorldState data.


static func try_break_obstacle_on_step(
	state: CBWorldState,
	target: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if state == null or not state.rules.player_breaks_obstacles:
		return false
	if not state.grid.has(target):
		return false
	if state.get_tile(target) != int(CBTypes.TileType.TREE):
		return false
	state.set_tile(target, int(CBTypes.TileType.FLOOR))
	var attention_gain: float = state.rules.break_obstacle_attention
	if attention_gain <= 0.0:
		attention_gain = 35.0
	state.mind.attention = clampf(state.mind.attention + attention_gain, 0.0, 100.0)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.OBSTACLE_DESTROYED,
		target,
		target,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.NONE,
		"",
		{"player_broke": true}
	))
	return true


static func apply_knockback(
	state: CBWorldState,
	enemy: CBTypes.EnemyState,
	dir: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if state == null or enemy == null:
		return false
	if state.rules.player_attack_knockback <= 0:
		return false
	if enemy.hp <= 0:
		return false
	var dst: Vector2i = enemy.pos + dir
	if not state.grid.has(dst):
		var fall_from: Vector2i = enemy.pos
		var falling_id: int = enemy.id
		enemy.hp = 0
		state.remove_enemy(enemy)
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.ENEMY_FELL_ABYSS,
			fall_from,
			dst,
			dir,
			falling_id
		))
		return true
	if not state.is_cell_free_for_actor(dst):
		return false
	var old_pos: Vector2i = enemy.pos
	enemy.pos = dst
	enemy.has_telegraph = false
	enemy.telegraph_target = Vector2i.ZERO
	enemy.telegraph_cells.clear()
	enemy.telegraph_dir = Vector2i.ZERO
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.ENEMY_MOVED,
		old_pos,
		dst,
		dir,
		enemy.id,
		CBTypes.CauseId.NONE,
		"",
		{"knockback": true}
	))
	if state.get_tile(dst) == int(CBTypes.TileType.SPIKE_TRAP):
		state.set_tile(dst, int(CBTypes.TileType.FLOOR))
		enemy.hp -= 1
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.TRAP_TRIGGERED,
			dst,
			dst,
			dir,
			enemy.id
		))
		if enemy.hp <= 0:
			var killed_pos: Vector2i = enemy.pos
			var killed_id: int = enemy.id
			state.remove_enemy(enemy)
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.ENEMY_KILLED,
				killed_pos,
				killed_pos,
				dir,
				killed_id
			))
	return true


static func on_enemy_killed(state: CBWorldState, _events: Array[CBTypes.TurnEvent]) -> void:
	if state == null:
		return
	if state.rules.heal_on_kill <= 0:
		return
	state.player_hp = mini(state.player_max_hp, state.player_hp + state.rules.heal_on_kill)


static func on_cast_broken(state: CBWorldState) -> void:
	if state == null:
		return
	if state.rules.heal_on_cast_break > 0:
		state.player_hp = mini(state.player_max_hp, state.player_hp + state.rules.heal_on_cast_break)
	if state.rules.glitch_double_burst:
		state.mind.attention = clampf(state.mind.attention + 40.0, 0.0, 100.0)


static func tick_landscape_effects(
	state: CBWorldState,
	prev_pos: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> void:
	if state == null:
		return
	var trail_interval: int = state.rules.crumble_trail_interval
	if trail_interval > 0 and state.turn_index > 0 and state.turn_index % trail_interval == 0:
		_crumble_trail_at(state, prev_pos, events)
	var decay_interval: int = state.rules.ambient_decay_interval
	if decay_interval > 0 and state.turn_index > 0 and state.turn_index % decay_interval == 0:
		_decay_edge_floor(state, events)


static func find_safe_teleport_cell(state: CBWorldState) -> Vector2i:
	if state == null:
		return Vector2i.ZERO
	var danger: Dictionary = {}
	for enemy: CBTypes.EnemyState in state.enemies:
		if enemy == null or enemy.hp <= 0:
			continue
		if enemy.has_telegraph:
			danger[enemy.telegraph_target] = true
		for tc: Vector2i in enemy.telegraph_cells:
			danger[tc] = true
	if state.pending_lich_move != null:
		for pc: Vector2i in state.pending_lich_move.preview_cells:
			danger[pc] = true
	var best: Vector2i = state.player_pos
	var best_dist: int = 1 << 30
	var found: bool = false
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if state.get_tile(cell) != int(CBTypes.TileType.FLOOR):
			continue
		if cell == state.player_pos:
			continue
		if state.get_enemy_at(cell) != null:
			continue
		if danger.has(cell):
			continue
		var neighbor_count: int = 0
		for d: Vector2i in CBTypes.DIRS:
			if state.is_walkable(cell + d):
				neighbor_count += 1
		if neighbor_count < 1:
			continue
		var dist: int = CBTypes.manhattan(cell, state.player_pos)
		if (
			not found
			or dist < best_dist
			or (dist == best_dist and (cell.x < best.x or (cell.x == best.x and cell.y < best.y)))
		):
			best = cell
			best_dist = dist
			found = true
	return best if found else state.player_pos


static func try_phantom_teleport(
	state: CBWorldState,
	enemy: CBTypes.EnemyState,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if state == null or enemy == null:
		return false
	if not state.rules.glitch_phantom_spawns:
		return false
	if enemy.id % 3 != 0:
		return false
	var old_player: Vector2i = state.player_pos
	var phantom_pos: Vector2i = enemy.pos
	var phantom_id: int = enemy.id
	state.remove_enemy(enemy)
	state.prev_player_pos = old_player
	state.player_pos = find_safe_teleport_cell(state)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.LICH_TRICKSTER_ACT,
		phantom_pos,
		state.player_pos,
		Vector2i.ZERO,
		phantom_id,
		CBTypes.CauseId.NONE,
		"",
		{"glitch": "PHANTOM_TELEPORT", "from": old_player, "to": state.player_pos}
	))
	return true


static func tick_glitch_effects(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent]
) -> void:
	if state == null:
		return
	if state.rules.glitch_freeze_enemies and state.turn_index > 0 and state.turn_index % 3 == 0:
		_freeze_random_enemy(state, events)
	if state.rules.glitch_random_swaps and state.turn_index > 0 and state.turn_index % 4 == 0:
		_swap_tree_and_floor(state, events)
	if state.rules.lich_can_relocate_player and state.turn_index > 0 and state.turn_index % 6 == 0:
		_relocate_player(state, events)


static func _passable_count(grid: Dictionary) -> int:
	var count: int = 0
	for key: Variant in grid.keys():
		if CBWorldState.is_passable_tile(int(grid[key])):
			count += 1
	return count


static func _keeps_connectivity(state: CBWorldState) -> bool:
	var total: int = _passable_count(state.grid)
	var dists: Dictionary = CBForestBuilder.bfs_distances(state.grid, state.player_pos)
	return dists.size() >= total


static func _crumble_trail_at(
	state: CBWorldState,
	prev_pos: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> void:
	if not state.grid.has(prev_pos):
		return
	if state.get_tile(prev_pos) != int(CBTypes.TileType.FLOOR):
		return
	if prev_pos == state.player_pos:
		return
	if state.get_enemy_at(prev_pos) != null:
		return
	state.grid.erase(prev_pos)
	if _keeps_connectivity(state):
		state.permanent_holes[prev_pos] = true
		state.recompute_bounds()
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.TILES_CRUMBLED,
			prev_pos,
			prev_pos,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.NONE,
			"",
			{"cells": [prev_pos], "trail": true}
		))
	else:
		state.set_tile(prev_pos, int(CBTypes.TileType.FLOOR))


static func _decay_edge_floor(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent]
) -> void:
	var candidates: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if state.get_tile(cell) != int(CBTypes.TileType.FLOOR):
			continue
		if cell == state.player_pos:
			continue
		if state.get_enemy_at(cell) != null:
			continue
		if CBTypes.manhattan(cell, state.player_pos) <= 1:
			continue
		if state.has_active_goal and cell == state.active_goal_pos:
			continue
		var on_edge: bool = false
		for d: Vector2i in CBTypes.DIRS:
			if not state.grid.has(cell + d):
				on_edge = true
				break
		if on_edge:
			candidates.append(cell)
	if candidates.is_empty():
		return
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return CBTypes.manhattan(a, state.player_pos) > CBTypes.manhattan(b, state.player_pos)
	)
	for cell: Vector2i in candidates:
		state.grid.erase(cell)
		if _keeps_connectivity(state):
			state.permanent_holes[cell] = true
			state.recompute_bounds()
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.TILES_CRUMBLED,
				cell,
				cell,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.NONE,
				"",
				{"cells": [cell], "ambient": true}
			))
			return
		state.set_tile(cell, int(CBTypes.TileType.FLOOR))


static func _freeze_random_enemy(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent]
) -> void:
	var candidates: Array[CBTypes.EnemyState] = []
	for enemy: CBTypes.EnemyState in state.enemies:
		if enemy.hp > 0 and enemy.has_telegraph:
			candidates.append(enemy)
	if candidates.is_empty():
		return
	var idx: int = state.rng.randi_range(0, candidates.size() - 1)
	var target: CBTypes.EnemyState = candidates[idx]
	target.has_telegraph = false
	target.telegraph_target = Vector2i.ZERO
	target.telegraph_cells.clear()
	target.telegraph_dir = Vector2i.ZERO
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.LICH_TRICKSTER_ACT,
		target.pos,
		target.pos,
		Vector2i.ZERO,
		target.id,
		CBTypes.CauseId.NONE,
		"",
		{"glitch": "FREEZE", "enemy_id": target.id}
	))


static func _swap_tree_and_floor(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent]
) -> void:
	var trees: Array[Vector2i] = []
	var floors: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if state.get_tile(cell) == int(CBTypes.TileType.TREE):
			trees.append(cell)
		elif state.get_tile(cell) == int(CBTypes.TileType.FLOOR):
			floors.append(cell)
	if trees.is_empty() or floors.is_empty():
		return
	for _attempt: int in range(24):
		var tree_cell: Vector2i = trees[state.rng.randi_range(0, trees.size() - 1)]
		var floor_cell: Vector2i = floors[state.rng.randi_range(0, floors.size() - 1)]
		if tree_cell == floor_cell:
			continue
		if floor_cell == state.player_pos:
			continue
		if state.get_enemy_at(floor_cell) != null:
			continue
		if state.has_active_goal and floor_cell == state.active_goal_pos:
			continue
		state.set_tile(tree_cell, int(CBTypes.TileType.FLOOR))
		state.set_tile(floor_cell, int(CBTypes.TileType.TREE))
		if _keeps_connectivity(state):
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.SWAP_EXECUTED,
				tree_cell,
				floor_cell,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.NONE,
				"",
				{"glitch": "RANDOM_SWAP"}
			))
			return
		state.set_tile(tree_cell, int(CBTypes.TileType.TREE))
		state.set_tile(floor_cell, int(CBTypes.TileType.FLOOR))


static func try_double_spawn_split(
	state: CBWorldState,
	primary_pos: Vector2i,
	arch: CBTypes.EnemyArchetype,
	events: Array[CBTypes.TurnEvent]
) -> void:
	if state == null or not state.rules.double_spawn_split:
		return
	var player: Vector2i = state.player_pos
	var axis: Vector2i = primary_pos - player
	var best: Vector2i = Vector2i.ZERO
	var found: bool = false
	var best_dot: int = 1 << 30
	var best_dist: int = -1
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if state.get_tile(cell) != int(CBTypes.TileType.FLOOR):
			continue
		if not state.is_cell_free_for_actor(cell):
			continue
		if CBTypes.manhattan(cell, player) < 2:
			continue
		if state.has_active_goal and cell == state.active_goal_pos:
			continue
		if CBLichAbilities.is_goal_tile(state.get_tile(cell)):
			continue
		var rel: Vector2i = cell - player
		var dot: int = rel.x * axis.x + rel.y * axis.y
		var dist: int = CBTypes.manhattan(cell, primary_pos)
		var better: bool = false
		if not found:
			better = true
		elif dot != best_dot:
			better = dot < best_dot
		else:
			var prefer_far_split: bool = dot < 0
			if prefer_far_split:
				better = dist > best_dist
			else:
				better = dist < best_dist
			if not better and dist == best_dist:
				better = cell.x < best.x or (cell.x == best.x and cell.y < best.y)
		if better:
			best = cell
			best_dot = dot
			best_dist = dist
			found = true
	if not found:
		return
	var spawned: CBTypes.EnemyState = state.add_enemy(best, 2 + state.rules.enemy_hp_bonus, false, arch)
	state.enemies_spawned_in_round += 1
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.ENEMY_SUMMONED,
		best,
		best,
		Vector2i.ZERO,
		spawned.id,
		CBTypes.CauseId.NONE,
		"",
		{"double_spawn": true}
	))


static func _relocate_player(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent]
) -> void:
	if state.pending_lich_move != null:
		return
	var dest: Vector2i = find_safe_teleport_cell(state)
	if dest == state.player_pos:
		return
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL,
		state.player_pos,
		dest,
		Vector2i.ZERO,
		[state.player_pos, dest]
	)
	mv.params = {"relocate_player": true}
	mv.countdown = 1
	state.pending_lich_move = mv
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.LICH_TELEGRAPHED,
		state.player_pos,
		dest,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL,
		"",
		{"relocate_player": true}
	))
