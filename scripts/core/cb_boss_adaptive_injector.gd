class_name CBBossAdaptiveInjector
extends RefCounted

## Reactive layer that sprinkles fair adaptive Lich attacks on top of boss patterns.

const ADAPTIVE_CD_KEY: String = "adaptive_cd"
const RELOCATE_CD_KEY: String = "relocate_cd"


static func try_inject(
	state: CBWorldState,
	phase_def: Dictionary,
	events: Array[CBTypes.TurnEvent],
	turn_had_morph: bool = false
) -> bool:
	if state == null:
		return false
	var adaptive: Dictionary = phase_def.get("adaptive", {}) as Dictionary
	if not bool(adaptive.get("enabled", false)):
		return false
	if state.boss_avatar_spawned:
		return false
	var runtime: Dictionary = state.boss_playlist_runtime
	if int(runtime.get(ADAPTIVE_CD_KEY, 0)) > 0:
		return false
	var max_tel: int = maxi(1, int(adaptive.get("max_concurrent_telegraphs", 2)))
	if state.boss_active_telegraphs.size() >= max_tel:
		return false
	if turn_had_morph:
		return false
	var raw_pool: Array = adaptive.get("pool", []) as Array
	if raw_pool.is_empty():
		return false
	var pool: Array = _ordered_pool(state, raw_pool)
	for key_v: Variant in pool:
		var key: String = String(key_v)
		if key == "RELOCATE_PLAYER" and int(runtime.get(RELOCATE_CD_KEY, 0)) > 0:
			continue
		var cand: CBTypes.PendingLichMove = _build_candidate(state, key)
		if cand == null:
			continue
		if count_safe_exits_with_boss_telegraphs(state, cand) < 1:
			continue
		state.boss_active_telegraphs.append(cand)
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.LICH_TELEGRAPHED,
			cand.target_a,
			cand.target_b,
			cand.dir,
			-1,
			CBTypes.CauseId.CAUSE_BOSS_PHASE,
			"",
			{"adaptive": key}
		))
		runtime[ADAPTIVE_CD_KEY] = maxi(1, int(adaptive.get("cooldown_turns", 3)))
		if key == "RELOCATE_PLAYER":
			runtime[RELOCATE_CD_KEY] = 5
		state.boss_playlist_runtime = runtime
		return true
	return false


static func count_safe_exits_with_boss_telegraphs(
	state: CBWorldState,
	cand: CBTypes.PendingLichMove
) -> int:
	if state == null:
		return 0
	var danger: Dictionary = {}
	for enemy: CBTypes.EnemyState in state.enemies:
		if enemy == null or enemy.hp <= 0:
			continue
		if enemy.hp > 1:
			danger[enemy.pos] = true
		if enemy.has_telegraph:
			for cell: Vector2i in enemy.telegraph_cells:
				danger[cell] = true
			if enemy.telegraph_cells.is_empty():
				danger[enemy.telegraph_target] = true
	for existing: CBTypes.PendingLichMove in state.boss_active_telegraphs:
		if existing == null:
			continue
		if existing.countdown == 1 or (cand != null and existing.countdown == cand.countdown):
			for cell: Vector2i in existing.preview_cells:
				danger[cell] = true
	if cand != null:
		for cell: Vector2i in cand.preview_cells:
			danger[cell] = true
	var safe: int = 0
	for d: Vector2i in CBTypes.DIRS:
		var nb: Vector2i = state.player_pos + d
		if not state.grid.has(nb):
			continue
		if not state.is_walkable(nb):
			continue
		if state.get_tile(nb) == int(CBTypes.TileType.SPIKE_TRAP):
			continue
		var blocker: CBTypes.EnemyState = state.get_enemy_at(nb)
		if blocker != null and blocker.hp > 1:
			continue
		if danger.has(nb):
			continue
		safe += 1
	return safe


static func _ordered_pool(state: CBWorldState, raw_pool: Array) -> Array:
	var pool: Array = []
	var camp_turns: int = maxi(state.turns_since_progress, 0)
	var anti_camp_first: bool = camp_turns >= 2
	if anti_camp_first and raw_pool.has("ANTI_CAMP_BARRAGE"):
		pool.append("ANTI_CAMP_BARRAGE")
	for key_v: Variant in raw_pool:
		var key: String = String(key_v)
		if pool.has(key):
			continue
		pool.append(key)
	return pool


static func _build_candidate(state: CBWorldState, key: String) -> CBTypes.PendingLichMove:
	match key:
		"LOCK_PLAYER_SLAM_1X1":
			return _make_slam(state, state.player_pos, [state.player_pos], 1, 0.18)
		"LOCK_PLAYER_SLAM_3X3":
			return _make_slam(state, state.player_pos, _area_cells(state, state.player_pos, 1), 2, 0.34)
		"ANTI_CAMP_BARRAGE":
			return _build_anti_camp_barrage(state)
		"SPAWN_RICOCHET":
			return _build_ricochet(state)
		"SPAWN_INCUBATOR":
			return _build_incubator(state)
		"RELOCATE_PLAYER":
			return _build_relocate(state)
	return null


static func _make_slam(
	state: CBWorldState,
	center: Vector2i,
	cells: Array[Vector2i],
	countdown: int,
	wave_strength: float
) -> CBTypes.PendingLichMove:
	if cells.is_empty():
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.HAND_SLAM,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		center,
		center,
		Vector2i.ZERO,
		cells
	)
	mv.countdown = countdown
	mv.params = {"wave_strength": wave_strength, "adaptive": true}
	return mv


