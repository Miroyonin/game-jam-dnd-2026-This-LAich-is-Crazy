class_name CBForestBuilder
extends RefCounted

## Deterministic BFS utilities, open wall-less scalable sliding arena N, distant void goals, and 5x5 Lich Field.

const DISTANT_DIRS: Array[Vector2i] = [
	Vector2i(1, 0),   # East
	Vector2i(-1, 0),  # West
	Vector2i(1, -1),  # North-East
	Vector2i(-1, -1), # North-West
]


static func bfs_distances(grid: Dictionary, start: Vector2i) -> Dictionary:
	var dists: Dictionary = {}
	if not grid.has(start):
		return dists
	if not CBWorldState.is_passable_tile(int(grid[start])):
		return dists

	var queue: Array[Vector2i] = [start]
	dists[start] = 0
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var cur_d: int = int(dists[cur])
		for d: Vector2i in CBTypes.DIRS:
			var nxt: Vector2i = cur + d
			if dists.has(nxt) or not grid.has(nxt):
				continue
			if not CBWorldState.is_passable_tile(int(grid[nxt])):
				continue
			dists[nxt] = cur_d + 1
			queue.append(nxt)
	return dists


static func bfs_shortest_path(grid: Dictionary, start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	if not grid.has(start) or not grid.has(goal):
		return empty
	if not CBWorldState.is_passable_tile(int(grid[start])) or not CBWorldState.is_passable_tile(int(grid[goal])):
		return empty
	if start == goal:
		var single: Array[Vector2i] = [start]
		return single

	var parents: Dictionary = {}
	var queue: Array[Vector2i] = [start]
	parents[start] = start
	var head: int = 0
	var found: bool = false
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		if cur == goal:
			found = true
			break
		for d: Vector2i in CBTypes.DIRS:
			var nxt: Vector2i = cur + d
			if parents.has(nxt) or not grid.has(nxt):
				continue
			if not CBWorldState.is_passable_tile(int(grid[nxt])):
				continue
			parents[nxt] = cur
			queue.append(nxt)

	if not found:
		return empty

	var rev: Array[Vector2i] = []
	var trace: Vector2i = goal
	while trace != start:
		rev.append(trace)
		trace = parents[trace] as Vector2i
	rev.append(start)
	rev.reverse()
	return rev


static func _coord_hash(x: int, y: int, seed_val: int) -> float:
	var s: int = seed_val & 0x7fffffff
	var h: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65535.0


static func is_cell_in_organic_window(
	cell: Vector2i,
	center: Vector2i,
	radius: int,
	shape_seed: int
) -> bool:
	var dx: float = float(cell.x - center.x)
	var dy: float = float(cell.y - center.y)
	var dist: float = sqrt(dx * dx + dy * dy)
	# Solid inner core guarantees deadzone=1 player and immediate surroundings never crumble
	if dist <= float(radius) - 0.55:
		return true
	# Never exceed square bounding box radius (keeps corners carved & distant goals outside grid)
	if absi(cell.x - center.x) > radius or absi(cell.y - center.y) > radius:
		return false
	var coarse: float = _coord_hash(int(floor(float(cell.x) * 0.5)), int(floor(float(cell.y) * 0.5)), shape_seed) * 2.0 - 1.0
	var fine: float = _coord_hash(cell.x, cell.y, shape_seed + 997) * 2.0 - 1.0
	var jitter: float = coarse * 0.36 + fine * 0.24
	var effective_radius: float = float(radius) + 0.22 + jitter
	return dist <= effective_radius


static func _prune_disconnected_grid_cells(state: CBWorldState) -> Array[Vector2i]:
	var pruned: Array[Vector2i] = []
	var root: Vector2i = state.player_pos if state.grid.has(state.player_pos) else state.window_center
	if not state.grid.has(root):
		return pruned
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = [root]
	visited[root] = true
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d: Vector2i in CBTypes.DIRS:
			var nxt: Vector2i = cur + d
			if visited.has(nxt) or not state.grid.has(nxt):
				continue
			visited[nxt] = true
			queue.append(nxt)
	var all_keys: Array[Variant] = state.grid.keys()
	for key: Variant in all_keys:
		var cell: Vector2i = key as Vector2i
		if not visited.has(cell):
			state.grid.erase(cell)
			pruned.append(cell)
	return pruned


static func build_forest_round(state: CBWorldState, pacing: CBPacingProfile, rng_seed: int) -> void:
	state.clear_for_new_board()
	state.stage = CBTypes.Stage.ON_GAME
	state.window_radius = clampi(
		pacing.base_window_radius + maxi(0, state.round_index - 1) + state.rules.window_radius_delta,
		2,
		pacing.max_window_radius + maxi(0, state.rules.window_radius_delta)
	)
	state.window_center = Vector2i.ZERO
	state.window_shape_seed = rng_seed + state.round_index * 7919 + 137
	state.player_pos = Vector2i.ZERO
	state.prev_player_pos = Vector2i.ZERO

	var radius: int = state.window_radius
	for y: int in range(-radius, radius + 1):
		for x: int in range(-radius, radius + 1):
			var p := Vector2i(x, y)
			if p == state.player_pos or is_cell_in_organic_window(p, state.window_center, radius, state.window_shape_seed):
				state.set_tile(p, int(CBTypes.TileType.FLOOR))

	_prune_disconnected_grid_cells(state)

	var candidates: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var cp: Vector2i = key as Vector2i
		if cp != state.player_pos:
			candidates.append(cp)

	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var total_cells: int = state.grid.size()
	var density: float = clampf(
		0.24 + state.rules.obstacle_density_delta + state.rules.obstacle_density_bonus,
		0.16,
		0.34
	)
	var target_trees: int = int(round(float(total_cells) * density))
	var placed_trees: int = 0

	for p: Vector2i in candidates:
		if placed_trees >= target_trees:
			break
		state.set_tile(p, int(CBTypes.TileType.TREE))
		var exit_count: int = 0
		for d: Vector2i in CBTypes.DIRS:
			if state.is_walkable(state.player_pos + d):
				exit_count += 1
		var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
		var expected_floors: int = total_cells - (placed_trees + 1)
		if exit_count >= 2 and dists.size() == expected_floors:
			placed_trees += 1
		else:
			state.set_tile(p, int(CBTypes.TileType.FLOOR))

	_carve_pre_holes(state, rng_seed)
	_spawn_generation_traps(state, rng_seed)
	state.recompute_bounds()
	state.beacons_claimed = 0
	state.beacons_required = maxi(1, pacing.beacons_per_round + state.rules.beacons_per_round_delta)
	state.enemies_spawned_in_round = 0
	state.lich_cooldown = 1

	spawn_distant_goal(state, pacing, CBTypes.TileType.FOREST_BEACON, rng_seed + 17)


static func _is_hole_protected(state: CBWorldState, cell: Vector2i) -> bool:
	if cell == state.player_pos:
		return true
	if CBTypes.manhattan(cell, state.player_pos) <= 1:
		return true
	if state.has_active_goal and cell == state.active_goal_pos:
		return true
	if CBLichAbilities.is_goal_tile(state.get_tile(cell)):
		return true
	if (
		state.pending_lich_move != null
		and state.pending_lich_move.countdown > 1
		and state.pending_lich_move.target_a == cell
	):
		return true
	return false


static func _holes_keep_connectivity(state: CBWorldState) -> bool:
	var total_passable: int = count_passable_cells(state.grid)
	var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
	if dists.size() < total_passable:
		return false
	if state.has_active_goal and state.grid.has(state.active_goal_pos):
		if (
			CBWorldState.is_passable_tile(int(state.grid[state.active_goal_pos]))
			and not dists.has(state.active_goal_pos)
		):
			return false
	return true


static func _carve_pre_holes(state: CBWorldState, rng_seed: int) -> void:
	if state.rules.pre_holes_ratio <= 0.0:
		return

	var candidates: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if int(state.grid[cell]) != int(CBTypes.TileType.FLOOR):
			continue
		if _is_hole_protected(state, cell):
			continue
		candidates.append(cell)
	if candidates.is_empty():
		return

	var target_holes: int = int(floor(float(candidates.size()) * state.rules.pre_holes_ratio))
	if target_holes <= 0:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed + state.round_index * 3571 + 911
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var holes_made: int = 0
	for cell: Vector2i in candidates:
		if holes_made >= target_holes:
			break
		if _is_hole_protected(state, cell):
			continue
		state.grid.erase(cell)
		if _holes_keep_connectivity(state):
			holes_made += 1
			state.permanent_holes[cell] = true
		else:
			state.set_tile(cell, int(CBTypes.TileType.FLOOR))


static func _spawn_generation_traps(state: CBWorldState, rng_seed: int) -> void:
	if not state.rules.spawn_traps_on_gen:
		return

	var candidates: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if int(state.grid[cell]) != int(CBTypes.TileType.FLOOR):
			continue
		if _is_hole_protected(state, cell):
			continue
		var walkable_neighbors: int = 0
		for d: Vector2i in CBTypes.DIRS:
			if state.is_walkable(cell + d):
				walkable_neighbors += 1
		if walkable_neighbors >= 2:
			candidates.append(cell)
	if candidates.is_empty():
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed + state.round_index * 5347 + 233
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var max_traps: int = mini(2, candidates.size())
	var traps_to_place: int = rng.randi_range(1, max_traps)
	var placed: int = 0
	for cell: Vector2i in candidates:
		if placed >= traps_to_place:
			break
		if _is_hole_protected(state, cell):
			continue
		if state.get_tile(cell) != int(CBTypes.TileType.FLOOR):
			continue
		state.set_tile(cell, int(CBTypes.TileType.SPIKE_TRAP))
		placed += 1


static func spawn_distant_goal(
	state: CBWorldState,
	pacing: CBPacingProfile,
	goal_tile: CBTypes.TileType,
	tie_seed: int = 0
) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = tie_seed + state.turn_index * 37 + state.beacons_claimed * 131

	var choices: Array[int] = []
	for idx: int in range(DISTANT_DIRS.size()):
		if idx != state.last_goal_dir_index:
			choices.append(idx)
	var chosen_idx: int = choices[rng.randi_range(0, choices.size() - 1)]
	var dir_vec: Vector2i = DISTANT_DIRS[chosen_idx]

	var radius: int = state.window_radius
	var eff_margin: int = maxi(1, pacing.distant_goal_margin + state.rules.beacon_margin_delta)
	var base_span_x: int = radius + eff_margin
	var span_x: int = base_span_x
	var offset_y: int = 0
	if dir_vec.y < 0:
		offset_y = -maxi(1, radius - 1)
	else:
		offset_y = rng.randi_range(-1, 1)
	if goal_tile == CBTypes.TileType.FOREST_BEACON:
		span_x = maxi(3, int(round(float(base_span_x) * state.rules.beacon_distance_mult)))
		while span_x < base_span_x + 2:
			var probe := Vector2i(
				state.window_center.x + dir_vec.x * span_x,
				state.window_center.y + offset_y
			)
			if not state.grid.has(probe):
				break
			if int(state.grid[probe]) != int(CBTypes.TileType.TREE):
				break
			var linked: bool = false
			for d: Vector2i in CBTypes.DIRS:
				if state.is_walkable(probe + d):
					linked = true
					break
			if linked:
				break
			span_x += 1

	var goal_pos := Vector2i(
		state.window_center.x + dir_vec.x * span_x,
		state.window_center.y + offset_y
	)
	if goal_tile == CBTypes.TileType.FOREST_BEACON and state.grid.has(goal_pos):
		state.set_tile(goal_pos, int(CBTypes.TileType.FOREST_BEACON))

	state.active_goal_pos = goal_pos
	state.active_goal_tile_type = goal_tile
	state.has_active_goal = true
	state.last_goal_dir_index = chosen_idx
	state.best_goal_bfs_dist = compute_goal_distance(state)
	return goal_pos


static func place_portal_near_frontier(state: CBWorldState, goal_tile: CBTypes.TileType) -> Vector2i:
	var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
	var chosen: Vector2i = state.player_pos
	var best_dist: int = -1
	for key: Variant in dists.keys():
		var cell: Vector2i = key as Vector2i
		if cell == state.player_pos:
			continue
		if state.get_tile(cell) != int(CBTypes.TileType.FLOOR):
			continue
		if state.get_enemy_at(cell) != null:
			continue
		var d: int = int(dists[cell])
		if d > best_dist:
			best_dist = d
			chosen = cell
	state.set_tile(chosen, int(goal_tile))
	state.active_goal_pos = chosen
	state.active_goal_tile_type = goal_tile
	state.has_active_goal = true
	state.best_goal_bfs_dist = compute_goal_distance(state)
	return chosen


static func sync_window_around_center(
	state: CBWorldState,
	_pacing: CBPacingProfile,
	rng_seed: int
) -> Dictionary:
	var cx: int = state.window_center.x
	var cy: int = state.window_center.y
	var radius: int = state.window_radius
	var shape_seed: int = state.window_shape_seed

	var torn_keys: Array[Variant] = state.torn_cells.keys()
	for tkey: Variant in torn_keys:
		var tcell: Vector2i = tkey as Vector2i
		if not is_cell_in_organic_window(tcell, state.window_center, radius, shape_seed):
			state.torn_cells.erase(tcell)

	if state.chasm_active:
		var remaining_chasm_torn: int = 0
		for tc: Vector2i in state.chasm_torn_cells:
			if state.torn_cells.has(tc):
				remaining_chasm_torn += 1
		if remaining_chasm_torn < 2:
			state.clear_chasm()

	var crumbled: Array[Vector2i] = []
	var crumbled_set: Dictionary = {}
	var existing_keys: Array[Variant] = state.grid.keys()
	for key: Variant in existing_keys:
		var cell: Vector2i = key as Vector2i
		var protect_channel: bool = (state.pending_lich_move != null and state.pending_lich_move.countdown > 1 and state.pending_lich_move.target_a == cell)
		if cell != state.player_pos and not protect_channel and not is_cell_in_organic_window(cell, state.window_center, radius, shape_seed):
			crumbled.append(cell)
			crumbled_set[cell] = true
			state.grid.erase(cell)

	var grown: Array[Vector2i] = []
	var grown_set: Dictionary = {}
	for y: int in range(cy - radius, cy + radius + 1):
		for x: int in range(cx - radius, cx + radius + 1):
			var p := Vector2i(x, y)
			if state.has_active_goal and p == state.active_goal_pos and state.torn_cells.has(p):
				state.torn_cells.erase(p)
			if state.has_active_goal and p == state.active_goal_pos and state.permanent_holes.has(p):
				state.permanent_holes.erase(p)
			if not state.grid.has(p) and not state.torn_cells.has(p) and not state.permanent_holes.has(p) and is_cell_in_organic_window(p, state.window_center, radius, shape_seed):
				var tile_val: int = int(CBTypes.TileType.FLOOR)
				if state.has_active_goal and p == state.active_goal_pos:
					tile_val = int(state.active_goal_tile_type)
				state.set_tile(p, tile_val)
				grown.append(p)
				grown_set[p] = true

	var pruned: Array[Vector2i] = _prune_disconnected_grid_cells(state)
	for pc: Vector2i in pruned:
		if grown_set.has(pc):
			grown_set.erase(pc)
			var g_idx: int = grown.find(pc)
			if g_idx != -1:
				grown.remove_at(g_idx)
		else:
			crumbled.append(pc)
			crumbled_set[pc] = true

	for c_del: Vector2i in crumbled:
		state.primed_blasts.erase(c_del)
	for pc_del: Vector2i in pruned:
		state.primed_blasts.erase(pc_del)

	var fell_enemies: Array[CBTypes.EnemyState] = []
	var snapshot: Array[CBTypes.EnemyState] = state.enemies.duplicate()
	for enemy: CBTypes.EnemyState in snapshot:
		if not state.grid.has(enemy.pos):
			state.remove_enemy(enemy)
			fell_enemies.append(enemy)

	_crumble_isolated_edge_pockets(state, crumbled, crumbled_set, grown, grown_set)
	_restore_permanent_holes_for_connectivity(state)
	var repaired_trees: Array[Vector2i] = _repair_connectivity_after_crumble(state)
	_seed_trees_on_grown_cells(state, grown, rng_seed)
	_carve_pre_holes_on_grown(state, grown, rng_seed)
	# v1.12.0: rare Incubator growth on freshly grown floor cells ("Bone Cradle" contract)
	if state.rules.incubator_gen_chance > 0.0 and state.incubators.size() < 2 and not grown.is_empty():
		var inc_candidates: Array[Vector2i] = []
		var inc_max_dist: int = maxi(2, state.window_radius - 1)
		for inc_cell: Vector2i in grown:
			if not state.grid.has(inc_cell):
				continue
			if state.get_tile(inc_cell) != int(CBTypes.TileType.FLOOR):
				continue
			if state.has_active_goal and inc_cell == state.active_goal_pos:
				continue
			if CBLichAbilities.is_goal_tile(state.get_tile(inc_cell)):
				continue
			var inc_dist: int = CBTypes.manhattan(inc_cell, state.player_pos)
			if inc_dist < 2 or inc_dist > inc_max_dist:
				continue
			inc_candidates.append(inc_cell)
		if not inc_candidates.is_empty():
			var inc_rng := RandomNumberGenerator.new()
			inc_rng.seed = rng_seed + state.round_index * 7919 + 421
			if inc_rng.randf() < state.rules.incubator_gen_chance:
				var chosen_inc: Vector2i = inc_candidates[inc_rng.randi_range(0, inc_candidates.size() - 1)]
				var inc_events: Array[CBTypes.TurnEvent] = []
				CBJamHazards.spawn_incubator(state, chosen_inc, inc_events)
	_restore_permanent_holes_for_connectivity(state)
	_prune_unreachable_cells_for_connectivity(state)
	if state.pending_lich_move != null:
		if not CBLichAbilities.resync_pending_move_for_grid(state, state.pending_lich_move, crumbled_set):
			state.pending_lich_move = null
	_refresh_pending_push_preview(state)
	state.recompute_bounds()

	return {
		"crumbled": crumbled,
		"grown": grown,
		"fell_enemies": fell_enemies,
		"repaired_trees": repaired_trees,
	}


static func _crumble_isolated_edge_pockets(
	state: CBWorldState,
	crumbled: Array[Vector2i],
	crumbled_set: Dictionary,
	grown: Array[Vector2i],
	grown_set: Dictionary
) -> void:
	var total_passable: int = count_passable_cells(state.grid)
	var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
	if dists.size() >= total_passable:
		return

	var unreach_set: Dictionary = {}
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if CBWorldState.is_passable_tile(int(state.grid[cell])) and not dists.has(cell):
			unreach_set[cell] = true
	if unreach_set.is_empty():
		return

	var visited_u: Dictionary = {}
	var pockets: Array[Array] = []
	for u_key: Variant in unreach_set.keys():
		var start_u: Vector2i = u_key as Vector2i
		if visited_u.has(start_u):
			continue
		var pocket: Array[Vector2i] = []
		var q: Array[Vector2i] = [start_u]
		visited_u[start_u] = true
		var head: int = 0
		while head < q.size():
			var cur: Vector2i = q[head]
			head += 1
			pocket.append(cur)
			for d: Vector2i in CBTypes.DIRS:
				var nxt: Vector2i = cur + d
				if unreach_set.has(nxt) and not visited_u.has(nxt):
					visited_u[nxt] = true
					q.append(nxt)
		pockets.append(pocket)

	var removed_any: bool = false
	for pocket: Array in pockets:
		if pocket.size() > 3 or (state.grid.size() - pocket.size()) < 16:
			continue
		var protected: bool = false
		for c_v: Variant in pocket:
			var c: Vector2i = c_v as Vector2i
			if (
				c == state.player_pos
				or (state.has_active_goal and c == state.active_goal_pos)
				or CBLichAbilities.is_goal_tile(state.get_tile(c))
				or state.get_enemy_at(c) != null
			):
				protected = true
				break
		if protected:
			continue
		for c_v2: Variant in pocket:
			var c2: Vector2i = c_v2 as Vector2i
			state.grid.erase(c2)
			state.primed_blasts.erase(c2)
			if grown_set.has(c2):
				grown_set.erase(c2)
				var g_idx: int = grown.find(c2)
				if g_idx != -1:
					grown.remove_at(g_idx)
			elif not crumbled_set.has(c2):
				crumbled.append(c2)
				crumbled_set[c2] = true
			removed_any = true

	if removed_any:
		var pruned_p: Array[Vector2i] = _prune_disconnected_grid_cells(state)
		for pc: Vector2i in pruned_p:
			state.primed_blasts.erase(pc)
			if grown_set.has(pc):
				grown_set.erase(pc)
				var gi: int = grown.find(pc)
				if gi != -1:
					grown.remove_at(gi)
			elif not crumbled_set.has(pc):
				crumbled.append(pc)
				crumbled_set[pc] = true


static func _pick_best_repair_tree(state: CBWorldState, candidates: Array[Vector2i]) -> Vector2i:
	var best_cell: Vector2i = candidates[0]
	var best_score: float = -1e9
	for c: Vector2i in candidates:
		var is_recent_lich: bool = (
			(state.has_last_push and c == state.last_push_dest)
			or (state.has_last_swap and (c == state.last_swap_a or c == state.last_swap_b))
		)
		var dist_from_center: float = Vector2(c - state.window_center).length()
		var score: float = dist_from_center - (1000.0 if is_recent_lich else 0.0)
		if score > best_score:
			best_score = score
			best_cell = c
	return best_cell


static func _repair_connectivity_after_crumble(state: CBWorldState) -> Array[Vector2i]:
	var repaired_trees: Array[Vector2i] = []
	var guard: int = 0
	while guard < 32:
		guard += 1
		var total_passable: int = count_passable_cells(state.grid)
		var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
		var player_exits: int = 0
		for d_exit: Vector2i in CBTypes.DIRS:
			if state.is_walkable(state.player_pos + d_exit):
				player_exits += 1
		if dists.size() >= total_passable and player_exits >= 1:
			return repaired_trees

		var repaired: bool = false
		if player_exits == 0:
			var adj_trees: Array[Vector2i] = []
			for d_p: Vector2i in CBTypes.DIRS:
				var p_n: Vector2i = state.player_pos + d_p
				if state.grid.has(p_n) and int(state.grid[p_n]) == int(CBTypes.TileType.TREE):
					adj_trees.append(p_n)
			if not adj_trees.is_empty():
				var chosen_p: Vector2i = _pick_best_repair_tree(state, adj_trees)
				state.set_tile(chosen_p, int(CBTypes.TileType.FLOOR))
				repaired_trees.append(chosen_p)
				repaired = true

		if not repaired:
			var bridge_trees: Array[Vector2i] = []
			for key: Variant in state.grid.keys():
				var cell: Vector2i = key as Vector2i
				if int(state.grid[cell]) != int(CBTypes.TileType.TREE):
					continue
				var touches_main: bool = false
				var touches_other: bool = false
				for d: Vector2i in CBTypes.DIRS:
					var n: Vector2i = cell + d
					if not state.grid.has(n):
						continue
					if not CBWorldState.is_passable_tile(int(state.grid[n])):
						continue
					if dists.has(n):
						touches_main = true
					else:
						touches_other = true
				if touches_main and touches_other:
					bridge_trees.append(cell)
			if not bridge_trees.is_empty():
				var chosen_b: Vector2i = _pick_best_repair_tree(state, bridge_trees)
				state.set_tile(chosen_b, int(CBTypes.TileType.FLOOR))
				repaired_trees.append(chosen_b)
				repaired = true

		if not repaired and not state.torn_cells.is_empty():
			var heal_cell := Vector2i.ZERO
			var found_heal: bool = false
			for tkey: Variant in state.torn_cells.keys():
				var tc: Vector2i = tkey as Vector2i
				if player_exits == 0 and CBTypes.manhattan(tc, state.player_pos) == 1:
					heal_cell = tc
					found_heal = true
					break
				var tc_main: bool = false
				var tc_other: bool = false
				for td: Vector2i in CBTypes.DIRS:
					var tn: Vector2i = tc + td
					if state.grid.has(tn) and CBWorldState.is_passable_tile(int(state.grid[tn])):
						if dists.has(tn):
							tc_main = true
						else:
							tc_other = true
				if tc_main and tc_other:
					heal_cell = tc
					found_heal = true
					break
			if not found_heal:
				for tkey2: Variant in state.torn_cells.keys():
					var tc2: Vector2i = tkey2 as Vector2i
					for td2: Vector2i in CBTypes.DIRS:
						if state.grid.has(tc2 + td2) and CBWorldState.is_passable_tile(int(state.grid[tc2 + td2])):
							heal_cell = tc2
							found_heal = true
							break
					if found_heal:
						break
			if found_heal:
				state.set_tile(heal_cell, int(CBTypes.TileType.FLOOR))
				state.torn_cells.erase(heal_cell)
				repaired = true

		if not repaired:
			var disconnected_adj_trees: Array[Vector2i] = []
			for key: Variant in state.grid.keys():
				var cell: Vector2i = key as Vector2i
				if int(state.grid[cell]) != int(CBTypes.TileType.TREE):
					continue
				var touches_disc_or_locked: bool = false
				for d_fb: Vector2i in CBTypes.DIRS:
					var n_fb: Vector2i = cell + d_fb
					if not state.grid.has(n_fb):
						continue
					if not CBWorldState.is_passable_tile(int(state.grid[n_fb])):
						continue
					if not dists.has(n_fb) or (player_exits == 0 and n_fb == state.player_pos):
						touches_disc_or_locked = true
						break
				if touches_disc_or_locked:
					disconnected_adj_trees.append(cell)
			if not disconnected_adj_trees.is_empty():
				var chosen_fb: Vector2i = _pick_best_repair_tree(state, disconnected_adj_trees)
				state.set_tile(chosen_fb, int(CBTypes.TileType.FLOOR))
				repaired_trees.append(chosen_fb)
				repaired = true
		if not repaired:
			return repaired_trees
	return repaired_trees


static func _restore_permanent_holes_for_connectivity(state: CBWorldState) -> void:
	var total_passable: int = count_passable_cells(state.grid)
	var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
	if dists.size() >= total_passable:
		return

	var candidates: Array[Vector2i] = []
	for key: Variant in state.permanent_holes.keys():
		var cell: Vector2i = key as Vector2i
		if state.grid.has(cell):
			continue
		if not is_cell_in_organic_window(cell, state.window_center, state.window_radius, state.window_shape_seed):
			continue
		candidates.append(cell)
	if candidates.is_empty():
		return

	var restored_any: bool = false
	while not candidates.is_empty():
		total_passable = count_passable_cells(state.grid)
		dists = bfs_distances(state.grid, state.player_pos)
		if dists.size() >= total_passable:
			break
		var bridge_cells: Array[Vector2i] = []
		for cell: Vector2i in candidates:
			var touches_reachable: bool = false
			var touches_unreachable: bool = false
			for d: Vector2i in CBTypes.DIRS:
				var n: Vector2i = cell + d
				if not state.grid.has(n):
					continue
				if not CBWorldState.is_passable_tile(int(state.grid[n])):
					continue
				if dists.has(n):
					touches_reachable = true
				else:
					touches_unreachable = true
			if touches_reachable and touches_unreachable:
				bridge_cells.append(cell)
		if bridge_cells.is_empty():
			break
		for cell: Vector2i in bridge_cells:
			state.set_tile(cell, int(CBTypes.TileType.FLOOR))
			state.permanent_holes.erase(cell)
			candidates.erase(cell)
			restored_any = true

	total_passable = count_passable_cells(state.grid)
	dists = bfs_distances(state.grid, state.player_pos)
	if dists.size() < total_passable:
		for cell: Vector2i in candidates:
			state.set_tile(cell, int(CBTypes.TileType.FLOOR))
			state.permanent_holes.erase(cell)
			restored_any = true

	if restored_any:
		state.recompute_bounds()


static func _prune_unreachable_cells_for_connectivity(state: CBWorldState) -> void:
	var total_passable: int = count_passable_cells(state.grid)
	var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
	if dists.size() >= total_passable:
		return

	var unreachable: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if not CBWorldState.is_passable_tile(int(state.grid[cell])):
			continue
		if dists.has(cell):
			continue
		unreachable.append(cell)
	if unreachable.is_empty():
		return

	for cell: Vector2i in unreachable:
		state.grid.erase(cell)
		state.primed_blasts.erase(cell)
		state.torn_cells.erase(cell)
		state.permanent_holes.erase(cell)

	var remaining_enemies: Array[CBTypes.EnemyState] = []
	for enemy: CBTypes.EnemyState in state.enemies:
		if enemy != null and enemy.hp > 0 and state.grid.has(enemy.pos):
			remaining_enemies.append(enemy)
	state.enemies = remaining_enemies
	state.recompute_bounds()


static func _seed_trees_on_grown_cells(
	state: CBWorldState,
	grown: Array[Vector2i],
	rng_seed: int
) -> void:
	if grown.is_empty():
		return

	var protected: Dictionary = {}
	protected[state.player_pos] = true
	if state.has_active_goal:
		protected[state.active_goal_pos] = true
	for enemy: CBTypes.EnemyState in state.enemies:
		protected[enemy.pos] = true
	if state.pending_lich_move != null:
		protected[state.pending_lich_move.target_a] = true
		protected[state.pending_lich_move.target_b] = true
		for pc: Vector2i in state.pending_lich_move.preview_cells:
			protected[pc] = true

	var candidates: Array[Vector2i] = []
	for p: Vector2i in grown:
		if protected.has(p):
			continue
		if state.get_tile(p) == int(CBTypes.TileType.FLOOR):
			candidates.append(p)

	if candidates.is_empty():
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var grown_density: float = clampf(
		0.24 + state.rules.obstacle_density_delta + state.rules.obstacle_density_bonus,
		0.16,
		0.34
	)
	var target_new_trees: int = int(round(float(grown.size()) * grown_density))
	if grown.size() >= 6 and target_new_trees < 1:
		target_new_trees = 1

	var placed: int = 0
	var total_passable: int = count_passable_cells(state.grid)
	for p: Vector2i in candidates:
		if placed >= target_new_trees:
			break
		state.set_tile(p, int(CBTypes.TileType.TREE))
		var exit_count: int = 0
		for d: Vector2i in CBTypes.DIRS:
			if state.is_walkable(state.player_pos + d):
				exit_count += 1
		var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
		if exit_count >= 2 and dists.size() == (total_passable - 1):
			placed += 1
			total_passable -= 1
		else:
			state.set_tile(p, int(CBTypes.TileType.FLOOR))


static func _carve_pre_holes_on_grown(
	state: CBWorldState,
	grown: Array[Vector2i],
	rng_seed: int
) -> void:
	if state.rules.pre_holes_ratio <= 0.0 or grown.is_empty():
		return

	var candidates: Array[Vector2i] = []
	for cell: Vector2i in grown:
		if not state.grid.has(cell):
			continue
		if int(state.grid[cell]) != int(CBTypes.TileType.FLOOR):
			continue
		if _is_hole_protected(state, cell):
			continue
		candidates.append(cell)
	if candidates.is_empty():
		return

	var target_holes: int = int(floor(float(grown.size()) * state.rules.pre_holes_ratio))
	if target_holes <= 0:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed + state.round_index * 3571 + 911
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var holes_made: int = 0
	for cell: Vector2i in candidates:
		if holes_made >= target_holes:
			break
		if not state.grid.has(cell):
			continue
		if int(state.grid[cell]) != int(CBTypes.TileType.FLOOR):
			continue
		if _is_hole_protected(state, cell):
			continue
		state.grid.erase(cell)
		if _holes_keep_connectivity(state):
			holes_made += 1
			state.permanent_holes[cell] = true
			var g_idx: int = grown.find(cell)
			if g_idx != -1:
				grown.remove_at(g_idx)
		else:
			state.set_tile(cell, int(CBTypes.TileType.FLOOR))


static func _refresh_pending_push_preview(state: CBWorldState) -> void:
	if state.pending_lich_move == null:
		return
	var mv: CBTypes.PendingLichMove = state.pending_lich_move
	if mv.move != CBTypes.LichMove.PUSH_TREE:
		return
	if state.get_tile(mv.target_a) != int(CBTypes.TileType.TREE):
		state.pending_lich_move = null
		return
	var preview: Array[Vector2i] = []
	var cur: Vector2i = mv.target_a
	var will_fall: bool = false
	for _i: int in range(4):
		var nxt: Vector2i = cur + mv.dir
		if not state.grid.has(nxt):
			will_fall = true
			break
		var t_nxt: int = int(state.grid[nxt])
		if t_nxt != int(CBTypes.TileType.FLOOR) and t_nxt != int(CBTypes.TileType.SPIKE_TRAP) and t_nxt != int(CBTypes.TileType.BLAST_TRAP):
			break
		cur = nxt
		preview.append(cur)
	mv.target_b = cur
	mv.preview_cells = preview
	mv.will_fall_off_edge = will_fall


static func count_passable_cells(grid: Dictionary) -> int:
	var count: int = 0
	for key: Variant in grid.keys():
		if CBWorldState.is_passable_tile(int(grid[key])):
			count += 1
	return count


static func compute_goal_distance(state: CBWorldState) -> int:
	if not state.has_active_goal:
		return 0
	if state.grid.has(state.active_goal_pos):
		var path: Array[Vector2i] = bfs_shortest_path(state.grid, state.player_pos, state.active_goal_pos)
		return (path.size() - 1) if not path.is_empty() else 999

	var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
	if dists.is_empty():
		return 999
	var best: int = 999999
	for key: Variant in dists.keys():
		var cell: Vector2i = key as Vector2i
		var score: int = int(dists[cell]) + CBTypes.manhattan(cell, state.active_goal_pos)
		if score < best:
			best = score
	return best


static func find_frontier_cell(state: CBWorldState) -> Vector2i:
	if state.grid.has(state.active_goal_pos):
		return state.active_goal_pos
	var dists: Dictionary = bfs_distances(state.grid, state.player_pos)
	var best_cell: Vector2i = state.player_pos
	var best_score: int = 999999
	for key: Variant in dists.keys():
		var cell: Vector2i = key as Vector2i
		if cell == state.player_pos:
			continue
		var manh: int = CBTypes.manhattan(cell, state.active_goal_pos)
		var score: int = manh * 100 + int(dists[cell])
		if score < best_score:
			best_score = score
			best_cell = cell
	return best_cell


static func build_intermission_field(state: CBWorldState) -> void:
	state.clear_for_new_board()
	state.stage = CBTypes.Stage.INTERMISSION_FIELD
	state.player_hp = state.player_max_hp

	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))

	state.set_tile(Vector2i(0, -2), int(CBTypes.TileType.NEXT_ROUND_PORTAL))
	state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.SPARRING_RUNE))
	state.set_tile(Vector2i(-2, -1), int(CBTypes.TileType.FUTURE_PEDESTAL_SLOT))
	state.set_tile(Vector2i(2, -1), int(CBTypes.TileType.FUTURE_PEDESTAL_SLOT))

	state.player_pos = Vector2i(0, 1)
	state.prev_player_pos = Vector2i(0, 1)
	state.active_goal_pos = Vector2i(0, -2)
	state.active_goal_tile_type = CBTypes.TileType.NEXT_ROUND_PORTAL
	state.has_active_goal = true
	state.recompute_bounds()
