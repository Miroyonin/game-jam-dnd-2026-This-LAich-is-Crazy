class_name CBJamHazards
extends RefCounted

## Pure v1.12.0 jam hazard logic for ricochet lightning and incubator cocoons.

const PLAYER_THREAT_RADIUS: int = 2


static func spawn_ricochet(
	state: CBWorldState,
	anchor_pos: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if state == null:
		return false
	if state.active_ricochet != null:
		return false
	if not state.grid.has(anchor_pos) and not state.rules.ricochet_persist_offboard:
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.RICOCHET_FADED,
			anchor_pos,
			anchor_pos
		))
		return false
	var anchor_enemy: CBTypes.EnemyState = state.get_enemy_at(anchor_pos)
	state.active_ricochet = {
		"pos": anchor_pos,
		"next_target": Vector2i.ZERO,
		"has_next_target": false,
		"ttl": maxi(2, 6 + state.rules.ricochet_ttl_delta),
		"is_off_board": not state.grid.has(anchor_pos),
		"attached_enemy_id": anchor_enemy.id if anchor_enemy != null else -1,
		"has_host": _has_support_at(state, anchor_pos),
		"threatens_player": false,
	}
	compute_ricochet_next_target(state)
	var bolt: Dictionary = state.active_ricochet as Dictionary
	var next_target: Vector2i = bolt["next_target"]
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.RICOCHET_SPAWNED,
		anchor_pos,
		next_target
	))
	return true


static func compute_ricochet_next_target(state: CBWorldState) -> void:
	if state == null or state.active_ricochet == null:
		return
	var bolt: Dictionary = state.active_ricochet as Dictionary
	var bolt_pos: Vector2i = bolt["pos"]
	var is_off_board: bool = (not state.grid.has(bolt_pos)) or bool(bolt.get("is_off_board", false))
	bolt["is_off_board"] = is_off_board
	bolt["threatens_player"] = (
		not state.rules.ricochet_grounded_player
		and CBTypes.manhattan(state.player_pos, bolt_pos) <= PLAYER_THREAT_RADIUS
	)
	var catch_up_offboard: bool = is_off_board and state.rules.ricochet_persist_offboard

	var supports: Dictionary = {}
	_collect_ricochet_supports(state, supports)

	var best_pos: Vector2i = Vector2i.ZERO
	var best_found: bool = false
	var best_primary: int = 1 << 30
	var best_secondary: int = 1 << 30
	var best_priority: int = 1 << 30

	for key: Variant in supports.keys():
		var candidate: Vector2i = key as Vector2i
		if candidate == bolt_pos:
			continue
		var dist_from_bolt: int = CBTypes.manhattan(candidate, bolt_pos)
		if not catch_up_offboard and dist_from_bolt > 2:
			continue
		var dist_to_player: int = CBTypes.manhattan(candidate, state.player_pos)
		var primary: int = dist_from_bolt if catch_up_offboard else dist_to_player
		var secondary: int = dist_to_player if catch_up_offboard else dist_from_bolt
		var priority: int = int(supports[candidate])
		var better: bool = false
		if not best_found:
			better = true
		elif primary != best_primary:
			better = primary < best_primary
		elif secondary != best_secondary:
			better = secondary < best_secondary
		elif priority != best_priority:
			better = priority < best_priority
		elif candidate.x != best_pos.x:
			better = candidate.x < best_pos.x
		else:
			better = candidate.y < best_pos.y
		if better:
			best_pos = candidate
			best_primary = primary
			best_secondary = secondary
			best_priority = priority
			best_found = true

	bolt["next_target"] = best_pos if best_found else Vector2i.ZERO
	bolt["has_next_target"] = best_found


static func is_bolt_waiting_for_lich(state: CBWorldState) -> bool:
	if state == null or state.active_ricochet == null or state.pending_lich_move == null:
		return false
	var bolt: Dictionary = state.active_ricochet as Dictionary
	var bolt_pos: Vector2i = bolt["pos"]
	return _move_affects_cell(state.pending_lich_move, bolt_pos)


