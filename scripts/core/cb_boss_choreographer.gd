class_name CBBossChoreographer
extends RefCounted

## 5-phase "Sonnet" Boss Fight choreographer inside isolated BOSS_SANCTUM.


static func enter_boss_sanctum(state: CBWorldState, ensure_four_contracts: bool = false) -> Array[CBTypes.TurnEvent]:
	if ensure_four_contracts:
		var playable: Array[CBContractDef] = CBContractCatalog.get_all_playable()
		if not state.rules.has_contract("vow_origin"):
			state.rules.sign_contract(CBContractCatalog.create_vow(), state)
		for idx: int in [0, 4, 8]:
			if state.rules.signed_contracts.size() >= 4:
				break
			if idx < playable.size() and not state.rules.has_contract(playable[idx].id):
				state.rules.sign_contract(playable[idx], state)
		for fallback_c: CBContractDef in playable:
			if state.rules.signed_contracts.size() >= 4:
				break
			if not state.rules.has_contract(fallback_c.id):
				state.rules.sign_contract(fallback_c, state)

	state.boss_initial_contracts = state.rules.signed_contracts.duplicate()
	state.rules.suspend_all_for_boss(state)
	state.stage = CBTypes.Stage.BOSS_FIGHT
	state.biome = CBTypes.Biome.BOSS_SANCTUM
	state.boss_checkpoint_phase = 1
	state.boss_completed = false
	state.selected_ending_id = ""
	state.player_hp = state.player_max_hp

	var evs: Array[CBTypes.TurnEvent] = setup_phase(state, 1)
	evs.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOARD_SWEPT,
		Vector2i.ZERO,
		Vector2i.ZERO,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		"Все твои контракты теперь у меня. Начнём Сонет."
	))
	return evs


static func setup_phase(state: CBWorldState, phase: int) -> Array[CBTypes.TurnEvent]:
	var events: Array[CBTypes.TurnEvent] = []
	state.enemies.clear()
	state.boss_active_telegraphs.clear()
	state.pending_lich_move = null
	state.queued_lich_moves.clear()
	state.primed_blasts.clear()
	state.torn_cells.clear()
	state.clear_chasm()
	state.has_active_goal = false

	state.boss_phase = clampi(phase, 1, 5)
	state.boss_act_index = 0
	state.boss_avatar_spawned = false
	state.boss_beacons_claimed = 0
	state.boss_beacons_required = 0
	state.boss_last_torn_contract = null

	if state.boss_phase >= 3 and state.boss_checkpoint_phase < 3:
		state.boss_checkpoint_phase = 3
	if state.boss_phase >= 4 and state.boss_checkpoint_phase < 4:
		state.boss_checkpoint_phase = 4

	var target_mask: String = "WALLED_9X9"
	var spawn_p := Vector2i(0, 3)
	match state.boss_phase:
		1:
			target_mask = "WALLED_9X9"
			spawn_p = Vector2i(0, 3)
		2:
			target_mask = "CORRIDOR"
			spawn_p = Vector2i(0, 3)
		3:
			target_mask = "CROSS_4"
			spawn_p = Vector2i(-2, 2)
			state.boss_beacons_required = 2
		4:
			target_mask = "CORRIDOR"
			spawn_p = Vector2i(0, 3)
			state.boss_beacons_required = 3
		5:
			target_mask = "OPEN_9X9"
			spawn_p = Vector2i(0, 3)

	state.grid.clear()
	var morph: Dictionary = CBBossArenaMorpher.apply_mask(state, target_mask, false)
	state.player_pos = spawn_p
	state.prev_player_pos = spawn_p
	if not state.is_walkable(state.player_pos):
		CBBossArenaMorpher.apply_mask(state, target_mask, false)

	if state.boss_phase == 3:
		_spawn_boss_beacon(state, Vector2i(2, -2))
		_spawn_boss_beacon(state, Vector2i(-2, -2))

	var taunt: String = _phase_start_taunt(state.boss_phase)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_ARENA_MORPHED,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		taunt,
		{
			"mask": target_mask,
			"crumbled": morph["crumbled"],
			"grown": morph["grown"],
		}
	))
	return events


