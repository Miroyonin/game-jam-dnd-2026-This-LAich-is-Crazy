class_name CBBossChoreographer
extends RefCounted

## 5-phase "Sonnet" Boss Fight choreographer inside isolated BOSS_SANCTUM.


static func reset_runtime() -> void:
	CBBossPlaylistPlayer.reset_runtime()


static func enter_boss_sanctum(state: CBWorldState, ensure_four_contracts: bool = false) -> Array[CBTypes.TurnEvent]:
	return CBBossPlaylistPlayer.enter_boss_sanctum(state, ensure_four_contracts)


static func setup_phase(state: CBWorldState, phase: int) -> Array[CBTypes.TurnEvent]:
	return CBBossPlaylistPlayer.setup_phase(state, phase)


static func respawn_at_checkpoint(state: CBWorldState) -> Array[CBTypes.TurnEvent]:
	return CBBossPlaylistPlayer.respawn_at_checkpoint(state)


static func on_avatar_struck(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> String:
	return CBBossPlaylistPlayer.on_avatar_struck(state, events)


static func on_stunned_boss_struck(
	state: CBWorldState,
	target: Vector2i,
	dir: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> String:
	return CBBossPlaylistPlayer.on_stunned_boss_struck(state, target, dir, events)


static func complete_contract_tear_and_advance(state: CBWorldState) -> Array[CBTypes.TurnEvent]:
	return CBBossPlaylistPlayer.complete_contract_tear_and_advance(state)


static func execute_boss_move(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if mv == null:
		return false
	match mv.move:
		CBTypes.LichMove.HAND_SLAM:
			var wave_s: float = float(mv.params.get("wave_strength", 0.35))
			if mv.preview_cells.has(state.player_pos):
				state.player_hp -= 1
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.PLAYER_DAMAGED,
					state.player_pos,
					state.player_pos,
					Vector2i.ZERO,
					-1,
					CBTypes.CauseId.CAUSE_BOSS_PHASE
				))
			for cell: Vector2i in mv.preview_cells:
				if state.grid.has(cell) and state.get_tile(cell) == int(CBTypes.TileType.TREE):
					state.set_tile(cell, int(CBTypes.TileType.FLOOR))
					events.append(CBTypes.TurnEvent.new(CBTypes.EventType.OBSTACLE_DESTROYED, cell, cell, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE))
				var hit_e: CBTypes.EnemyState = state.get_enemy_at(cell)
				if hit_e != null and hit_e.archetype != CBTypes.EnemyArchetype.LICH_AVATAR:
					state.remove_enemy(hit_e)
					events.append(CBTypes.TurnEvent.new(CBTypes.EventType.ENEMY_KILLED, cell, cell, Vector2i.ZERO, hit_e.id))
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.BOSS_HAND_SLAM,
				mv.target_a,
				mv.target_a,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.CAUSE_BOSS_PHASE,
				"",
				{"epicenter": mv.target_a, "cells": mv.preview_cells.duplicate(), "wave_strength": wave_s}
			))
			return false
		CBTypes.LichMove.ARENA_MORPH:
			var mask_name: String = String(mv.params.get("mask", "WALLED_9X9"))
			var morph_center: Vector2i = mv.target_a
			var c_arr: Variant = mv.params.get("center", null)
			if c_arr is Array and (c_arr as Array).size() >= 2:
				var ca: Array = c_arr as Array
				morph_center = Vector2i(int(ca[0]), int(ca[1]))
			var m_res: Dictionary = CBBossArenaMorpher.apply_mask(state, mask_name, true, int(mv.params.get("width", 9)), int(mv.params.get("height", 9)), bool(mv.params.get("walled", true)), morph_center)
			for pe_v: Variant in (mv.params.get("post_edits", []) as Array):
				if pe_v is Dictionary:
					var ped: Dictionary = pe_v as Dictionary
					var pep := Vector2i(int(ped.get("x", 0)), int(ped.get("y", 0)))
					var pet: int = int(ped.get("tile", 0))
					if pet < 0:
						state.grid.erase(pep)
					else:
						state.set_tile(pep, pet)
			state.recompute_bounds()
			var crumbled: Array[Vector2i] = m_res["crumbled"] as Array[Vector2i]
			var grown: Array[Vector2i] = m_res["grown"] as Array[Vector2i]
			if not crumbled.is_empty():
				events.append(CBTypes.TurnEvent.new(CBTypes.EventType.TILES_CRUMBLED, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE, "", {"cells": crumbled}))
			if not grown.is_empty():
				events.append(CBTypes.TurnEvent.new(CBTypes.EventType.TILES_GROWN, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE, "", {"cells": grown}))
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOSS_ARENA_MORPHED, state.player_pos, state.player_pos, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE, "", {"mask": mask_name}))
			return false
		CBTypes.LichMove.CUSTOM_TEAR:
			var torn_list: Array[Vector2i] = []
			for cell: Vector2i in mv.preview_cells:
				if state.grid.has(cell):
					state.grid.erase(cell)
					state.torn_cells[cell] = true
					torn_list.append(cell)
				var en_t: CBTypes.EnemyState = state.get_enemy_at(cell)
				if en_t != null:
					if en_t.archetype == CBTypes.EnemyArchetype.LICH_AVATAR:
						for gk_c: Variant in state.grid.keys():
							var gpc: Vector2i = gk_c as Vector2i
							if state.is_cell_free_for_actor(gpc):
								en_t.pos = gpc
								break
					else:
						state.remove_enemy(en_t)
						events.append(CBTypes.TurnEvent.new(CBTypes.EventType.ENEMY_FELL_ABYSS, cell, cell, Vector2i.ZERO, en_t.id, CBTypes.CauseId.CAUSE_BOSS_PHASE))
			if torn_list.has(state.player_pos) or not state.is_walkable(state.player_pos):
				state.player_hp -= 1
				events.append(CBTypes.TurnEvent.new(CBTypes.EventType.PLAYER_DAMAGED, state.player_pos, state.player_pos, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE))
				if state.player_hp > 0:
					var best_p: Vector2i = state.player_pos
					var best_d: int = 999999
					for gk_p: Variant in state.grid.keys():
						var gpp: Vector2i = gk_p as Vector2i
						if state.is_walkable(gpp):
							var d_p: int = CBTypes.manhattan(gpp, state.player_pos)
							if d_p < best_d:
								best_d = d_p
								best_p = gpp
					state.prev_player_pos = state.player_pos
					state.player_pos = best_p
			state.last_tear_cells = torn_list.duplicate()
			state.recompute_bounds()
			if not torn_list.is_empty():
				events.append(CBTypes.TurnEvent.new(CBTypes.EventType.TILES_CRUMBLED, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE, "", {"cells": torn_list}))
				events.append(CBTypes.TurnEvent.new(CBTypes.EventType.ARENA_TORN, torn_list[0], torn_list[torn_list.size() - 1], Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE, "", {"cells": torn_list}))
			return false
		CBTypes.LichMove.STONE_BARRAGE:
			return _execute_stone_barrage(state, mv, events)
		CBTypes.LichMove.SPAWN_RICOCHET:
			CBJamHazards.spawn_ricochet(state, mv.target_a, events)
			return false
		CBTypes.LichMove.SPAWN_INCUBATOR:
			CBJamHazards.spawn_incubator(state, mv.target_a, events)
			return false
		CBTypes.LichMove.SYMMETRY_SHIFT:
			var shifted_ids: Dictionary = {}
			return CBTurnResolver._execute_shift_row(state, mv, CBPacingProfile.create_on_game(), events, shifted_ids, true)
		CBTypes.LichMove.SWAP_BLOCKS, CBTypes.LichMove.PUSH_TREE, CBTypes.LichMove.SUMMON_RARE_ENEMY, CBTypes.LichMove.SHIFT_ROW, CBTypes.LichMove.TEAR_ARENA, CBTypes.LichMove.COMPRESS_ARENA, CBTypes.LichMove.SPLIT_TEAR, CBTypes.LichMove.PLACE_TRAP:
			return CBTurnResolver._execute_lich_move(state, mv, CBPacingProfile.create_on_game(), events, null)
	return false