static func _move_affects_cell(mv: CBTypes.PendingLichMove, cell: Vector2i) -> bool:
	if mv == null:
		return false
	match mv.move:
		CBTypes.LichMove.SWAP_BLOCKS:
			return not bool(mv.params.get("relocate_player", false)) and (mv.target_a == cell or mv.target_b == cell)
		CBTypes.LichMove.PUSH_TREE:
			return mv.target_a == cell
		CBTypes.LichMove.SHIFT_ROW:
			return mv.preview_cells.has(cell)
		CBTypes.LichMove.COMPOSITE_ACT:
			for sub_v: Variant in (mv.params.get("sub_moves", []) as Array):
				var sub_mv: CBTypes.PendingLichMove = sub_v as CBTypes.PendingLichMove
				if _move_affects_cell(sub_mv, cell):
					return true
			return false
		_:
			return false


static func _has_support_at(state: CBWorldState, pos: Vector2i) -> bool:
	if state == null:
		return false
	var e: CBTypes.EnemyState = state.get_enemy_at(pos)
	if e != null and e.hp > 0:
		return true
	if has_incubator_at(state, pos):
		return true
	if state.grid.has(pos) and state.get_tile(pos) == int(CBTypes.TileType.TREE):
		return true
	return false


static func on_object_moved(state: CBWorldState, from_pos: Vector2i, to_pos: Vector2i) -> void:
	if state == null or state.active_ricochet == null:
		return
	var bolt: Dictionary = state.active_ricochet as Dictionary
	if (bolt["pos"] as Vector2i) == from_pos:
		bolt["pos"] = to_pos
		bolt["is_off_board"] = not state.grid.has(to_pos)
		compute_ricochet_next_target(state)
	elif bool(bolt.get("has_next_target", false)) and (bolt["next_target"] as Vector2i) == from_pos:
		compute_ricochet_next_target(state)


static func on_object_removed(
	state: CBWorldState,
	pos: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> void:
	if state == null or state.active_ricochet == null:
		return
	var bolt: Dictionary = state.active_ricochet as Dictionary
	if (bolt["pos"] as Vector2i) == pos:
		if not state.rules.ricochet_persist_offboard:
			state.active_ricochet = null
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.RICOCHET_FADED,
				pos,
				pos
			))
		else:
			bolt["is_off_board"] = true
			bolt["attached_enemy_id"] = -1
			compute_ricochet_next_target(state)
	elif bool(bolt.get("has_next_target", false)) and (bolt["next_target"] as Vector2i) == pos:
		compute_ricochet_next_target(state)


static func reconcile_ricochet_geometry(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent]
) -> void:
	if state == null or state.active_ricochet == null:
		return
	var bolt: Dictionary = state.active_ricochet as Dictionary
	_sync_attached_enemy(state, bolt)
	var bolt_pos: Vector2i = bolt["pos"]
	var lost_tile: bool = not state.grid.has(bolt_pos)
	var lost_host: bool = bool(bolt.get("has_host", false)) and not _has_support_at(state, bolt_pos)
	if lost_tile or lost_host:
		if not state.rules.ricochet_persist_offboard:
			state.active_ricochet = null
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.RICOCHET_FADED,
				bolt_pos,
				bolt_pos
			))
			return
		bolt["is_off_board"] = true
		bolt["attached_enemy_id"] = -1
		bolt["has_host"] = false
	compute_ricochet_next_target(state)


static func has_incubator_at(state: CBWorldState, pos: Vector2i) -> bool:
	return not get_incubator_at(state, pos).is_empty()


static func get_incubator_at(state: CBWorldState, pos: Vector2i) -> Dictionary:
	if state == null:
		return {}
	for inc: Dictionary in state.incubators:
		if (inc["pos"] as Vector2i) == pos:
			return inc
	return {}