static func respawn_at_checkpoint(state: CBWorldState) -> Array[CBTypes.TurnEvent]:
	state.player_hp = state.player_max_hp
	var keep_count: int = clampi(5 - state.boss_checkpoint_phase, 0, state.boss_initial_contracts.size())
	state.rules.signed_contracts = state.boss_initial_contracts.slice(0, keep_count)
	state.rules.suspended_for_boss = true
	state.rules.recompute(state)
	var evs: Array[CBTypes.TurnEvent] = setup_phase(state, state.boss_checkpoint_phase)
	evs.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOARD_SWEPT,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		"Смерть — не выход из контракта. Повторим."
	))
	return evs


static func on_avatar_struck(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> String:
	if state.boss_phase < 5:
		var torn: CBContractDef = state.rules.pop_newest_contract(state)
		state.boss_last_torn_contract = torn
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.BOSS_CONTRACT_TORN,
			state.player_pos,
			state.player_pos,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_BOSS_PHASE,
			_tear_taunt(state.boss_phase),
			{
				"title": torn.title if torn != null else "Контракт",
				"contract_class": int(torn.contract_class) if torn != null else int(CBTypes.ContractClass.VOW),
				"remaining": state.rules.signed_contracts.size(),
			}
		))
		var next_evs: Array[CBTypes.TurnEvent] = setup_phase(state, state.boss_phase + 1)
		for nev: CBTypes.TurnEvent in next_evs:
			events.append(nev)
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.BOSS_PHASE_ADVANCED,
			state.player_pos,
			state.player_pos,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_BOSS_PHASE
		))
		return ""
	state.boss_completed = true
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_VICTORY,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		"Довольно... Ты дописал последнюю строку."
	))
	return "BOSS_VICTORY"