static func _execute_stone_barrage(state: CBWorldState, mv: CBTypes.PendingLichMove, events: Array[CBTypes.TurnEvent]) -> bool:
	var start_c: Vector2i = mv.target_a
	var max_slide: int = clampi(int(mv.params.get("max_slide", 9)), 1, 10)
	if not state.grid.has(start_c):
		return false
	var cur: Vector2i = start_c
	var fell: bool = false
	for _i: int in range(max_slide):
		var nxt: Vector2i = cur + mv.dir
		if nxt == state.player_pos:
			state.player_hp -= 1
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.PLAYER_DAMAGED, nxt, nxt, mv.dir, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE))
			break
		if not state.grid.has(nxt):
			fell = true
			break
		if not CBLichCausality.is_slide_passable(state.grid, nxt):
			break
		cur = nxt
	if fell:
		events.append(CBTypes.TurnEvent.new(CBTypes.EventType.TREE_FELL_ABYSS, start_c, cur, mv.dir, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE))
	else:
		if state.get_tile(cur) == int(CBTypes.TileType.FLOOR):
			state.set_tile(cur, int(CBTypes.TileType.TREE))
		events.append(CBTypes.TurnEvent.new(CBTypes.EventType.TREE_PUSHED, start_c, cur, mv.dir, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE))
	return false


static func advance_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> bool:
	return CBBossPlaylistPlayer.advance_turn(state, events)

static func _queue_slam(
	state: CBWorldState,
	cells: Array[Vector2i],
	epicenter: Vector2i,
	cd: int,
	wave_strength: float,
	events: Array[CBTypes.TurnEvent],
	taunt: String = ""
) -> void:
	var mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.HAND_SLAM, CBTypes.CauseId.CAUSE_BOSS_PHASE, epicenter, epicenter, Vector2i.ZERO, cells)
	mv.countdown = cd
	mv.params = {"wave_strength": wave_strength}
	state.boss_active_telegraphs.append(mv)
	events.append(CBTypes.TurnEvent.new(CBTypes.EventType.LICH_TELEGRAPHED, epicenter, epicenter, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE, taunt))