static func spawn_incubator(
	state: CBWorldState,
	pos: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if state == null:
		return false
	if state.incubators.size() >= 2:
		return false
	if not state.grid.has(pos):
		return false
	if state.get_tile(pos) != int(CBTypes.TileType.FLOOR):
		return false
	if has_incubator_at(state, pos):
		return false
	if pos == state.player_pos:
		return false
	if state.get_enemy_at(pos) != null:
		return false
	var incubator_id: int = state.next_incubator_id
	state.incubators.append({"id": incubator_id, "pos": pos, "countdown": 3})
	state.next_incubator_id += 1
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.INCUBATOR_SPAWNED,
		pos,
		pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.NONE,
		"",
		{"id": incubator_id, "countdown": 3}
	))
	return true


static func try_crush_incubator_at(
	state: CBWorldState,
	pos: Vector2i,
	events: Array[CBTypes.TurnEvent],
	source: String = "player"
) -> bool:
	if state == null:
		return false
	var index: int = -1
	for i: int in range(state.incubators.size()):
		if (state.incubators[i]["pos"] as Vector2i) == pos:
			index = i
			break
	if index < 0:
		return false
	state.incubators.remove_at(index)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.INCUBATOR_CRUSHED,
		pos,
		pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.NONE,
		"",
		{"source": source}
	))
	if state.rules.incubator_crush_blast:
		_apply_crush_blast(state, pos, events)
	return true


static func tick_hazards(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state == null:
		return
	_tick_incubators(state, events)
	_tick_ricochet(state, events)


static func _collect_ricochet_supports(state: CBWorldState, supports: Dictionary) -> void:
	for enemy: CBTypes.EnemyState in state.enemies:
		if enemy != null and enemy.hp > 0:
			_add_ricochet_support(supports, enemy.pos, 1)
	for inc: Dictionary in state.incubators:
		if inc.has("pos"):
			_add_ricochet_support(supports, inc["pos"] as Vector2i, 2)
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if state.get_tile(cell) == int(CBTypes.TileType.TREE):
			_add_ricochet_support(supports, cell, 3)


static func _add_ricochet_support(supports: Dictionary, pos: Vector2i, priority: int) -> void:
	if not supports.has(pos) or priority < int(supports[pos]):
		supports[pos] = priority


static func _find_enemy_by_id(state: CBWorldState, enemy_id: int) -> CBTypes.EnemyState:
	for enemy: CBTypes.EnemyState in state.enemies:
		if enemy != null and enemy.id == enemy_id:
			return enemy
	return null


static func _sync_attached_enemy(state: CBWorldState, bolt: Dictionary) -> bool:
	var attached_id: int = int(bolt.get("attached_enemy_id", -1))
	var bolt_pos: Vector2i = bolt["pos"]
	if attached_id < 0:
		var here: CBTypes.EnemyState = state.get_enemy_at(bolt_pos)
		if here != null:
			bolt["attached_enemy_id"] = here.id
		return false
	var enemy: CBTypes.EnemyState = _find_enemy_by_id(state, attached_id)
	if enemy == null or enemy.hp <= 0:
		bolt["attached_enemy_id"] = -1
		return false
	bolt["pos"] = enemy.pos
	bolt["is_off_board"] = not state.grid.has(enemy.pos)
	return bolt_pos != enemy.pos


static func _tick_incubators(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	for i: int in range(state.incubators.size() - 1, -1, -1):
		var inc: Dictionary = state.incubators[i]
		inc["countdown"] = int(inc["countdown"]) - 1
		if int(inc["countdown"]) > 0:
			continue
		var pos: Vector2i = inc["pos"] as Vector2i
		var incubator_id: int = int(inc["id"])
		state.incubators.remove_at(i)
		var archetype: CBTypes.EnemyArchetype = _hatch_archetype(state)
		var hatched: CBTypes.EnemyState = _spawn_hatched_enemy(state, pos, archetype)
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.INCUBATOR_HATCHED,
			pos,
			pos,
			Vector2i.ZERO,
			hatched.id,
			CBTypes.CauseId.NONE,
			"",
			{"id": incubator_id, "archetype": int(archetype)}
		))
		if state.rules.incubator_hatch_double:
			var second_pos: Vector2i = _find_free_adjacent_floor(state, pos)
			if second_pos != pos:
				_spawn_hatched_enemy(state, second_pos, archetype)


