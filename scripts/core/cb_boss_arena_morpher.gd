class_name CBBossArenaMorpher
extends RefCounted

## Pure arena mask morpher for BOSS_SANCTUM (WALLED_9X9, SHRUNK_5X5, CROSS_4, CORRIDOR, OPEN_9X9).


static func build_mask_grid(mask_name: String, custom_w: int = 9, custom_h: int = 9, custom_walled: bool = true, center: Vector2i = Vector2i.ZERO) -> Dictionary:
	var target: Dictionary = {}
	match mask_name:
		"CUSTOM_RECT":
			var w: int = clampi(custom_w, 3, 17)
			var h: int = clampi(custom_h, 3, 17)
			var min_x: int = -int(w / 2)
			var max_x: int = min_x + w - 1
			var min_y: int = -int(h / 2)
			var max_y: int = min_y + h - 1
			var pad: int = 1 if custom_walled else 0
			for y: int in range(min_y - pad, max_y + pad + 1):
				for x: int in range(min_x - pad, max_x + pad + 1):
					var is_border: bool = custom_walled and (x < min_x or x > max_x or y < min_y or y > max_y)
					target[Vector2i(x, y)] = int(CBTypes.TileType.WALL if is_border else CBTypes.TileType.FLOOR)
		"SHRUNK_5X5":
			for y: int in range(-3, 4):
				for x: int in range(-3, 4):
					var p := Vector2i(x, y)
					var is_wall: bool = (absi(x) == 3 or absi(y) == 3)
					target[p] = int(CBTypes.TileType.WALL if is_wall else CBTypes.TileType.FLOOR)
		"CROSS_4":
			var bridges: Array[Vector2i] = [
				Vector2i(0, -2),
				Vector2i(0, 2),
				Vector2i(-2, 0),
				Vector2i(2, 0),
			]
			for y: int in range(-5, 6):
				for x: int in range(-5, 6):
					var p := Vector2i(x, y)
					var is_wall: bool = (absi(x) == 5 or absi(y) == 5)
					if is_wall:
						target[p] = int(CBTypes.TileType.WALL)
					elif (x == 0 or y == 0) and not bridges.has(p):
						continue
					else:
						target[p] = int(CBTypes.TileType.FLOOR)
		"CORRIDOR":
			var pockets: Array[Vector2i] = [Vector2i(-2, 0), Vector2i(2, 0)]
			for y: int in range(-5, 5):
				for x: int in range(-3, 4):
					var p := Vector2i(x, y)
					if y == -5 and absi(x) <= 2:
						target[p] = int(CBTypes.TileType.WALL)
					elif absi(x) <= 1 and y >= -4 and y <= 4:
						target[p] = int(CBTypes.TileType.FLOOR)
					elif pockets.has(p):
						target[p] = int(CBTypes.TileType.FLOOR)
					elif (absi(x) == 2 and y >= -4 and y <= 4) or (pockets.has(p + Vector2i(1, 0)) or pockets.has(p - Vector2i(1, 0)) or pockets.has(p + Vector2i(0, 1)) or pockets.has(p - Vector2i(0, 1))):
						target[p] = int(CBTypes.TileType.WALL)
		"OPEN_9X9":
			for y: int in range(-4, 5):
				for x: int in range(-4, 5):
					target[Vector2i(x, y)] = int(CBTypes.TileType.FLOOR)
		_:
			# WALLED_9X9 default
			for y: int in range(-5, 6):
				for x: int in range(-5, 6):
					var p := Vector2i(x, y)
					var is_wall: bool = (absi(x) == 5 or absi(y) == 5)
					target[p] = int(CBTypes.TileType.WALL if is_wall else CBTypes.TileType.FLOOR)
	if center != Vector2i.ZERO:
		var shifted: Dictionary = {}
		for k: Variant in target.keys():
			var p_k: Vector2i = k as Vector2i
			shifted[p_k + center] = target[k]
		return shifted
	return target