static func execute_boss_move(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove,
	events: Array[CBTypes.TurnEvent],
	newly_primed_blasts: Dictionary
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
					state.primed_blasts.erase(cell)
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
		CBTypes.LichMove.SYMMETRY_SHIFT:
			var shifted_ids: Dictionary = {}
			return CBTurnResolver._execute_shift_row(state, mv, CBPacingProfile.create_on_game(), events, shifted_ids, newly_primed_blasts, true)
		CBTypes.LichMove.SWAP_BLOCKS, CBTypes.LichMove.PUSH_TREE, CBTypes.LichMove.SUMMON_RARE_ENEMY, CBTypes.LichMove.SHIFT_ROW, CBTypes.LichMove.TEAR_ARENA, CBTypes.LichMove.COMPRESS_ARENA, CBTypes.LichMove.SPLIT_TEAR, CBTypes.LichMove.PLACE_TRAP, CBTypes.LichMove.COMPLEX_TRAP:
			return CBTurnResolver._execute_lich_move(state, mv, CBPacingProfile.create_on_game(), events, null, newly_primed_blasts)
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
	if state.boss_avatar_spawned:
		return false
	var any_immediate_danger: bool = false
	var act: int = state.boss_act_index
	state.boss_act_index += 1

	match state.boss_phase:
		1:
			if act == 0:
				_queue_slam(state, _area_3x3(state.player_pos, state), state.player_pos, 2, 0.38, events, "Посмотрим, как ты танцуешь.")
			elif act == 1:
				var sh1 := CBLichAbilities.build_shift(state, {"width": 2, "distance": 1, "carry_actors": true, "pattern": "SHEAR"})
				if sh1 != null:
					sh1.move = CBTypes.LichMove.SYMMETRY_SHIFT
					sh1.countdown = 1
					state.boss_active_telegraphs.append(sh1)
					any_immediate_danger = true
			elif act == 2:
				_queue_slam(state, _area_3x3(Vector2i(-2, -2), state), Vector2i(-2, -2), 2, 0.34, events)
				_queue_slam(state, _area_3x3(Vector2i(2, 2), state), Vector2i(2, 2), 2, 0.34, events)
				_spawn_boss_beacon(state, Vector2i(0, 0))
			elif act >= 3 and state.boss_active_telegraphs.is_empty():
				_spawn_lich_avatar(state, Vector2i(0, -2), events, "Тяжело дышать... Ударь, если дотянешься.")
		2:
			if act == 0:
				_queue_barrage(state, Vector2i(-1, -4), Vector2i(0, 1), 9, 1, events, "Узкая тропа. Беги.")
				any_immediate_danger = true
			elif act == 1:
				_queue_barrage(state, Vector2i(1, -4), Vector2i(0, 1), 9, 1, events)
				any_immediate_danger = true
			elif act == 2:
				_queue_barrage(state, Vector2i(0, -4), Vector2i(0, 1), 9, 1, events)
				_spawn_boss_beacon(state, Vector2i(-2, 0))
				any_immediate_danger = true
			elif act == 3:
				_queue_morph(state, "WALLED_9X9", 1, events)
				any_immediate_danger = true
			elif act == 4:
				_queue_slam(state, _cross_cells(Vector2i.ZERO, state), Vector2i.ZERO, 2, 0.42, events)
			elif act >= 5 and state.boss_active_telegraphs.is_empty():
				_spawn_lich_avatar(state, Vector2i(0, -2), events, "Хватит бегать. Бей!")
		3:
			if state.boss_beacons_claimed >= state.boss_beacons_required:
				if state.boss_active_telegraphs.is_empty():
					_spawn_lich_avatar(state, Vector2i(-2, 0), events, "Мои щиты пали... Ну же!")
			elif state.boss_active_telegraphs.is_empty():
				var parity: int = act % 2
				var slam_cells: Array[Vector2i] = _checker_cells(state, parity)
				_queue_slam(state, slam_cells, Vector2i.ZERO, 2, 0.36, events)
				if act == 0:
					_queue_trap(state, Vector2i(0, -2), 1, events)
		4:
			if act == 0:
				_queue_barrage(state, Vector2i(-1, -4), Vector2i(0, 1), 9, 1, events, "Обет ещё при мне!")
				any_immediate_danger = true
			elif act == 1:
				_queue_barrage(state, Vector2i(1, -4), Vector2i(0, 1), 9, 1, events)
				any_immediate_danger = true
			elif act == 2:
				_queue_morph(state, "CROSS_4", 1, events)
				_spawn_boss_beacon(state, Vector2i(-2, -2))
				_spawn_boss_beacon(state, Vector2i(2, -2))
				_spawn_boss_beacon(state, Vector2i(2, 2))
				any_immediate_danger = true
			else:
				if state.boss_beacons_claimed >= state.boss_beacons_required:
					if state.boss_active_telegraphs.is_empty():
						_spawn_lich_avatar(state, Vector2i(0, 2), events, "Последний контракт... забирай.")
				elif state.boss_active_telegraphs.size() < 2:
					var epi: Vector2i = state.player_pos
					_queue_slam(state, _area_3x3(epi, state), epi, 2, 0.44, events)
		5:
			if act == 0:
				var miss_cell: Vector2i = state.player_pos + Vector2i(2, 0)
				if not state.grid.has(miss_cell):
					miss_cell = Vector2i(0, 0)
				_queue_slam(state, [miss_cell], miss_cell, 3, 0.08, events, "[shake]Ещё... не всё...[/shake]")
			elif act == 1:
				_queue_barrage(state, Vector2i(0, -3), Vector2i(0, 1), 1, 1, events)
			elif act >= 3 and state.boss_active_telegraphs.is_empty():
				_spawn_lich_avatar(state, Vector2i(0, 0), events, "[shake]Заканчивай...[/shake]")

	return any_immediate_danger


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
	var mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.COMPLEX_TRAP, CBTypes.CauseId.CAUSE_BOSS_PHASE, cell, cell, Vector2i.ZERO, [cell])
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
			return "Четыре печати. Посмотрим, чего ты стоишь без них."
		2:
			return "Хватит простора. Шагай по узкой грани!"
		3:
			return "Четыре острова. Собери резонанс, если сможешь."
		4:
			return "Остался лишь первый обет. Держись!"
		_:
			return "[shake]Силы... иссякают...[/shake]"


static func _tear_taunt(phase: int) -> String:
	match phase:
		1:
			return "Тьма Темницы разорвана!"
		2:
			return "Стены Замка не спасли печать!"
		3:
			return "Нет! Даже Лес отступает!"
		_:
			return "Первый обет... разорван..."