static func _hatch_archetype(state: CBWorldState) -> CBTypes.EnemyArchetype:
	match state.biome:
		CBTypes.Biome.FOREST:
			return CBTypes.EnemyArchetype.STALKER
		CBTypes.Biome.CASTLE:
			return CBTypes.EnemyArchetype.CHARGER
		CBTypes.Biome.DUNGEON:
			if state.rng.randi_range(0, 1) == 0:
				return CBTypes.EnemyArchetype.LEAPER
			return CBTypes.EnemyArchetype.SENTINEL
		_:
			return CBTypes.EnemyArchetype.STALKER


static func _spawn_hatched_enemy(
	state: CBWorldState,
	pos: Vector2i,
	archetype: CBTypes.EnemyArchetype
) -> CBTypes.EnemyState:
	var hp: int = 3 + state.rules.enemy_hp_bonus
	var enemy: CBTypes.EnemyState = state.add_enemy(pos, hp, true, archetype)
	enemy.is_incubated = true
	state.enemies_spawned_in_round += 1
	return enemy


static func _find_free_adjacent_floor(state: CBWorldState, origin: Vector2i) -> Vector2i:
	var offsets: Array[Vector2i] = [
		Vector2i(-1, -1),
		Vector2i(0, -1),
		Vector2i(1, -1),
		Vector2i(-1, 0),
		Vector2i(1, 0),
		Vector2i(-1, 1),
		Vector2i(0, 1),
		Vector2i(1, 1),
	]
	var best: Vector2i = origin
	var found: bool = false
	var best_dist: int = 1 << 30
	for offset: Vector2i in offsets:
		var cell: Vector2i = origin + offset
		if not state.grid.has(cell):
			continue
		if state.get_tile(cell) != int(CBTypes.TileType.FLOOR):
			continue
		if cell == state.player_pos:
			continue
		if state.get_enemy_at(cell) != null:
			continue
		if has_incubator_at(state, cell):
			continue
		var dist: int = CBTypes.manhattan(cell, state.player_pos)
		var better: bool = false
		if not found:
			better = true
		elif dist != best_dist:
			better = dist < best_dist
		elif cell.x != best.x:
			better = cell.x < best.x
		else:
			better = cell.y < best.y
		if better:
			best = cell
			best_dist = dist
			found = true
	return best if found else origin


static func _apply_crush_blast(
	state: CBWorldState,
	origin: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> void:
	var snapshot: Array = state.enemies.duplicate()
	for enemy: CBTypes.EnemyState in snapshot:
		if enemy == null or enemy.hp <= 0:
			continue
		var dist: int = maxi(absi(enemy.pos.x - origin.x), absi(enemy.pos.y - origin.y))
		if dist < 1 or dist > 1:
			continue
		var enemy_id: int = enemy.id
		enemy.hp -= 1
		if enemy.hp <= 0:
			var killed_pos: Vector2i = enemy.pos
			state.remove_enemy(enemy)
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.ENEMY_KILLED,
				killed_pos,
				killed_pos,
				Vector2i.ZERO,
				enemy_id
			))
			CBContractEffects.on_enemy_killed(state, events)
			continue
		var dir: Vector2i = Vector2i(
			signi(enemy.pos.x - origin.x),
			signi(enemy.pos.y - origin.y)
		)
		if dir == Vector2i.ZERO:
			continue
		var dst: Vector2i = enemy.pos + dir
		if not state.grid.has(dst):
			var fall_from: Vector2i = enemy.pos
			enemy.hp = 0
			state.remove_enemy(enemy)
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.ENEMY_FELL_ABYSS,
				fall_from,
				dst,
				dir,
				enemy_id
			))
			continue
		if not state.is_cell_free_for_actor(dst):
			continue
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
			enemy_id,
			CBTypes.CauseId.NONE,
			"",
			{"knockback": true}
		))