static func apply_mask(
	state: CBWorldState,
	mask_name: String,
	preserve_beacons: bool = true,
	custom_w: int = 9,
	custom_h: int = 9,
	custom_walled: bool = true,
	center: Vector2i = Vector2i.ZERO
) -> Dictionary:
	var target: Dictionary = build_mask_grid(mask_name, custom_w, custom_h, custom_walled, center)
	var old_grid: Dictionary = state.grid.duplicate()

	var crumbled: Array[Vector2i] = []
	var grown: Array[Vector2i] = []

	for k: Variant in old_grid.keys():
		var p: Vector2i = k as Vector2i
		if not target.has(p):
			crumbled.append(p)

	for k2: Variant in target.keys():
		var p2: Vector2i = k2 as Vector2i
		if not old_grid.has(p2):
			grown.append(p2)
		var new_t: int = int(target[p2])
		if preserve_beacons and old_grid.has(p2) and int(old_grid[p2]) == int(CBTypes.TileType.BOSS_BEACON) and new_t == int(CBTypes.TileType.FLOOR):
			target[p2] = int(CBTypes.TileType.BOSS_BEACON)

	state.grid = target
	state.boss_arena_mask = mask_name

	var player_shifted: bool = false
	if not state.is_walkable(state.player_pos):
		var best_p: Vector2i = state.player_pos
		var best_d: int = 999999
		for gk: Variant in state.grid.keys():
			var gp: Vector2i = gk as Vector2i
			if state.is_walkable(gp):
				var d: int = CBTypes.manhattan(gp, state.player_pos)
				if d < best_d:
					best_d = d
					best_p = gp
		state.prev_player_pos = state.player_pos
		state.player_pos = best_p
		player_shifted = true

	var snap_e: Array[CBTypes.EnemyState] = state.enemies.duplicate()
	for en: CBTypes.EnemyState in snap_e:
		if not state.is_walkable(en.pos):
			if en.archetype == CBTypes.EnemyArchetype.LICH_AVATAR:
				for gk_e: Variant in state.grid.keys():
					var gpe: Vector2i = gk_e as Vector2i
					if state.is_cell_free_for_actor(gpe):
						en.pos = gpe
						break
			else:
				state.remove_enemy(en)

	var kept_incubators: Array[Dictionary] = []
	for inc: Dictionary in state.incubators:
		var inc_pos: Vector2i = inc.get("pos", Vector2i.ZERO)
		if state.grid.has(inc_pos):
			kept_incubators.append(inc)
	state.incubators = kept_incubators
	if state.active_ricochet != null:
		var hazard_events: Array[CBTypes.TurnEvent] = []
		CBJamHazards.reconcile_ricochet_geometry(state, hazard_events)

	state.recompute_bounds()
	return {
		"crumbled": crumbled,
		"grown": grown,
		"player_shifted": player_shifted,
	}


static func trigger_stunned_lich_interphase(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent],
	lich_y: int = -6
) -> Dictionary:
	state.boss_active_telegraphs.clear()
	state.pending_lich_move = null
	state.queued_lich_moves.clear()

	if state.active_ricochet != null:
		state.active_ricochet = null
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.RICOCHET_FADED,
			state.player_pos,
			state.player_pos
		))

	var fallen_tiles: Array[Vector2i] = []
	var fallen_set: Dictionary = {}
	var enemy_snapshot: Array[CBTypes.EnemyState] = state.enemies.duplicate()
	for enemy: CBTypes.EnemyState in enemy_snapshot:
		if enemy.pos == state.player_pos:
			continue
		_append_unique_cell(fallen_tiles, fallen_set, enemy.pos)
		state.remove_enemy(enemy)
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.ENEMY_FELL_ABYSS,
			enemy.pos,
			enemy.pos,
			Vector2i.ZERO,
			enemy.id,
			CBTypes.CauseId.CAUSE_BOSS_PHASE
		))

	for inc: Dictionary in state.incubators:
		var inc_pos: Vector2i = inc.get("pos", Vector2i.ZERO)
		if inc_pos == state.player_pos:
			continue
		_append_unique_cell(fallen_tiles, fallen_set, inc_pos)
	state.incubators.clear()

	for fallen: Vector2i in fallen_tiles:
		state.grid.erase(fallen)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.TILES_CRUMBLED,
		Vector2i(0, lich_y),
		Vector2i(0, lich_y),
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		"",
		{"cells": fallen_tiles.duplicate(), "seismic": true}
	))

	var goal: Vector2i = Vector2i(0, lich_y + 1)
	var path: Array[Vector2i] = _weighted_interphase_path(state, goal, lich_y)
	var road_cells: Dictionary = {}
	for i: int in range(path.size()):
		var p: Vector2i = path[i]
		var step_dir := Vector2i.ZERO
		if path.size() > 1:
			if i < path.size() - 1:
				step_dir = path[i + 1] - p
			else:
				step_dir = p - path[i - 1]
		_add_road_cell(road_cells, p, lich_y)
		if step_dir == Vector2i.ZERO:
			continue
		elif step_dir.x == 0:
			_add_road_cell(road_cells, p + Vector2i(-1, 0), lich_y)
			_add_road_cell(road_cells, p + Vector2i(1, 0), lich_y)
		else:
			_add_road_cell(road_cells, p + Vector2i(0, -1), lich_y)
			_add_road_cell(road_cells, p + Vector2i(0, 1), lich_y)

	road_cells[Vector2i(-1, lich_y + 1)] = true
	road_cells[Vector2i(0, lich_y + 1)] = true
	road_cells[Vector2i(1, lich_y + 1)] = true

	var grown_cells: Array[Vector2i] = []
	var grown_set: Dictionary = {}
	for key: Variant in road_cells.keys():
		var rc: Vector2i = key as Vector2i
		if not state.grid.has(rc):
			state.set_tile(rc, int(CBTypes.TileType.FLOOR))
			_append_unique_cell(grown_cells, grown_set, rc)
			continue
		var tile: int = state.get_tile(rc)
		if (
			tile == int(CBTypes.TileType.WALL)
			or tile == int(CBTypes.TileType.TREE)
			or tile == int(CBTypes.TileType.SPIKE_TRAP)
		):
			state.set_tile(rc, int(CBTypes.TileType.FLOOR))
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.OBSTACLE_DESTROYED,
				rc,
				rc,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.CAUSE_BOSS_PHASE
			))

	for x: int in range(-2, 3):
		var stun_cell: Vector2i = Vector2i(x, lich_y)
		state.set_tile(stun_cell, int(CBTypes.TileType.BOSS_STUNNED))
		_append_unique_cell(grown_cells, grown_set, stun_cell)

	state.boss_stunned_active = true
	state.boss_avatar_spawned = true
	state.camera_side = 0
	state.recompute_bounds()

	if not grown_cells.is_empty():
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.TILES_GROWN,
			Vector2i(0, lich_y),
			Vector2i(0, lich_y),
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_BOSS_PHASE,
			"",
			{"cells": grown_cells.duplicate(), "theatrical": true}
		))

	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_STUN_DROPPED,
		Vector2i(0, lich_y),
		Vector2i(0, lich_y),
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		"",
		{"epicenter": Vector2i(0, lich_y), "wave_strength": 0.55}
	))

	return {
		"fallen_tiles": fallen_tiles,
		"grown_cells": grown_cells,
		"road_cells": road_cells.keys(),
	}