static func _queue_barrage(
	state: CBWorldState,
	start_cell: Vector2i,
	dir: Vector2i,
	max_slide: int,
	cd: int,
	events: Array[CBTypes.TurnEvent],
	taunt: String = ""
) -> void:
	var preview: Array[Vector2i] = []
	var cur: Vector2i = start_cell
	for _i: int in range(max_slide):
		if not state.grid.has(cur):
			break
		preview.append(cur)
		cur += dir
	var mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.STONE_BARRAGE, CBTypes.CauseId.CAUSE_BOSS_PHASE, start_cell, cur - dir, dir, preview)
	mv.countdown = cd
	mv.params = {"max_slide": max_slide}
	state.boss_active_telegraphs.append(mv)
	events.append(CBTypes.TurnEvent.new(CBTypes.EventType.LICH_TELEGRAPHED, start_cell, cur - dir, dir, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE, taunt))


static func _queue_morph(state: CBWorldState, mask_name: String, cd: int, events: Array[CBTypes.TurnEvent]) -> void:
	var mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.ARENA_MORPH, CBTypes.CauseId.CAUSE_BOSS_PHASE, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, [])
	mv.countdown = cd
	mv.params = {"mask": mask_name}
	state.boss_active_telegraphs.append(mv)
	events.append(CBTypes.TurnEvent.new(CBTypes.EventType.LICH_TELEGRAPHED, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE))


static func _queue_trap(state: CBWorldState, cell: Vector2i, cd: int, events: Array[CBTypes.TurnEvent]) -> void:
	var mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.PLACE_TRAP, CBTypes.CauseId.CAUSE_BOSS_PHASE, cell, cell, Vector2i.ZERO, [cell])
	mv.countdown = cd
	state.boss_active_telegraphs.append(mv)
	events.append(CBTypes.TurnEvent.new(CBTypes.EventType.LICH_TELEGRAPHED, cell, cell, Vector2i.ZERO, -1, CBTypes.CauseId.CAUSE_BOSS_PHASE))


static func _spawn_boss_beacon(state: CBWorldState, cell: Vector2i) -> void:
	if state.grid.has(cell) and cell != state.player_pos:
		state.set_tile(cell, int(CBTypes.TileType.BOSS_BEACON))


static func _spawn_lich_avatar(state: CBWorldState, preferred: Vector2i, events: Array[CBTypes.TurnEvent], taunt: String) -> void:
	state.boss_avatar_spawned = true
	var target: Vector2i = preferred
	if not state.is_cell_free_for_actor(target):
		for gk: Variant in state.grid.keys():
			var gp: Vector2i = gk as Vector2i
			if state.is_cell_free_for_actor(gp):
				target = gp
				break
	var av: CBTypes.EnemyState = state.add_enemy(target, 1, false, CBTypes.EnemyArchetype.LICH_AVATAR)
	events.append(CBTypes.TurnEvent.new(CBTypes.EventType.ENEMY_SUMMONED, target, target, Vector2i.ZERO, av.id, CBTypes.CauseId.CAUSE_BOSS_PHASE, taunt))


static func _area_3x3(center: Vector2i, state: CBWorldState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var p := center + Vector2i(dx, dy)
			if state.is_walkable(p):
				out.append(p)
	return out


static func _cross_cells(center: Vector2i, state: CBWorldState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k: Variant in state.grid.keys():
		var p: Vector2i = k as Vector2i
		if (p.x == center.x or p.y == center.y) and state.is_walkable(p):
			out.append(p)
	return out


static func _checker_cells(state: CBWorldState, parity: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k: Variant in state.grid.keys():
		var p: Vector2i = k as Vector2i
		if state.is_walkable(p) and posmod(p.x + p.y, 2) == parity:
			out.append(p)
	return out


static func _phase_start_taunt(phase: int) -> String:
	match phase:
		1:
			return CBLocale.pick("Четыре печати. Посмотрим, чего ты стоишь без них.", "Four seals. Let's see what you're worth without them.")
		2:
			return CBLocale.pick("Хватит простора. Шагай по узкой грани!", "Enough open space. Walk the narrow edge!")
		3:
			return CBLocale.pick("Четыре острова. Собери резонанс, если сможешь.", "Four islands. Gather the resonance, if you can.")
		4:
			return CBLocale.pick("Остался лишь первый обет. Держись!", "Only the first vow remains. Hold on!")
		_:
			return CBLocale.pick("[shake]Силы... иссякают...[/shake]", "[shake]My strength... is fading...[/shake]")


static func _tear_taunt(phase: int) -> String:
	match phase:
		1:
			return CBLocale.pick("Тьма Темницы разорвана!", "The Dungeon's darkness is torn!")
		2:
			return CBLocale.pick("Стены Замка не спасли печать!", "The Castle walls couldn't save the seal!")
		3:
			return CBLocale.pick("Нет! Даже Лес отступает!", "No! Even the Forest retreats!")
		_:
			return CBLocale.pick("Первый обет... разорван...", "The first vow... is torn...")