static func _area_cells(state: CBWorldState, center: Vector2i, radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dy: int in range(-radius, radius + 1):
		for dx: int in range(-radius, radius + 1):
			var cell: Vector2i = center + Vector2i(dx, dy)
			if state.is_walkable(cell):
				out.append(cell)
	return out


static func _build_anti_camp_barrage(state: CBWorldState) -> CBTypes.PendingLichMove:
	var p: Vector2i = state.player_pos
	var bounds: Dictionary = _grid_bounds(state)
	if not bool(bounds.get("found", false)):
		return null
	var min_x: int = int(bounds["min_x"])
	var max_x: int = int(bounds["max_x"])
	var min_y: int = int(bounds["min_y"])
	var max_y: int = int(bounds["max_y"])
	var candidates: Array[CBTypes.PendingLichMove] = []
	var row_left: CBTypes.PendingLichMove = _barrage_along(state, Vector2i(min_x, p.y), Vector2i(1, 0))
	var row_right: CBTypes.PendingLichMove = _barrage_along(state, Vector2i(max_x, p.y), Vector2i(-1, 0))
	var col_up: CBTypes.PendingLichMove = _barrage_along(state, Vector2i(p.x, min_y), Vector2i(0, 1))
	var col_down: CBTypes.PendingLichMove = _barrage_along(state, Vector2i(p.x, max_y), Vector2i(0, -1))
	for cand: CBTypes.PendingLichMove in [row_left, row_right, col_up, col_down]:
		if cand != null:
			candidates.append(cand)
	if candidates.is_empty():
		return null
	var best: CBTypes.PendingLichMove = candidates[0]
	var best_dist: int = CBTypes.manhattan(best.target_a, p)
	for cand: CBTypes.PendingLichMove in candidates:
		var dist: int = CBTypes.manhattan(cand.target_a, p)
		if dist < best_dist:
			best = cand
			best_dist = dist
	return best


static func _barrage_along(
	state: CBWorldState,
	from_edge: Vector2i,
	dir: Vector2i
) -> CBTypes.PendingLichMove:
	var start: Vector2i = from_edge
	var found: bool = false
	for _i: int in range(32):
		if not state.grid.has(start):
			break
		if state.is_walkable(start):
			found = true
			break
		start += dir
	if not found:
		return null
	var cells: Array[Vector2i] = []
	var cur: Vector2i = start
	for _j: int in range(32):
		if not state.grid.has(cur):
			break
		cells.append(cur)
		cur += dir
	if cells.size() < 2:
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.STONE_BARRAGE,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		start,
		cells[cells.size() - 1],
		dir,
		cells
	)
	mv.countdown = 1
	mv.params = {"max_slide": cells.size(), "adaptive": true}
	return mv


static func _grid_bounds(state: CBWorldState) -> Dictionary:
	var found: bool = false
	var min_x: int = 0
	var max_x: int = 0
	var min_y: int = 0
	var max_y: int = 0
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if not found:
			min_x = cell.x
			max_x = cell.x
			min_y = cell.y
			max_y = cell.y
			found = true
		else:
			min_x = mini(min_x, cell.x)
			max_x = maxi(max_x, cell.x)
			min_y = mini(min_y, cell.y)
			max_y = maxi(max_y, cell.y)
	return {
		"found": found,
		"min_x": min_x,
		"max_x": max_x,
		"min_y": min_y,
		"max_y": max_y,
	}


static func _build_ricochet(state: CBWorldState) -> CBTypes.PendingLichMove:
	if state.active_ricochet != null:
		return null
	var best: Vector2i = Vector2i.ZERO
	var best_dist: int = 1 << 30
	var found: bool = false
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if not _is_ricochet_support(state, cell):
			continue
		var dist: int = CBTypes.manhattan(cell, state.player_pos)
		if dist < 2 or dist > 4:
			continue
		if _cell_better(cell, dist, best, best_dist, found):
			best = cell
			best_dist = dist
			found = true
	if not found:
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SPAWN_RICOCHET,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		best,
		best,
		Vector2i.ZERO,
		[best]
	)
	mv.countdown = 1
	mv.params = {"adaptive": true}
	return mv


static func _is_ricochet_support(state: CBWorldState, cell: Vector2i) -> bool:
	if state.get_tile(cell) == int(CBTypes.TileType.TREE):
		return true
	var enemy: CBTypes.EnemyState = state.get_enemy_at(cell)
	if enemy != null and enemy.hp > 0:
		return true
	return CBJamHazards.has_incubator_at(state, cell)


static func _build_incubator(state: CBWorldState) -> CBTypes.PendingLichMove:
	if state.incubators.size() >= 2:
		return null
	var best: Vector2i = Vector2i.ZERO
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
		if CBJamHazards.has_incubator_at(state, cell):
			continue
		var dist: int = CBTypes.manhattan(cell, state.player_pos)
		if dist < 2 or dist > 4:
			continue
		if _cell_better(cell, dist, best, best_dist, found):
			best = cell
			best_dist = dist
			found = true
	if not found:
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SPAWN_INCUBATOR,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		best,
		best,
		Vector2i.ZERO,
		[best]
	)
	mv.countdown = 1
	mv.params = {"adaptive": true}
	return mv


static func _build_relocate(state: CBWorldState) -> CBTypes.PendingLichMove:
	var dest: Vector2i = CBContractEffects.find_safe_teleport_cell(state)
	if dest == state.player_pos:
		return null
	if not state.is_cell_free_for_actor(dest):
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		state.player_pos,
		dest,
		Vector2i.ZERO,
		[state.player_pos, dest]
	)
	mv.countdown = 1
	mv.params = {"relocate_player": true, "adaptive": true}
	return mv


static func _cell_better(
	cell: Vector2i,
	dist: int,
	best: Vector2i,
	best_dist: int,
	found: bool
) -> bool:
	if not found:
		return true
	if dist != best_dist:
		return dist < best_dist
	if cell.x != best.x:
		return cell.x < best.x
	return cell.y < best.y