static func _weighted_interphase_path(
	state: CBWorldState,
	goal: Vector2i,
	lich_y: int
) -> Array[Vector2i]:
	var min_x: int = -6
	var max_x: int = 6
	var min_y: int = lich_y + 1
	var max_y: int = 6
	var start: Vector2i = state.player_pos
	var dist: Dictionary = {start: 0.0}
	var prev: Dictionary = {}
	var visited: Dictionary = {}
	var open: Array[Vector2i] = [start]

	while not open.is_empty():
		var best_index: int = 0
		var best_score: float = INF
		for i: int in range(open.size()):
			var candidate: Vector2i = open[i]
			var score: float = float(dist.get(candidate, INF))
			if score < best_score:
				best_score = score
				best_index = i
		var cur: Vector2i = open[best_index]
		open.remove_at(best_index)
		if visited.has(cur):
			continue
		visited[cur] = true
		if cur == goal:
			break
		for step: Vector2i in CBTypes.DIRS:
			var nb: Vector2i = cur + step
			if nb.x < min_x or nb.x > max_x or nb.y < min_y or nb.y > max_y:
				continue
			if visited.has(nb):
				continue
			var weight: float = _interphase_cell_weight(state, nb)
			var tie_break: float = 0.001 * float(CBTypes.manhattan(nb, goal))
			var next_score: float = best_score + weight + tie_break
			if next_score < float(dist.get(nb, INF)):
				dist[nb] = next_score
				prev[nb] = cur
				open.append(nb)

	var path: Array[Vector2i] = []
	if not visited.has(goal):
		return path
	var walk: Vector2i = goal
	while true:
		path.push_front(walk)
		if walk == start or not prev.has(walk):
			break
		walk = prev[walk]
	return path


static func _interphase_cell_weight(state: CBWorldState, cell: Vector2i) -> float:
	if not state.grid.has(cell):
		return 1.70
	var tile: int = state.get_tile(cell)
	if tile == int(CBTypes.TileType.FLOOR) or tile == int(CBTypes.TileType.BOSS_BEACON):
		return 1.0
	if (
		tile == int(CBTypes.TileType.TREE)
		or tile == int(CBTypes.TileType.WALL)
		or tile == int(CBTypes.TileType.SPIKE_TRAP)
	):
		return 1.35
	return 1.0


static func _add_road_cell(road: Dictionary, cell: Vector2i, lich_y: int) -> void:
	if cell.y < lich_y + 1:
		return
	road[cell] = true


static func _append_unique_cell(cells: Array[Vector2i], seen: Dictionary, cell: Vector2i) -> void:
	if seen.has(cell):
		return
	seen[cell] = true
	cells.append(cell)