static func _tick_ricochet(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state.active_ricochet == null:
		return
	var bolt: Dictionary = state.active_ricochet as Dictionary
	var was_threatening_player: bool = bool(bolt.get("threatens_player", false))
	var had_attached_enemy: bool = int(bolt.get("attached_enemy_id", -1)) >= 0
	if _sync_attached_enemy(state, bolt):
		compute_ricochet_next_target(state)
	if had_attached_enemy and int(bolt.get("attached_enemy_id", -1)) < 0 and not _has_support_at(state, bolt["pos"] as Vector2i):
		on_object_removed(state, bolt["pos"] as Vector2i, events)
		if state.active_ricochet == null:
			return
	var old_pos: Vector2i = bolt["pos"]
	if is_bolt_waiting_for_lich(state):
		compute_ricochet_next_target(state)
		return
	if not state.grid.has(old_pos) and not state.rules.ricochet_persist_offboard:
		state.active_ricochet = null
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.RICOCHET_FADED,
			old_pos,
			old_pos
		))
		return
	if bool(bolt["has_next_target"]) and not _has_support_at(state, bolt["next_target"] as Vector2i):
		compute_ricochet_next_target(state)
	if not bool(bolt["has_next_target"]):
		if (
			was_threatening_player
			and CBTypes.manhattan(state.player_pos, old_pos) <= PLAYER_THREAT_RADIUS
			and not state.rules.ricochet_grounded_player
		):
			state.player_hp -= 1
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.PLAYER_DAMAGED,
				state.player_pos,
				state.player_pos,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.NONE,
				"",
				{"source": "ricochet"}
			))
			state.active_ricochet = null
			return
		var hold_off_board: bool = not state.grid.has(old_pos)
		bolt["is_off_board"] = hold_off_board
		if not (hold_off_board and state.rules.ricochet_persist_offboard):
			bolt["ttl"] = int(bolt["ttl"]) - 1
		if int(bolt["ttl"]) <= 0:
			state.active_ricochet = null
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.RICOCHET_FADED,
				old_pos,
				old_pos
			))
			return
		compute_ricochet_next_target(state)
		return
	var target: Vector2i = bolt["next_target"]
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.RICOCHET_JUMPED,
		old_pos,
		target
	))

	if has_incubator_at(state, target):
		try_crush_incubator_at(state, target, events, "ricochet")

	var enemy: CBTypes.EnemyState = state.get_enemy_at(target)
	if enemy != null:
		var damage: int = 1 + state.rules.ricochet_enemy_damage_bonus
		var enemy_id: int = enemy.id
		enemy.hp -= damage
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.RICOCHET_HIT_ENEMY,
			target,
			target,
			Vector2i.ZERO,
			enemy_id
		))
		if enemy.hp <= 0:
			var killed_pos: Vector2i = enemy.pos
			state.remove_enemy(enemy)
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.ENEMY_KILLED,
				killed_pos,
				killed_pos,
				Vector2i.ZERO,
				enemy_id
			))
			CBContractEffects.on_enemy_killed(state, events)

	bolt["pos"] = target
	bolt["is_off_board"] = not state.grid.has(target)
	var landed_enemy: CBTypes.EnemyState = state.get_enemy_at(target)
	bolt["attached_enemy_id"] = landed_enemy.id if landed_enemy != null else -1
	bolt["has_host"] = _has_support_at(state, target)

	if (
		was_threatening_player
		and CBTypes.manhattan(state.player_pos, target) <= PLAYER_THREAT_RADIUS
		and not state.rules.ricochet_grounded_player
	):
		state.player_hp -= 1
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.PLAYER_DAMAGED,
			state.player_pos,
			state.player_pos,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.NONE,
			"",
			{"source": "ricochet"}
		))
		state.active_ricochet = null
		return

	var is_off_board: bool = not state.grid.has(target)
	bolt["is_off_board"] = is_off_board
	if not (is_off_board and state.rules.ricochet_persist_offboard):
		bolt["ttl"] = int(bolt["ttl"]) - 1
	if int(bolt["ttl"]) <= 0:
		state.active_ricochet = null
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.RICOCHET_FADED,
			target,
			target
		))
		return
	compute_ricochet_next_target(state)
