class_name CBTurnResolver
extends RefCounted

## Deterministic 5-phase turn pipeline: pure Move-Only (no tick on WALL or TREE), sliding arena, falling trees & enemies.


static func resolve_move(
	state: CBWorldState,
	dir: Vector2i,
	pacing: CBPacingProfile,
	tutorial: CBTutorialScript,
	scenario: CBTransitionScenario = null
) -> Dictionary:
	var p_res: Dictionary = step_player(state, dir, pacing, tutorial)
	if not bool(p_res["valid_turn"]) or String(p_res["transition"]) != "" or bool(p_res.get("skip_world_step", false)):
		return {
			"events": p_res["events"],
			"transition": p_res["transition"],
			"new_dangerous_telegraph": p_res["new_dangerous_telegraph"],
		}
	return step_world(
		state,
		pacing,
		tutorial,
		p_res["events"] as Array[CBTypes.TurnEvent],
		p_res["newly_primed_blasts"] as Dictionary,
		bool(p_res["new_dangerous_telegraph"]),
		scenario
	)


static func step_player(
	state: CBWorldState,
	dir: Vector2i,
	pacing: CBPacingProfile,
	tutorial: CBTutorialScript
) -> Dictionary:
	var events: Array[CBTypes.TurnEvent] = []
	var new_dangerous_telegraph: bool = false
	var target: Vector2i = state.player_pos + dir
	var player_stayed_for_tick: bool = false
	var newly_primed_blasts: Dictionary = {}

	# Phase 1: Player step validation (Move-Only: WALL/void/arbitrary TREE do NOT tick; active SWAP target & 0-exit softlock DO tick)
	if not state.grid.has(target) or state.get_tile(target) == int(CBTypes.TileType.WALL):
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.PLAYER_BUMPED_WALL,
			state.player_pos,
			target,
			dir
		))
		if _has_any_legal_step_or_attack(state):
			return {
				"valid_turn": false,
				"events": events,
				"transition": "",
				"newly_primed_blasts": newly_primed_blasts,
				"new_dangerous_telegraph": false,
			}
		player_stayed_for_tick = true
		state.turn_index += 1
		state.last_move_dir = dir
		state.prev_player_pos = state.player_pos
		_update_goal_progress(state)

	elif state.get_tile(target) == int(CBTypes.TileType.TREE) and not CBContractEffects.try_break_obstacle_on_step(state, target, events):
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.PLAYER_BUMPED_TREE,
			state.player_pos,
			target,
			dir
		))
		var mv_pending: CBTypes.PendingLichMove = state.pending_lich_move
		var is_swap_target: bool = (
			mv_pending != null
			and mv_pending.move == CBTypes.LichMove.SWAP_BLOCKS
			and (target == mv_pending.target_a or target == mv_pending.target_b)
		)
		var is_hard_softlock: bool = not _has_any_legal_step_or_attack(state)
		if not is_swap_target and not is_hard_softlock:
			return {
				"valid_turn": false,
				"events": events,
				"transition": "",
				"newly_primed_blasts": newly_primed_blasts,
				"new_dangerous_telegraph": false,
			}
		player_stayed_for_tick = true
		state.turn_index += 1
		state.last_move_dir = dir
		state.prev_player_pos = state.player_pos
		_update_goal_progress(state)

	if not player_stayed_for_tick:
		var enemy_at_target: CBTypes.EnemyState = state.get_enemy_at(target)
		if enemy_at_target != null:
			state.turn_index += 1
			state.last_move_dir = dir
			state.prev_player_pos = state.player_pos
			if CBContractEffects.try_phantom_teleport(state, enemy_at_target, events):
				return {
					"valid_turn": true,
					"events": events,
					"transition": "",
					"newly_primed_blasts": newly_primed_blasts,
					"new_dangerous_telegraph": false,
				}
			enemy_at_target.hp -= 1 + state.rules.player_damage_bonus
			if enemy_at_target.hp > 0:
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.ENEMY_HIT,
					state.player_pos,
					target,
					dir,
					enemy_at_target.id,
					CBTypes.CauseId.NONE,
					"",
					{"hp": enemy_at_target.hp, "max_hp": enemy_at_target.max_hp}
				))
				if CBContractEffects.apply_knockback(state, enemy_at_target, dir, events) and enemy_at_target.hp <= 0:
					CBContractEffects.on_enemy_killed(state, events)
			else:
				var killed_id: int = enemy_at_target.id
				var killed_arch: CBTypes.EnemyArchetype = enemy_at_target.archetype
				state.remove_enemy(enemy_at_target)
				state.player_pos = target
				CBJamHazards.try_crush_incubator_at(state, target, events, "player")
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.ENEMY_KILLED,
					state.prev_player_pos,
					target,
					dir,
					killed_id
				))
				CBContractEffects.on_enemy_killed(state, events)
				if killed_arch == CBTypes.EnemyArchetype.LICH_AVATAR and state.stage == CBTypes.Stage.BOSS_FIGHT:
					var boss_tr: String = CBBossChoreographer.on_avatar_struck(state, events)
					return {
						"valid_turn": true,
						"events": events,
						"transition": boss_tr,
						"newly_primed_blasts": newly_primed_blasts,
						"new_dangerous_telegraph": false,
						"skip_world_step": true,
					}
				if state.stage == CBTypes.Stage.TUTORIAL and tutorial != null:
					tutorial.on_enemy_killed(state, events)
				var post_kill_transition: String = _handle_tile_triggers(state, target, pacing, events, tutorial, newly_primed_blasts)
				if post_kill_transition != "":
					return {
						"valid_turn": true,
						"events": events,
						"transition": post_kill_transition,
						"newly_primed_blasts": newly_primed_blasts,
						"new_dangerous_telegraph": false,
					}
		else:
			state.turn_index += 1
			var old_pos: Vector2i = state.player_pos
			state.prev_player_pos = old_pos
			state.player_pos = target
			state.last_move_dir = dir
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.PLAYER_STEP,
				old_pos,
				target,
				dir
			))
			CBJamHazards.try_crush_incubator_at(state, target, events, "player")

			if state.pending_lich_move != null and state.pending_lich_move.move == CBTypes.LichMove.SUMMON_RARE_ENEMY:
				if state.pending_lich_move.target_a == target:
					var was_cd1_sum: bool = state.pending_lich_move.countdown <= 1
					state.pending_lich_move = null
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.SUMMON_BLOCKED,
						target,
						target,
						dir,
						-1,
						CBTypes.CauseId.NONE,
						CBLichTaunts.get_special("SUMMON_BLOCKED"),
						{"was_cd1": was_cd1_sum}
					))
			elif state.pending_lich_move != null and state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS:
				if state.pending_lich_move.target_a == target or state.pending_lich_move.target_b == target:
					var was_cd1_sw: bool = state.pending_lich_move.countdown <= 1
					state.pending_lich_move = null
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.SWAP_BLOCKED,
						target,
						target,
						dir,
						-1,
						CBTypes.CauseId.NONE,
						CBLichTaunts.get_special("SWAP_BLOCKED"),
						{"was_cd1": was_cd1_sw}
					))
			elif state.pending_lich_move != null and (
				state.pending_lich_move.move == CBTypes.LichMove.PLACE_TRAP
				or state.pending_lich_move.move == CBTypes.LichMove.COMPLEX_TRAP
			):
				if state.pending_lich_move.target_a == target:
					var was_cd1_tr: bool = state.pending_lich_move.countdown <= 1
					state.pending_lich_move = null
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.TRAP_BLOCKED,
						target,
						target,
						dir,
						-1,
						CBTypes.CauseId.NONE,
						CBLichTaunts.get_special("TRAP_BLOCKED"),
						{"was_cd1": was_cd1_tr}
					))

			var step_transition: String = _handle_tile_triggers(state, target, pacing, events, tutorial, newly_primed_blasts)
			if step_transition != "":
				return {
					"valid_turn": true,
					"events": events,
					"transition": step_transition,
					"newly_primed_blasts": newly_primed_blasts,
					"new_dangerous_telegraph": false,
				}
			if state.stage == CBTypes.Stage.TUTORIAL and tutorial != null:
				tutorial.on_player_moved(state, events)

	return {
		"valid_turn": true,
		"events": events,
		"transition": "",
		"newly_primed_blasts": newly_primed_blasts,
		"new_dangerous_telegraph": new_dangerous_telegraph,
	}


static func step_world(
	state: CBWorldState,
	pacing: CBPacingProfile,
	tutorial: CBTutorialScript,
	player_events: Array[CBTypes.TurnEvent] = [],
	newly_primed_blasts: Dictionary = {},
	initial_new_danger: bool = false,
	scenario: CBTransitionScenario = null
) -> Dictionary:
	var events: Array[CBTypes.TurnEvent] = player_events.duplicate()
	var new_dangerous_telegraph: bool = initial_new_danger
	var lich_executed_this_turn: bool = false
	var shifted_enemy_ids: Dictionary = {}
	var scenario_collapse_transition: String = ""

	# Phase 1.5: Tectonic floor moves (SHIFT_ROW, COMPRESS_ARENA, SPLIT_TEAR, and tectonic COMPOSITE_ACT run BEFORE Enemies)
	if state.player_hp > 0 and state.pending_lich_move != null and _is_tectonic_move(state.pending_lich_move):
		var hp_before_tect: int = state.player_hp
		var grid_before_tect: int = state.grid.size()
		var ev_count_before_tect: int = events.size()
		var tect_mv: CBTypes.PendingLichMove = state.pending_lich_move
		state.pending_lich_move = null
		state.turns_since_lich = 0
		state.last_lich_move = tect_mv.move
		lich_executed_this_turn = true
		print("[LICH_CAUSE] stage=%d round=%d turn=%d cause=%s move=%s a=%s b=%s" % [
			int(state.stage),
			state.round_index,
			state.turn_index,
			CBTypes.cause_name(tect_mv.cause_id),
			CBTypes.move_name(tect_mv.move),
			str(tect_mv.target_a),
			str(tect_mv.target_b),
		])
		if tect_mv.move == CBTypes.LichMove.SHIFT_ROW:
			if _execute_shift_row(state, tect_mv, pacing, events, shifted_enemy_ids, newly_primed_blasts):
				new_dangerous_telegraph = true
		elif tect_mv.move == CBTypes.LichMove.SPLIT_TEAR:
			if _execute_split_tear(state, tect_mv, pacing, events, shifted_enemy_ids, newly_primed_blasts):
				new_dangerous_telegraph = true
		elif tect_mv.move == CBTypes.LichMove.COMPOSITE_ACT:
			if _execute_composite_act(state, tect_mv, pacing, events, tutorial, shifted_enemy_ids, newly_primed_blasts):
				new_dangerous_telegraph = true
		else:
			_execute_compress_arena(state, tect_mv, pacing, events, shifted_enemy_ids, newly_primed_blasts)
		if scenario != null and scenario.fall_completes_scenario and (state.player_hp < hp_before_tect or not state.grid.has(state.player_pos)):
			scenario_collapse_transition = _intercept_collapse_fall(state, events, ev_count_before_tect, hp_before_tect, grid_before_tect)
		if not state.queued_lich_moves.is_empty():
			state.lich_cooldown = 0
		# v1.9.7: ON_GAME tempo is governed by CBLichMind Gate 1 (no hard base_cd metronome)

	# Phase 2: Enemies turn (STALKER, CHARGER, LEAPER, SENTINEL) + universal obstacle destruction + Friendly Fire & knockback
	if state.player_hp > 0:
		var snapshot: Array[CBTypes.EnemyState] = state.enemies.duplicate()
		for enemy: CBTypes.EnemyState in snapshot:
			if enemy.hp <= 0 or not state.enemies.has(enemy):
				continue
			if enemy.just_spawned:
				enemy.just_spawned = false
				continue
			enemy.turns_alive += 1
			if shifted_enemy_ids.has(enemy.id):
				continue
			if enemy.archetype == CBTypes.EnemyArchetype.LICH_AVATAR:
				continue

			if enemy.has_telegraph:
				if enemy.archetype == CBTypes.EnemyArchetype.CHARGER:
					var charge_cells: Array[Vector2i] = enemy.telegraph_cells.duplicate()
					var charge_dir: Vector2i = enemy.telegraph_dir
					enemy.has_telegraph = false
					enemy.telegraph_cells.clear()
					enemy.telegraph_target = Vector2i.ZERO
					enemy.telegraph_dir = Vector2i.ZERO
					for step_cell: Vector2i in charge_cells:
						if step_cell == state.player_pos:
							state.player_hp -= 1
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.PLAYER_DAMAGED,
								step_cell,
								step_cell,
								charge_dir,
								enemy.id
							))
							break
						if not state.grid.has(step_cell):
							var fall_from: Vector2i = enemy.pos
							enemy.hp = 0
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_FELL_ABYSS,
								fall_from,
								step_cell,
								charge_dir,
								enemy.id
							))
							break
						if state.get_tile(step_cell) == int(CBTypes.TileType.TREE):
							_destroy_obstacle_at(state, step_cell, charge_dir, enemy.id, events)
							break
						var ff_c: CBTypes.EnemyState = state.get_enemy_at(step_cell)
						if ff_c != null and ff_c.id != enemy.id:
							var ff_c_res: Dictionary = _apply_enemy_friendly_fire(state, enemy, ff_c, charge_dir, newly_primed_blasts, events)
							if bool(ff_c_res["new_danger"]):
								new_dangerous_telegraph = true
							if not bool(ff_c_res["cell_freed"]):
								break
						if not state.is_cell_free_for_actor(step_cell):
							break
						var old_c: Vector2i = enemy.pos
						enemy.pos = step_cell
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_MOVED,
							old_c,
							step_cell,
							charge_dir,
							enemy.id,
							CBTypes.CauseId.NONE,
							"",
							{"lunge": true}
						))
						if step_cell == state.prev_player_pos and state.prev_player_pos != state.player_pos:
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.CLOSE_CALL,
								step_cell,
								step_cell,
								charge_dir,
								enemy.id
							))
						var charge_trap: Dictionary = _trigger_enemy_tile_traps(state, enemy, newly_primed_blasts, events)
						if bool(charge_trap["new_danger"]):
							new_dangerous_telegraph = true
						if bool(charge_trap["hit"]):
							break
				elif enemy.archetype == CBTypes.EnemyArchetype.LEAPER:
					var land_pos: Vector2i = enemy.telegraph_target
					var ldir: Vector2i = enemy.telegraph_dir
					enemy.has_telegraph = false
					enemy.telegraph_target = Vector2i.ZERO
					enemy.telegraph_cells.clear()
					enemy.telegraph_dir = Vector2i.ZERO
					if land_pos == state.player_pos:
						state.player_hp -= 1
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.PLAYER_DAMAGED,
							land_pos,
							land_pos,
							ldir,
							enemy.id
						))
					elif not state.grid.has(land_pos):
						var leap_from: Vector2i = enemy.pos
						enemy.hp = 0
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_FELL_ABYSS,
							leap_from,
							land_pos,
							ldir,
							enemy.id
						))
					else:
						if state.get_tile(land_pos) == int(CBTypes.TileType.TREE):
							_destroy_obstacle_at(state, land_pos, ldir, enemy.id, events)
						var ff_l: CBTypes.EnemyState = state.get_enemy_at(land_pos)
						if ff_l != null and ff_l.id != enemy.id:
							var kb_l: Vector2i = _calc_knockback_dir(enemy.pos, land_pos)
							var ff_l_res: Dictionary = _apply_enemy_friendly_fire(state, enemy, ff_l, kb_l, newly_primed_blasts, events)
							if bool(ff_l_res["new_danger"]):
								new_dangerous_telegraph = true
						if state.is_cell_free_for_actor(land_pos):
							var old_l_pos: Vector2i = enemy.pos
							enemy.pos = land_pos
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_MOVED,
								old_l_pos,
								land_pos,
								ldir,
								enemy.id,
								CBTypes.CauseId.NONE,
								"",
								{"lunge": true, "leap": true}
							))
							if land_pos == state.prev_player_pos and state.prev_player_pos != state.player_pos:
								events.append(CBTypes.TurnEvent.new(
									CBTypes.EventType.CLOSE_CALL,
									land_pos,
									land_pos,
									ldir,
									enemy.id
								))
							var leap_trap: Dictionary = _trigger_enemy_tile_traps(state, enemy, newly_primed_blasts, events)
							if bool(leap_trap["new_danger"]):
								new_dangerous_telegraph = true
				elif enemy.archetype == CBTypes.EnemyArchetype.SENTINEL:
					var cleave_cells: Array[Vector2i] = enemy.telegraph_cells.duplicate()
					var strike_target: Vector2i = enemy.telegraph_target
					enemy.has_telegraph = false
					enemy.telegraph_target = Vector2i.ZERO
					enemy.telegraph_cells.clear()
					enemy.telegraph_dir = Vector2i.ZERO
					var hit_player_cleave: bool = false
					for cc: Vector2i in cleave_cells:
						if cc == state.player_pos:
							hit_player_cleave = true
							state.player_hp -= 1
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.PLAYER_DAMAGED,
								cc,
								cc,
								cc - enemy.pos,
								enemy.id
							))
						elif state.grid.has(cc) and state.get_tile(cc) == int(CBTypes.TileType.TREE):
							_destroy_obstacle_at(state, cc, cc - enemy.pos, enemy.id, events)
						elif state.grid.has(cc) and state.get_tile(cc) == int(CBTypes.TileType.BLAST_TRAP):
							if _prime_blast_trap_at(state, cc, 1, newly_primed_blasts, events):
								new_dangerous_telegraph = true
						else:
							var ff_s: CBTypes.EnemyState = state.get_enemy_at(cc)
							if ff_s != null and ff_s.id != enemy.id:
								var ff_s_res: Dictionary = _apply_enemy_friendly_fire(state, enemy, ff_s, cc - enemy.pos, newly_primed_blasts, events)
								if bool(ff_s_res["new_danger"]):
									new_dangerous_telegraph = true
					if not hit_player_cleave and state.is_cell_free_for_actor(strike_target):
						var old_s_pos: Vector2i = enemy.pos
						enemy.pos = strike_target
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_MOVED,
							old_s_pos,
							strike_target,
							strike_target - old_s_pos,
							enemy.id,
							CBTypes.CauseId.NONE,
							"",
							{"lunge": true, "cleave": true}
						))
						if strike_target == state.prev_player_pos and state.prev_player_pos != state.player_pos:
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.CLOSE_CALL,
								strike_target,
								strike_target,
								strike_target - old_s_pos,
								enemy.id
							))
						var sent_trap: Dictionary = _trigger_enemy_tile_traps(state, enemy, newly_primed_blasts, events)
						if bool(sent_trap["new_danger"]):
							new_dangerous_telegraph = true
				else:
					var strike_pos: Vector2i = enemy.telegraph_target
					enemy.has_telegraph = false
					enemy.telegraph_target = Vector2i.ZERO
					enemy.telegraph_cells.clear()
					enemy.telegraph_dir = Vector2i.ZERO
					if state.player_pos == strike_pos:
						state.player_hp -= 1
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.PLAYER_DAMAGED,
							strike_pos,
							strike_pos,
							Vector2i.ZERO,
							enemy.id
						))
					elif state.grid.has(strike_pos) and state.get_tile(strike_pos) == int(CBTypes.TileType.TREE):
						_destroy_obstacle_at(state, strike_pos, strike_pos - enemy.pos, enemy.id, events)
					else:
						var ff_st: CBTypes.EnemyState = state.get_enemy_at(strike_pos)
						if ff_st != null and ff_st.id != enemy.id:
							var ff_st_res: Dictionary = _apply_enemy_friendly_fire(state, enemy, ff_st, strike_pos - enemy.pos, newly_primed_blasts, events)
							if bool(ff_st_res["new_danger"]):
								new_dangerous_telegraph = true
						if state.is_cell_free_for_actor(strike_pos):
							var old_e_pos: Vector2i = enemy.pos
							enemy.pos = strike_pos
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_MOVED,
								old_e_pos,
								strike_pos,
								strike_pos - old_e_pos,
								enemy.id,
								CBTypes.CauseId.NONE,
								"",
								{"lunge": true}
							))
							if strike_pos == state.prev_player_pos and state.prev_player_pos != state.player_pos:
								events.append(CBTypes.TurnEvent.new(
									CBTypes.EventType.CLOSE_CALL,
									strike_pos,
									strike_pos,
									strike_pos - old_e_pos,
									enemy.id
								))
							var st_trap: Dictionary = _trigger_enemy_tile_traps(state, enemy, newly_primed_blasts, events)
							if bool(st_trap["new_danger"]):
								new_dangerous_telegraph = true
			else:
				if enemy.archetype == CBTypes.EnemyArchetype.CHARGER:
					var charge_info: Dictionary = _try_build_charger_telegraph(state, enemy)
					if bool(charge_info.get("ok", false)):
						var cells: Array[Vector2i] = charge_info["cells"] as Array[Vector2i]
						var cdir: Vector2i = charge_info["dir"] as Vector2i
						enemy.has_telegraph = true
						enemy.telegraph_dir = cdir
						enemy.telegraph_cells = cells
						enemy.telegraph_target = cells[0]
						new_dangerous_telegraph = true
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_TELEGRAPHED,
							enemy.pos,
							cells[0],
							cdir,
							enemy.id,
							CBTypes.CauseId.NONE,
							"",
							{"cells": cells}
						))
					else:
						var next_c: Vector2i = _pick_enemy_step(state, enemy)
						if next_c != enemy.pos:
							var old_c_step: Vector2i = enemy.pos
							enemy.pos = next_c
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_MOVED,
								old_c_step,
								next_c,
								next_c - old_c_step,
								enemy.id,
								CBTypes.CauseId.NONE,
								"",
								{"lunge": false}
							))
							var ch_step_trap: Dictionary = _trigger_enemy_tile_traps(state, enemy, newly_primed_blasts, events)
							if bool(ch_step_trap["new_danger"]):
								new_dangerous_telegraph = true
				elif enemy.archetype == CBTypes.EnemyArchetype.LEAPER:
					var diff_l: Vector2i = state.player_pos - enemy.pos
					var dist_l: int = CBTypes.manhattan(enemy.pos, state.player_pos)
					if dist_l >= 1 and dist_l <= 2:
						var l_dir := Vector2i(signi(diff_l.x), signi(diff_l.y))
						enemy.has_telegraph = true
						enemy.telegraph_target = state.player_pos
						enemy.telegraph_cells = [state.player_pos]
						enemy.telegraph_dir = l_dir
						new_dangerous_telegraph = true
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_TELEGRAPHED,
							enemy.pos,
							state.player_pos,
							l_dir,
							enemy.id,
							CBTypes.CauseId.NONE,
							"",
							{"cells": [state.player_pos], "archetype": int(enemy.archetype)}
						))
					else:
						var next_l: Vector2i = _pick_enemy_step(state, enemy)
						if next_l != enemy.pos:
							var old_l_step: Vector2i = enemy.pos
							enemy.pos = next_l
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_MOVED,
								old_l_step,
								next_l,
								next_l - old_l_step,
								enemy.id,
								CBTypes.CauseId.NONE,
								"",
								{"lunge": false}
							))
							var lp_step_trap: Dictionary = _trigger_enemy_tile_traps(state, enemy, newly_primed_blasts, events)
							if bool(lp_step_trap["new_danger"]):
								new_dangerous_telegraph = true
				elif enemy.archetype == CBTypes.EnemyArchetype.SENTINEL:
					var dist_s: int = CBTypes.manhattan(enemy.pos, state.player_pos)
					var sentinel_reach: bool = dist_s == 1
					if (
						not sentinel_reach
						and state.rules.enemy_reach_bonus > 0
						and dist_s <= 1 + state.rules.enemy_reach_bonus
					):
						sentinel_reach = _has_clear_orthogonal_line(state, enemy.pos, state.player_pos)
					if sentinel_reach:
						var cleave_targets: Array[Vector2i] = []
						for sd: Vector2i in CBTypes.DIRS:
							var sc: Vector2i = enemy.pos + sd
							if state.grid.has(sc) and state.get_tile(sc) != int(CBTypes.TileType.WALL):
								cleave_targets.append(sc)
						if dist_s > 1 and not cleave_targets.has(state.player_pos):
							cleave_targets.append(state.player_pos)
						var s_dir: Vector2i = state.player_pos - enemy.pos
						enemy.has_telegraph = true
						enemy.telegraph_target = state.player_pos
						enemy.telegraph_cells = cleave_targets
						enemy.telegraph_dir = s_dir
						new_dangerous_telegraph = true
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_TELEGRAPHED,
							enemy.pos,
							state.player_pos,
							s_dir,
							enemy.id,
							CBTypes.CauseId.NONE,
							"",
							{"cells": cleave_targets, "archetype": int(enemy.archetype)}
						))
					else:
						var next_s: Vector2i = _pick_enemy_step(state, enemy)
						if next_s != enemy.pos:
							var old_s_step: Vector2i = enemy.pos
							enemy.pos = next_s
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_MOVED,
								old_s_step,
								next_s,
								next_s - old_s_step,
								enemy.id,
								CBTypes.CauseId.NONE,
								"",
								{"lunge": false}
							))
							var se_step_trap: Dictionary = _trigger_enemy_tile_traps(state, enemy, newly_primed_blasts, events)
							if bool(se_step_trap["new_danger"]):
								new_dangerous_telegraph = true
				else:
					var dist: int = CBTypes.manhattan(enemy.pos, state.player_pos)
					var stalker_reach: bool = dist == 1
					if (
						not stalker_reach
						and state.rules.enemy_reach_bonus > 0
						and dist <= 1 + state.rules.enemy_reach_bonus
					):
						stalker_reach = _has_clear_orthogonal_line(state, enemy.pos, state.player_pos)
					if stalker_reach:
						var sdir: Vector2i = state.player_pos - enemy.pos
						enemy.has_telegraph = true
						enemy.telegraph_target = state.player_pos
						enemy.telegraph_cells = [state.player_pos]
						enemy.telegraph_dir = sdir
						new_dangerous_telegraph = true
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_TELEGRAPHED,
							enemy.pos,
							state.player_pos,
							sdir,
							enemy.id
						))
					else:
						var next_step: Vector2i = _pick_enemy_step(state, enemy)
						if next_step != enemy.pos:
							var old_pos_e: Vector2i = enemy.pos
							enemy.pos = next_step
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_MOVED,
								old_pos_e,
								next_step,
								next_step - old_pos_e,
								enemy.id,
								CBTypes.CauseId.NONE,
								"",
								{"lunge": false}
							))
							var st_step_trap: Dictionary = _trigger_enemy_tile_traps(state, enemy, newly_primed_blasts, events)
							if bool(st_step_trap["new_danger"]):
								new_dangerous_telegraph = true

		# Prune enemies defeated during Phase 2 in a single pass
		for ei_prune: int in range(state.enemies.size() - 1, -1, -1):
			if state.enemies[ei_prune].hp <= 0:
				state.enemies.remove_at(ei_prune)

	# Phase 2.5: Primed BLAST_TRAP tick & chain detonation
	if state.player_hp > 0 and not state.primed_blasts.is_empty():
		if _resolve_primed_blasts(state, newly_primed_blasts, events):
			new_dangerous_telegraph = true

	# Phase 2.5: v1.12.0 jam hazards (Incubator countdown & Ricochet jump)
	if state.player_hp > 0 and state.stage == CBTypes.Stage.ON_GAME:
		CBJamHazards.tick_hazards(state, events)

	# Advance active chasm age before Phase 3 so a newly torn chasm starts at age=0
	if state.player_hp > 0 and state.chasm_active:
		state.chasm_age += 1

	# Phase 3: Execute remaining pending Lich move from previous turn (only if player survived Phase 2/2.5 & not already executed in Phase 1.5)
	if state.player_hp > 0 and state.stage == CBTypes.Stage.BOSS_FIGHT:
		var remaining_boss_tels: Array[CBTypes.PendingLichMove] = []
		for bmv: CBTypes.PendingLichMove in state.boss_active_telegraphs:
			if bmv.countdown <= 1:
				if CBBossChoreographer.execute_boss_move(state, bmv, events, newly_primed_blasts):
					new_dangerous_telegraph = true
			else:
				bmv.countdown -= 1
				remaining_boss_tels.append(bmv)
				if bmv.countdown == 1 and CBTypes.is_dangerous_move(bmv.move):
					new_dangerous_telegraph = true
		state.boss_active_telegraphs = remaining_boss_tels
	elif state.player_hp > 0 and not lich_executed_this_turn:
		if state.pending_lich_move != null:
			if state.pending_lich_move.countdown > 1:
				state.pending_lich_move.countdown -= 1
				state.turns_since_lich = 0
			else:
				var hp_before_p3: int = state.player_hp
				var grid_before_p3: int = state.grid.size()
				var ev_count_before_p3: int = events.size()
				var mv: CBTypes.PendingLichMove = state.pending_lich_move
				state.pending_lich_move = null
				state.turns_since_lich = 0
				state.last_lich_move = mv.move
				print("[LICH_CAUSE] stage=%d round=%d turn=%d cause=%s move=%s a=%s b=%s" % [
					int(state.stage),
					state.round_index,
					state.turn_index,
					CBTypes.cause_name(mv.cause_id),
					CBTypes.move_name(mv.move),
					str(mv.target_a),
					str(mv.target_b),
				])
				if _execute_lich_move(state, mv, pacing, events, tutorial, newly_primed_blasts):
					new_dangerous_telegraph = true
				if scenario != null and scenario.fall_completes_scenario and (state.player_hp < hp_before_p3 or not state.grid.has(state.player_pos)):
					scenario_collapse_transition = _intercept_collapse_fall(state, events, ev_count_before_p3, hp_before_p3, grid_before_p3)
				if bool(mv.params.get("zero_dodge_overexert", false)):
					var overexert_cd: int = state.mind.config.zero_dodge_penalty_cd if state.mind.config != null else 2
					state.mind.lich_stun_turns = maxi(state.mind.lich_stun_turns, overexert_cd)
					state.mind.stress = clampf(state.mind.stress + 0.35, 0.0, 1.0)
					state.mind.mood = CBLichMind.Mood.OBSERVE
					state.mind.mood_hold_turns = 2
				if not state.queued_lich_moves.is_empty():
					state.lich_cooldown = 0
				# v1.9.7: ON_GAME tempo is governed by CBLichMind Gate 1 (attention + lich_stun_turns), no hard base_cd metronome
		else:
			state.turns_since_lich += 1
			if state.lich_cooldown > 0:
				state.lich_cooldown -= 1

	# Phase 3.5: Sliding window sync (distant crumble & frontier growth AFTER Lich & Enemy execution)
	if state.player_hp > 0 and state.stage == CBTypes.Stage.ON_GAME:
		_apply_window_shift_if_needed(state, pacing, events)
		_update_goal_progress(state)
		CBContractEffects.tick_landscape_effects(state, state.prev_player_pos, events)
		CBContractEffects.tick_glitch_effects(state, events)
		if state.rules.signed_contracts.size() > 1:
			CBForestBuilder._prune_unreachable_cells_for_connectivity(state)

	# Contract hooks: Close-Call tempo, Counterplay (stun/CD/backfire), Abyss heal
	if state.player_hp > 0 and state.stage == CBTypes.Stage.ON_GAME:
		_apply_contract_turn_hooks(state, events)
		if state.active_ricochet != null:
			CBJamHazards.reconcile_ricochet_geometry(state, events)

	if not scenario_collapse_transition.is_empty():
		return {
			"events": events,
			"transition": scenario_collapse_transition,
			"new_dangerous_telegraph": false,
		}

	# Phase 4: Plan next Lich move (only if player is alive)
	if state.player_hp > 0:
		if state.stage == CBTypes.Stage.ON_GAME:
			state.mind.observe_turn(state, events)
		if state.stage == CBTypes.Stage.TUTORIAL and tutorial != null:
			var next_tut_mv: CBTypes.PendingLichMove = tutorial.evaluate_lich(state)
			if next_tut_mv != null:
				state.pending_lich_move = next_tut_mv
				if CBTypes.is_dangerous_move(next_tut_mv.move):
					new_dangerous_telegraph = true
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.LICH_TELEGRAPHED,
					next_tut_mv.target_a,
					next_tut_mv.target_b,
					next_tut_mv.dir,
					-1,
					next_tut_mv.cause_id,
					tutorial.get_taunt_for_telegraph(state, next_tut_mv)
				))
		elif state.stage == CBTypes.Stage.BOSS_FIGHT:
			if CBBossChoreographer.advance_turn(state, events):
				new_dangerous_telegraph = true
		elif state.stage == CBTypes.Stage.SCRIPTED_SCENARIO and scenario != null:
			if scenario.evaluate_step(state, events):
				new_dangerous_telegraph = true
		elif state.stage == CBTypes.Stage.ON_GAME and state.pending_lich_move == null:
			if state.turns_since_progress >= pacing.stall_pressure_turns and state.lich_cooldown > 1:
				state.lich_cooldown = 1
			var next_mv: CBTypes.PendingLichMove = null
			if not state.queued_lich_moves.is_empty():
				var cur_dists: Dictionary = CBForestBuilder.bfs_distances(state.grid, state.player_pos)
				if CBLichCausality.is_strictly_trapped(state, pacing, cur_dists):
					state.queued_lich_moves.clear()
				else:
					while not state.queued_lich_moves.is_empty():
						var qmv: CBTypes.PendingLichMove = state.queued_lich_moves[0]
						state.queued_lich_moves.remove_at(0)
						if qmv.params.has("deferred_builder"):
							var resolved_q: CBTypes.PendingLichMove = CBLichAbilities.resolve_deferred_move(state, qmv)
							if resolved_q != null:
								next_mv = resolved_q
								break
						elif CBLichAbilities.resync_pending_move_for_grid(state, qmv):
							next_mv = qmv
							break
			if next_mv == null:
				next_mv = CBLichCausality.evaluate(state, pacing, events)
				print("[LICH_MIND] round=%d turn=%d mood=%s tempo=%s attn=%.0f opp=%.2f intent=%s pick=%s(%.2f)" % [
					state.round_index,
					state.turn_index,
					CBLichMind.mood_name(state.mind.mood),
					CBLichMind.tempo_state_name(state.mind.tempo_state),
					state.mind.attention,
					state.mind.last_best_opp,
					state.mind.player_intent,
					state.mind.last_chosen_label,
					state.mind.last_chosen_score,
				])
			if next_mv != null:
				state.pending_lich_move = next_mv
				if CBTypes.is_dangerous_move(next_mv.move):
					new_dangerous_telegraph = true
				var bark_cd: int = state.mind.config.bark_cooldown_turns if state.mind.config != null else 3
				var is_high_prio: bool = (
					next_mv.cause_id == CBTypes.CauseId.CAUSE_TRAPPED
					or state.mind.pending_high_prio_taunt
					or bool(next_mv.params.get("restore_window", false))
					or bool(next_mv.params.get("expand_chasm", false))
					or next_mv.move == CBTypes.LichMove.SPLIT_TEAR
				)
				state.mind.pending_high_prio_taunt = false
				var taunt_text: String = ""
				if is_high_prio or state.mind.turns_since_bark >= bark_cd:
					taunt_text = CBLichTaunts.get_for_cause(next_mv.cause_id, state.turn_index)
					if not state.mind.pending_reasoning_taunt.is_empty():
						taunt_text = state.mind.pending_reasoning_taunt
						state.mind.pending_reasoning_taunt = ""
					elif bool(next_mv.params.get("restore_window", false)):
						taunt_text = CBLichTaunts.get_special("ABYSS_SLAM")
					elif bool(next_mv.params.get("expand_chasm", false)):
						taunt_text = CBLichTaunts.get_special("ABYSS_WIDEN")
					elif next_mv.move == CBTypes.LichMove.SPLIT_TEAR:
						taunt_text = CBLichTaunts.get_special("SPLIT_APART")
					elif next_mv.cause_id == CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL and state.turns_since_progress >= pacing.stall_pressure_turns:
						taunt_text = CBLichTaunts.get_special("STALL_PRESSURE")
					if not taunt_text.is_empty():
						state.mind.turns_since_bark = 0
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.LICH_TELEGRAPHED,
					next_mv.target_a,
					next_mv.target_b,
					next_mv.dir,
					-1,
					next_mv.cause_id,
					taunt_text
				))
			elif not state.mind.pending_reasoning_taunt.is_empty():
				var obs_taunt: String = state.mind.pending_reasoning_taunt
				state.mind.pending_reasoning_taunt = ""
				var bark_cd2: int = state.mind.config.bark_cooldown_turns if state.mind.config != null else 3
				if state.mind.turns_since_bark >= bark_cd2:
					state.mind.turns_since_bark = 0
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.LICH_TELEGRAPHED,
						state.player_pos,
						state.player_pos,
						Vector2i.ZERO,
						-1,
						CBTypes.CauseId.CAUSE_MIND_TACTIC,
						obs_taunt
					))

	# Phase 5: Death check
	var end_transition: String = ""
	if state.player_hp <= 0:
		if state.stage == CBTypes.Stage.TUTORIAL and tutorial != null:
			tutorial.reset_current_etude_on_death(state, events)
			new_dangerous_telegraph = false
		elif state.stage == CBTypes.Stage.INTERMISSION_FIELD:
			state.player_hp = state.player_max_hp
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.LICH_TAUNT,
				state.player_pos,
				Vector2i.ZERO,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.NONE,
				CBLichTaunts.get_special("TUTORIAL_RETRY")
			))
		elif state.stage == CBTypes.Stage.BOSS_FIGHT:
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.PLAYER_DIED,
				state.player_pos,
				state.player_pos,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.CAUSE_BOSS_PHASE,
				"Падение... но контракт ещё держит тебя."
			))
			end_transition = "BOSS_CHECKPOINT_RESPAWN"
			new_dangerous_telegraph = false
		elif state.stage == CBTypes.Stage.SCRIPTED_SCENARIO:
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.PLAYER_DIED,
				state.player_pos,
				state.player_pos,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.NONE,
				CBLichTaunts.get_special("PLAYER_DIED")
			))
			end_transition = "RESTART_SCENARIO"
			new_dangerous_telegraph = false
		else:
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.PLAYER_DIED,
				state.player_pos,
				state.player_pos,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.NONE,
				CBLichTaunts.get_special("PLAYER_DIED")
			))
			end_transition = "RESPAWN_ROUND"
			new_dangerous_telegraph = false

	return {
		"events": events,
		"transition": end_transition,
		"new_dangerous_telegraph": new_dangerous_telegraph,
	}


static func _apply_window_shift_if_needed(
	state: CBWorldState,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent]
) -> void:
	var dx: int = state.player_pos.x - state.window_center.x
	var dy: int = state.player_pos.y - state.window_center.y
	var shift := Vector2i.ZERO
	if absi(dx) > pacing.window_deadzone:
		shift.x = signi(dx) * pacing.window_shift_step
	if absi(dy) > pacing.window_deadzone:
		shift.y = signi(dy) * pacing.window_shift_step
	if shift == Vector2i.ZERO:
		return

	state.window_center += shift
	var delta_map: Dictionary = CBForestBuilder.sync_window_around_center(
		state,
		pacing,
		state.round_index * 1000 + state.turn_index
	)

	var crumbled: Array[Vector2i] = delta_map["crumbled"] as Array[Vector2i]
	var grown: Array[Vector2i] = delta_map["grown"] as Array[Vector2i]
	var fell_enemies: Array[CBTypes.EnemyState] = delta_map["fell_enemies"] as Array[CBTypes.EnemyState]
	var repaired_trees: Array[Vector2i] = delta_map.get("repaired_trees", []) as Array[Vector2i]

	if state.pending_lich_move != null and not CBLichCausality.is_move_connectivity_safe(state, state.pending_lich_move):
		state.pending_lich_move = null

	for rt: Vector2i in repaired_trees:
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.OBSTACLE_DESTROYED,
			rt,
			rt,
			shift,
			-1,
			CBTypes.CauseId.NONE,
			"",
			{"connectivity_repair": true}
		))

	if not crumbled.is_empty():
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.TILES_CRUMBLED,
			state.window_center,
			state.window_center,
			shift,
			-1,
			CBTypes.CauseId.NONE,
			"",
			{"cells": crumbled}
		))
	if not grown.is_empty():
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.TILES_GROWN,
			state.window_center,
			state.window_center,
			shift,
			-1,
			CBTypes.CauseId.NONE,
			"",
			{"cells": grown}
		))
	for fell_e: CBTypes.EnemyState in fell_enemies:
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.ENEMY_FELL_ABYSS,
			fell_e.pos,
			fell_e.pos,
			shift,
			fell_e.id
		))
	_refresh_goal_bfs_baseline(state)


static func _update_goal_progress(state: CBWorldState) -> void:
	if not state.has_active_goal:
		return
	var dist: int = CBForestBuilder.compute_goal_distance(state)
	if dist < state.best_goal_bfs_dist:
		state.best_goal_bfs_dist = dist
		state.turns_since_progress = 0
	else:
		state.turns_since_progress += 1


static func _refresh_goal_bfs_baseline(state: CBWorldState) -> void:
	if not state.has_active_goal:
		return
	state.best_goal_bfs_dist = CBForestBuilder.compute_goal_distance(state)


static func _handle_tile_triggers(
	state: CBWorldState,
	pos: Vector2i,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent],
	tutorial: CBTutorialScript,
	newly_primed_blasts: Dictionary = {}
) -> String:
	var tile: int = state.get_tile(pos)
	match tile:
		CBTypes.TileType.SKIP_PORTAL:
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.PORTAL_ENTERED, pos, pos))
			return "SKIP_TUTORIAL"
		CBTypes.TileType.NEXT_ROUND_PORTAL:
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.PORTAL_ENTERED, pos, pos))
			if state.stage == CBTypes.Stage.SCRIPTED_SCENARIO:
				return "COMPLETE_SCENARIO"
			return "NEXT_ROUND"
		CBTypes.TileType.TUTORIAL_BEACON:
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BEACON_CLAIMED, pos, pos))
			if tutorial != null:
				tutorial.on_beacon_claimed(state, events)
		CBTypes.TileType.BOSS_BEACON:
			state.set_tile(pos, int(CBTypes.TileType.FLOOR))
			state.player_hp = mini(state.player_max_hp, state.player_hp + 1)
			state.boss_beacons_claimed += 1
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.BOSS_BEACON_HEAL,
				pos,
				pos,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.CAUSE_BOSS_PHASE,
				"",
				{"beacons_claimed": state.boss_beacons_claimed, "beacons_required": state.boss_beacons_required}
			))
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BEACON_CLAIMED, pos, pos))
		CBTypes.TileType.FOREST_BEACON:
			state.set_tile(pos, int(CBTypes.TileType.FLOOR))
			state.beacons_claimed += 1
			state.turns_since_progress = 0
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.BEACON_CLAIMED,
				pos,
				pos,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.NONE,
				"",
				{"beacons_claimed": state.beacons_claimed, "beacons_required": state.beacons_required}
			))
			if state.beacons_claimed < state.beacons_required:
				CBForestBuilder.spawn_distant_goal(
					state,
					pacing,
					CBTypes.TileType.FOREST_BEACON,
					state.round_index * 100 + state.turn_index
				)
			else:
				var portal_pos: Vector2i = CBForestBuilder.spawn_distant_goal(
					state,
					pacing,
					CBTypes.TileType.NEXT_ROUND_PORTAL,
					state.round_index * 100 + state.turn_index
				)
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.PORTAL_OPENED,
					portal_pos,
					portal_pos,
					Vector2i.ZERO,
					-1,
					CBTypes.CauseId.NONE,
					CBLichTaunts.get_special("PORTAL_OPENED")
				))
		CBTypes.TileType.SPARRING_RUNE:
			if state.stage == CBTypes.Stage.INTERMISSION_FIELD and state.enemies.is_empty():
				var spawn_pos := Vector2i(0, -1)
				if not state.is_cell_free_for_actor(spawn_pos):
					spawn_pos = Vector2i(-1, 0)
				if state.is_cell_free_for_actor(spawn_pos):
					var spawned: CBTypes.EnemyState = state.add_enemy(spawn_pos, 2 + state.rules.enemy_hp_bonus, true)
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.ENEMY_SUMMONED,
						spawn_pos,
						spawn_pos,
						Vector2i.ZERO,
						spawned.id,
						CBTypes.CauseId.NONE,
						CBLichTaunts.get_special("SPARRING_SUMMON")
					))
		CBTypes.TileType.SPIKE_TRAP:
			state.set_tile(pos, int(CBTypes.TileType.FLOOR))
			state.player_hp -= 1
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.TRAP_TRIGGERED,
				pos,
				pos
			))
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.PLAYER_DAMAGED,
				pos,
				pos
			))
		CBTypes.TileType.BLAST_TRAP:
			_prime_blast_trap_at(state, pos, 2, newly_primed_blasts, events)
	return ""


static func _destroy_obstacle_at(
	state: CBWorldState,
	cell: Vector2i,
	dir: Vector2i,
	enemy_id: int,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if not state.grid.has(cell) or state.get_tile(cell) != int(CBTypes.TileType.TREE):
		return false
	state.set_tile(cell, int(CBTypes.TileType.FLOOR))
	if state.pending_lich_move != null:
		var mv: CBTypes.PendingLichMove = state.pending_lich_move
		if mv.move == CBTypes.LichMove.PUSH_TREE and mv.target_a == cell:
			state.pending_lich_move = null
		elif mv.move == CBTypes.LichMove.SWAP_BLOCKS and (mv.target_a == cell or mv.target_b == cell):
			state.pending_lich_move = null
	_refresh_goal_bfs_baseline(state)
	var has_taunt: bool = false
	for ev_old: CBTypes.TurnEvent in events:
		if ev_old.type == CBTypes.EventType.OBSTACLE_DESTROYED and not ev_old.taunt.is_empty():
			has_taunt = true
			break
	var taunt_txt: String = CBLichTaunts.get_special("OBSTACLE_SMASHED") if (enemy_id != -1 and not has_taunt and state.turn_index % 3 == 0) else ""
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.OBSTACLE_DESTROYED,
		cell,
		cell,
		dir,
		enemy_id,
		CBTypes.CauseId.NONE,
		taunt_txt
	))
	CBJamHazards.on_object_removed(state, cell, events)
	return true


static func _prime_blast_trap_at(
	state: CBWorldState,
	pos: Vector2i,
	fuse: int,
	newly_primed: Dictionary,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if not state.grid.has(pos) or state.get_tile(pos) != int(CBTypes.TileType.BLAST_TRAP):
		return false
	if state.primed_blasts.has(pos):
		return false
	state.primed_blasts[pos] = fuse
	newly_primed[pos] = true
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BLAST_TRAP_PRIMED,
		pos,
		pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.NONE,
		"",
		{"fuse": fuse}
	))
	return fuse <= 1


static func _trigger_enemy_tile_traps(
	state: CBWorldState,
	enemy: CBTypes.EnemyState,
	newly_primed: Dictionary,
	events: Array[CBTypes.TurnEvent]
) -> Dictionary:
	var tile_val: int = state.get_tile(enemy.pos)
	if tile_val == int(CBTypes.TileType.SPIKE_TRAP):
		var hit_spike: bool = _trigger_spike_trap_on_enemy(state, enemy, events)
		return {"hit": hit_spike, "new_danger": false}
	if tile_val == int(CBTypes.TileType.BLAST_TRAP):
		var danger_armed: bool = _prime_blast_trap_at(state, enemy.pos, 1, newly_primed, events)
		return {"hit": false, "new_danger": danger_armed}
	return {"hit": false, "new_danger": false}


static func _resolve_primed_blasts(
	state: CBWorldState,
	newly_primed: Dictionary,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	var became_danger: bool = false
	var detonate_queue: Array[Vector2i] = []
	var primed_keys: Array[Variant] = state.primed_blasts.keys()
	for key: Variant in primed_keys:
		var pos: Vector2i = key as Vector2i
		if not state.grid.has(pos):
			state.primed_blasts.erase(pos)
			continue
		if newly_primed.has(pos):
			continue
		var fuse: int = int(state.primed_blasts[pos]) - 1
		if fuse <= 0:
			detonate_queue.append(pos)
		else:
			state.primed_blasts[pos] = fuse
			if fuse == 1:
				became_danger = true

	var detonated_set: Dictionary = {}
	var player_hit_by_blast: bool = false
	var close_call_done: bool = false
	var q_head: int = 0
	while q_head < detonate_queue.size():
		var center: Vector2i = detonate_queue[q_head]
		q_head += 1
		if detonated_set.has(center):
			continue
		detonated_set[center] = true
		state.primed_blasts.erase(center)
		if state.grid.has(center) and state.get_tile(center) == int(CBTypes.TileType.BLAST_TRAP):
			state.set_tile(center, int(CBTypes.TileType.FLOOR))

		var blast_cells: Array[Vector2i] = []
		if state.grid.has(center):
			blast_cells.append(center)
		for bd: Vector2i in CBTypes.DIRS:
			var bn: Vector2i = center + bd
			if state.grid.has(bn):
				blast_cells.append(bn)

		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.BLAST_DETONATED,
			center,
			center,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_COMPLEX_TRAP,
			"",
			{"cells": blast_cells}
		))

		for bc: Vector2i in blast_cells:
			if bc == state.player_pos and not player_hit_by_blast:
				player_hit_by_blast = true
				state.player_hp -= 1
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.PLAYER_DAMAGED,
					bc,
					bc,
					bc - center,
					-1,
					CBTypes.CauseId.CAUSE_COMPLEX_TRAP
				))
			var hit_en: CBTypes.EnemyState = state.get_enemy_at(bc)
			if hit_en != null:
				hit_en.hp -= 1
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.ENEMY_HIT,
					bc,
					bc,
					bc - center,
					hit_en.id,
					CBTypes.CauseId.CAUSE_COMPLEX_TRAP,
					CBLichTaunts.get_special("BLAST_HIT_ENEMY"),
					{"hp": hit_en.hp, "max_hp": hit_en.max_hp}
				))
				if hit_en.hp <= 0:
					state.remove_enemy(hit_en)
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.ENEMY_KILLED,
						bc,
						bc,
						bc - center,
						hit_en.id
					))
			if state.grid.has(bc) and state.get_tile(bc) == int(CBTypes.TileType.TREE):
				_destroy_obstacle_at(state, bc, bc - center, -1, events)
			if bc != center and state.grid.has(bc):
				var bc_tile: int = state.get_tile(bc)
				if bc_tile == int(CBTypes.TileType.BLAST_TRAP) and not detonated_set.has(bc) and not detonate_queue.has(bc):
					detonate_queue.append(bc)
				elif bc_tile == int(CBTypes.TileType.SPIKE_TRAP):
					state.set_tile(bc, int(CBTypes.TileType.FLOOR))
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.TRAP_TRIGGERED,
						bc,
						bc,
						bc - center
					))
			if (
				not player_hit_by_blast
				and not close_call_done
				and bc == state.prev_player_pos
				and state.prev_player_pos != state.player_pos
			):
				close_call_done = true
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.CLOSE_CALL,
					bc,
					bc,
					bc - center
				))

	return became_danger


static func _trigger_spike_trap_on_enemy(
	state: CBWorldState,
	enemy: CBTypes.EnemyState,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if state.get_tile(enemy.pos) != int(CBTypes.TileType.SPIKE_TRAP):
		return false
	state.set_tile(enemy.pos, int(CBTypes.TileType.FLOOR))
	enemy.hp = maxi(0, enemy.hp - 1)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.TRAP_TRIGGERED,
		enemy.pos,
		enemy.pos,
		Vector2i.ZERO,
		enemy.id,
		CBTypes.CauseId.NONE,
		CBLichTaunts.get_special("TRAP_HIT_ENEMY")
	))
	if enemy.hp <= 0:
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.ENEMY_KILLED,
			enemy.pos,
			enemy.pos,
			Vector2i.ZERO,
			enemy.id
		))
	return true


static func _calc_knockback_dir(from_pos: Vector2i, to_pos: Vector2i) -> Vector2i:
	var diff: Vector2i = to_pos - from_pos
	if absi(diff.x) >= absi(diff.y):
		return Vector2i(signi(diff.x), 0) if diff.x != 0 else Vector2i(1, 0)
	return Vector2i(0, signi(diff.y))


static func _apply_enemy_friendly_fire(
	state: CBWorldState,
	attacker: CBTypes.EnemyState,
	victim: CBTypes.EnemyState,
	kb_dir: Vector2i,
	newly_primed_blasts: Dictionary,
	events: Array[CBTypes.TurnEvent]
) -> Dictionary:
	var dmg: int = state.rules.friendly_fire_damage
	if state.rules.friendly_fire_lethal:
		dmg = maxi(dmg, victim.hp)
	var victim_old_pos: Vector2i = victim.pos
	victim.hp = maxi(0, victim.hp - dmg)
	var killed: bool = (victim.hp <= 0)
	var fell_abyss: bool = false
	var new_danger: bool = false
	var cell_freed: bool = killed

	if not killed and kb_dir != Vector2i.ZERO:
		var dest: Vector2i = victim.pos + kb_dir
		if not state.grid.has(dest):
			victim.hp = 0
			killed = true
			fell_abyss = true
			cell_freed = true
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.ENEMY_FELL_ABYSS,
				victim_old_pos,
				dest,
				kb_dir,
				victim.id,
				CBTypes.CauseId.NONE,
				"",
				{"ff": true}
			))
		elif state.is_cell_free_for_actor(dest):
			victim.pos = dest
			victim.has_telegraph = false
			victim.telegraph_target = Vector2i.ZERO
			victim.telegraph_cells.clear()
			victim.telegraph_dir = Vector2i.ZERO
			cell_freed = true
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.ENEMY_MOVED,
				victim_old_pos,
				dest,
				kb_dir,
				victim.id,
				CBTypes.CauseId.NONE,
				"",
				{"knockback": true}
			))
			var kb_trap: Dictionary = _trigger_enemy_tile_traps(state, victim, newly_primed_blasts, events)
			if bool(kb_trap["new_danger"]):
				new_danger = true
			if victim.hp <= 0:
				killed = true

	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.ENEMY_FRIENDLY_FIRE,
		attacker.pos,
		victim_old_pos,
		kb_dir,
		victim.id,
		CBTypes.CauseId.NONE,
		CBLichTaunts.get_special("ENEMY_FRIENDLY_FIRE"),
		{
			"attacker_id": attacker.id,
			"victim_id": victim.id,
			"damage": dmg,
			"killed": killed,
			"knocked_to": victim.pos,
		}
	))

	if killed:
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.ENEMY_KILLED,
			victim.pos,
			victim.pos,
			kb_dir,
			victim.id,
			CBTypes.CauseId.NONE,
			"",
			{"cause": "FRIENDLY_FIRE_ABYSS" if fell_abyss else "FRIENDLY_FIRE"}
		))
		CBContractEffects.on_enemy_killed(state, events)
		if state.rules.heal_on_abyss_or_ff_kill:
			state.player_hp = mini(state.player_max_hp, state.player_hp + 1)

	return {"cell_freed": cell_freed, "new_danger": new_danger}


static func _apply_contract_turn_hooks(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	var saw_close_call: bool = false
	var saw_counterplay: bool = false
	var abyss_non_ff_kills: int = 0
	for ev: CBTypes.TurnEvent in events:
		if ev.type == CBTypes.EventType.CLOSE_CALL:
			saw_close_call = true
		elif (
			ev.type == CBTypes.EventType.SWAP_BLOCKED
			or ev.type == CBTypes.EventType.TRAP_BLOCKED
			or ev.type == CBTypes.EventType.SUMMON_BLOCKED
		):
			saw_counterplay = true
		elif ev.type == CBTypes.EventType.ENEMY_FELL_ABYSS and not bool(ev.extra.get("ff", false)):
			abyss_non_ff_kills += 1

	if saw_close_call and state.rules.close_call_clears_cooldown_bonus:
		state.lich_cooldown += 1

	if state.rules.heal_on_abyss_or_ff_kill and abyss_non_ff_kills > 0:
		state.player_hp = mini(state.player_max_hp, state.player_hp + abyss_non_ff_kills)

	if saw_counterplay:
		CBContractEffects.on_cast_broken(state)
		if state.rules.counterplay_bonus_lich_cd > 0:
			state.lich_cooldown += state.rules.counterplay_bonus_lich_cd
		if state.rules.counterplay_stuns_nearby_enemies:
			for e: CBTypes.EnemyState in state.enemies:
				if e.hp > 0 and CBTypes.manhattan(e.pos, state.player_pos) <= 2:
					e.has_telegraph = false
					e.telegraph_target = Vector2i.ZERO
					e.telegraph_cells.clear()
					e.telegraph_dir = Vector2i.ZERO
		if state.rules.counterplay_backfire_damage > 0 and not state.enemies.is_empty():
			var nearest: CBTypes.EnemyState = null
			var best_d: int = 999999
			for e2: CBTypes.EnemyState in state.enemies:
				if e2.hp <= 0:
					continue
				var d2: int = CBTypes.manhattan(e2.pos, state.player_pos)
				if d2 < best_d:
					best_d = d2
					nearest = e2
			if nearest != null:
				nearest.hp -= state.rules.counterplay_backfire_damage
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.ENEMY_HIT,
					state.player_pos,
					nearest.pos,
					Vector2i.ZERO,
					nearest.id,
					CBTypes.CauseId.NONE,
					"",
					{"hp": nearest.hp, "max_hp": nearest.max_hp, "backfire": true}
				))
				if nearest.hp <= 0:
					state.remove_enemy(nearest)
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.ENEMY_KILLED,
						nearest.pos,
						nearest.pos,
						Vector2i.ZERO,
						nearest.id,
						CBTypes.CauseId.NONE,
						"",
						{"cause": "COUNTERPLAY_BACKFIRE"}
					))


static func _has_clear_orthogonal_line(
	state: CBWorldState,
	from_pos: Vector2i,
	to_pos: Vector2i
) -> bool:
	var diff: Vector2i = to_pos - from_pos
	if diff.x != 0 and diff.y != 0:
		return false
	var dist: int = absi(diff.x) + absi(diff.y)
	if dist < 1:
		return false
	var step := Vector2i(signi(diff.x), signi(diff.y))
	for i: int in range(1, dist):
		var cell: Vector2i = from_pos + step * i
		if not state.grid.has(cell):
			return false
		var tile: int = state.get_tile(cell)
		if tile == int(CBTypes.TileType.WALL) or tile == int(CBTypes.TileType.TREE):
			return false
	return true


static func _try_build_charger_telegraph(state: CBWorldState, enemy: CBTypes.EnemyState) -> Dictionary:
	if enemy.pos.x != state.player_pos.x and enemy.pos.y != state.player_pos.y:
		return {"ok": false}
	var d: int = CBTypes.manhattan(enemy.pos, state.player_pos)
	if d < 1 or d > 2 + state.rules.enemy_reach_bonus:
		return {"ok": false}
	var cdir := Vector2i(signi(state.player_pos.x - enemy.pos.x), signi(state.player_pos.y - enemy.pos.y))
	var c1: Vector2i = enemy.pos + cdir
	if not state.grid.has(c1) or not CBWorldState.is_passable_tile(int(state.grid[c1])):
		return {"ok": false}
	var cells: Array[Vector2i] = []
	var max_steps: int = maxi(d, 2)
	for i: int in range(1, max_steps + 1):
		var step_cell: Vector2i = enemy.pos + cdir * i
		cells.append(step_cell)
		if not state.grid.has(step_cell):
			break
		if int(state.grid[step_cell]) == int(CBTypes.TileType.TREE):
			break
	return {
		"ok": true,
		"dir": cdir,
		"cells": cells,
	}


static func _execute_lich_move(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent],
	tutorial: CBTutorialScript,
	newly_primed_blasts: Dictionary = {}
) -> bool:
	var new_danger: bool = false
	match mv.move:
		CBTypes.LichMove.SPAWN_RICOCHET:
			CBJamHazards.spawn_ricochet(state, mv.target_a, events)
		CBTypes.LichMove.SPAWN_INCUBATOR:
			CBJamHazards.spawn_incubator(state, mv.target_a, events)
		CBTypes.LichMove.SWAP_BLOCKS:
			if bool(mv.params.get("relocate_player", false)):
				var dest: Vector2i = mv.target_b
				if not state.is_cell_free_for_actor(dest):
					dest = CBContractEffects.find_safe_teleport_cell(state)
				if dest != state.player_pos:
					state.prev_player_pos = state.player_pos
					state.player_pos = dest
					_refresh_goal_bfs_baseline(state)
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.SWAP_EXECUTED,
						state.prev_player_pos,
						dest,
						Vector2i.ZERO,
						-1,
						mv.cause_id,
						"",
						{"relocate_player": true}
					))
				return false
			var hit_player: bool = (mv.target_a == state.player_pos) or (mv.target_b == state.player_pos)
			var hit_enemy: bool = (state.get_enemy_at(mv.target_a) != null) or (state.get_enemy_at(mv.target_b) != null)
			var hit_goal: bool = CBLichCausality._is_goal_tile(state.get_tile(mv.target_a)) or CBLichCausality._is_goal_tile(state.get_tile(mv.target_b))
			if hit_player:
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.SWAP_BLOCKED,
					state.player_pos,
					mv.target_b,
					Vector2i.ZERO,
					-1,
					mv.cause_id,
					CBLichTaunts.get_special("SWAP_BLOCKED")
				))
			elif hit_enemy or hit_goal:
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.SWAP_BLOCKED,
					mv.target_a,
					mv.target_b,
					Vector2i.ZERO,
					-1,
					mv.cause_id
				))
			else:
				var ta: int = state.get_tile(mv.target_a)
				var tb: int = state.get_tile(mv.target_b)
				state.set_tile(mv.target_a, tb)
				state.set_tile(mv.target_b, ta)
				var has_blast_a: bool = state.primed_blasts.has(mv.target_a)
				var has_blast_b: bool = state.primed_blasts.has(mv.target_b)
				var timer_a: int = int(state.primed_blasts.get(mv.target_a, 0))
				var timer_b: int = int(state.primed_blasts.get(mv.target_b, 0))
				var new_a: bool = newly_primed_blasts.has(mv.target_a)
				var new_b: bool = newly_primed_blasts.has(mv.target_b)
				state.primed_blasts.erase(mv.target_a)
				state.primed_blasts.erase(mv.target_b)
				newly_primed_blasts.erase(mv.target_a)
				newly_primed_blasts.erase(mv.target_b)
				if has_blast_a and ta == int(CBTypes.TileType.BLAST_TRAP):
					state.primed_blasts[mv.target_b] = timer_a
					if new_a:
						newly_primed_blasts[mv.target_b] = true
				if has_blast_b and tb == int(CBTypes.TileType.BLAST_TRAP):
					state.primed_blasts[mv.target_a] = timer_b
					if new_b:
						newly_primed_blasts[mv.target_a] = true
				state.has_last_swap = true
				state.last_swap_a = mv.target_a
				state.last_swap_b = mv.target_b
				state.has_last_push = false
				if state.active_ricochet != null:
					var bolt_pos_swap: Vector2i = (state.active_ricochet as Dictionary).get("pos", Vector2i.ZERO) as Vector2i
					if bolt_pos_swap == mv.target_a:
						CBJamHazards.on_object_moved(state, mv.target_a, mv.target_b)
					elif bolt_pos_swap == mv.target_b:
						CBJamHazards.on_object_moved(state, mv.target_b, mv.target_a)
				_refresh_goal_bfs_baseline(state)
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.SWAP_EXECUTED,
					mv.target_a,
					mv.target_b,
					Vector2i.ZERO,
					-1,
					mv.cause_id
				))
		CBTypes.LichMove.PUSH_TREE:
			if state.get_tile(mv.target_a) == int(CBTypes.TileType.TREE):
				var cur: Vector2i = mv.target_a
				var damaged_player: bool = false
				var passed_prev: bool = false
				var fell_off_edge: bool = false
				var max_slide: int = clampi(int(mv.params.get("max_slide", 4)), 1, 8)
				for _i: int in range(max_slide):
					var nxt: Vector2i = cur + mv.dir
					CBJamHazards.try_crush_incubator_at(state, nxt, events, "push")
					if nxt == state.player_pos:
						state.player_hp -= 1
						damaged_player = true
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.PLAYER_DAMAGED,
							nxt,
							nxt,
							mv.dir,
							-1,
							mv.cause_id
						))
						break
					var hit_e: CBTypes.EnemyState = state.get_enemy_at(nxt)
					if hit_e != null:
						hit_e.hp -= state.rules.tree_hit_enemy_damage
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.TREE_HIT_ENEMY,
							nxt,
							nxt,
							mv.dir,
							hit_e.id,
							mv.cause_id,
							CBLichTaunts.get_special("TREE_HIT_ENEMY")
						))
						if hit_e.hp <= 0:
							state.remove_enemy(hit_e)
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_KILLED,
								nxt,
								nxt,
								mv.dir,
								hit_e.id
							))
						break
					if not state.grid.has(nxt):
						fell_off_edge = true
						break
					if not CBLichCausality.is_slide_passable(state.grid, nxt):
						break
					if state.get_tile(nxt) == int(CBTypes.TileType.SPIKE_TRAP):
						state.set_tile(nxt, int(CBTypes.TileType.FLOOR))
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.TRAP_TRIGGERED,
							nxt,
							nxt,
							mv.dir,
							-1,
							mv.cause_id
						))
					elif state.get_tile(nxt) == int(CBTypes.TileType.BLAST_TRAP):
						if _prime_blast_trap_at(state, nxt, 1, newly_primed_blasts, events):
							new_danger = true
					if nxt == state.prev_player_pos:
						passed_prev = true
					cur = nxt

				if fell_off_edge:
					state.set_tile(mv.target_a, int(CBTypes.TileType.FLOOR))
					state.has_last_push = false
					CBJamHazards.on_object_removed(state, mv.target_a, events)
					_refresh_goal_bfs_baseline(state)
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.TREE_FELL_ABYSS,
						mv.target_a,
						cur,
						mv.dir,
						-1,
						mv.cause_id
					))
				elif cur != mv.target_a:
					state.set_tile(mv.target_a, int(CBTypes.TileType.FLOOR))
					state.set_tile(cur, int(CBTypes.TileType.TREE))
					state.has_last_push = true
					state.last_push_dest = cur
					CBJamHazards.on_object_moved(state, mv.target_a, cur)
					_refresh_goal_bfs_baseline(state)
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.TREE_PUSHED,
						mv.target_a,
						cur,
						mv.dir,
						-1,
						mv.cause_id
					))
				if passed_prev and not damaged_player and state.prev_player_pos != state.player_pos:
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.CLOSE_CALL,
						state.prev_player_pos,
						state.prev_player_pos,
						mv.dir,
						-1,
						mv.cause_id
					))
				if state.stage == CBTypes.Stage.TUTORIAL and tutorial != null:
					tutorial.on_lich_move_executed(state, mv, events)
		CBTypes.LichMove.SUMMON_RARE_ENEMY:
			if state.is_cell_free_for_actor(mv.target_a) and not CBLichCausality._is_goal_tile(state.get_tile(mv.target_a)):
				var arch: CBTypes.EnemyArchetype = CBTypes.EnemyArchetype.STALKER
				var arch_override: int = int(mv.params.get("archetype", -1))
				if arch_override >= 0:
					arch = arch_override as CBTypes.EnemyArchetype
				elif state.biome == CBTypes.Biome.CASTLE:
					arch = CBTypes.EnemyArchetype.CHARGER
				elif state.biome == CBTypes.Biome.DUNGEON:
					arch = CBTypes.EnemyArchetype.LEAPER if ((state.round_index + state.enemies_spawned_in_round) % 2 == 0) else CBTypes.EnemyArchetype.SENTINEL
				var spawned: CBTypes.EnemyState = state.add_enemy(mv.target_a, 2 + state.rules.enemy_hp_bonus, false, arch)
				state.enemies_spawned_in_round += 1
				state.has_last_push = false
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.ENEMY_SUMMONED,
					mv.target_a,
					mv.target_a,
					Vector2i.ZERO,
					spawned.id,
					mv.cause_id
				))
				CBContractEffects.try_double_spawn_split(state, mv.target_a, arch, events)
		CBTypes.LichMove.PLACE_TRAP, CBTypes.LichMove.COMPLEX_TRAP:
			var is_blast_trap: bool = (String(mv.params.get("trap_kind", "BLAST" if mv.move == CBTypes.LichMove.COMPLEX_TRAP else "SPIKE")) == "BLAST")
			if mv.target_a == state.player_pos:
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.TRAP_BLOCKED,
					mv.target_a,
					mv.target_a,
					Vector2i.ZERO,
					-1,
					mv.cause_id,
					CBLichTaunts.get_special("TRAP_BLOCKED")
				))
			elif state.grid.has(mv.target_a) and state.get_tile(mv.target_a) == int(CBTypes.TileType.FLOOR) and state.get_enemy_at(mv.target_a) == null:
				if is_blast_trap:
					state.set_tile(mv.target_a, int(CBTypes.TileType.BLAST_TRAP))
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.BLAST_TRAP_PLACED,
						mv.target_a,
						mv.target_a,
						Vector2i.ZERO,
						-1,
						mv.cause_id
					))
					if bool(mv.params.get("primed", false)):
						var t_fuse: int = maxi(1, int(mv.params.get("fuse", 2)))
						if _prime_blast_trap_at(state, mv.target_a, t_fuse, newly_primed_blasts, events):
							new_danger = true
				else:
					state.set_tile(mv.target_a, int(CBTypes.TileType.SPIKE_TRAP))
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.TRAP_PLACED,
						mv.target_a,
						mv.target_a,
						Vector2i.ZERO,
						-1,
						mv.cause_id
					))
		CBTypes.LichMove.TEAR_ARENA:
			if bool(mv.params.get("ignore_connectivity", false)) or CBLichCausality.is_move_connectivity_safe(state, mv):
				var torn_now: Array[Vector2i] = mv.preview_cells.duplicate()
				for tc: Vector2i in torn_now:
					if state.grid.has(tc) and CBLichCausality._is_goal_tile(state.get_tile(tc)):
						continue
					if state.grid.has(tc) and state.get_tile(tc) == int(CBTypes.TileType.TREE):
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.TREE_FELL_ABYSS,
							tc,
							tc,
							Vector2i.ZERO,
							-1,
							mv.cause_id
						))
					state.primed_blasts.erase(tc)
					newly_primed_blasts.erase(tc)
					var tear_e: CBTypes.EnemyState = state.get_enemy_at(tc)
					if tear_e != null:
						state.remove_enemy(tear_e)
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_FELL_ABYSS,
							tc,
							tc,
							Vector2i.ZERO,
							tear_e.id,
							mv.cause_id
						))
					state.grid.erase(tc)
					state.torn_cells[tc] = true

				state.last_tear_cells = torn_now.duplicate()
				var displaced_player: bool = false
				if torn_now.has(state.player_pos):
					displaced_player = true
					var tear_old_pos: Vector2i = state.player_pos
					state.player_hp -= 1
					var safe_cell: Vector2i = tear_old_pos
					var found_safe: bool = false
					for d_p: Vector2i in CBTypes.DIRS:
						var adj: Vector2i = tear_old_pos + d_p
						if state.is_cell_free_for_actor(adj) and state.get_tile(adj) == int(CBTypes.TileType.FLOOR):
							safe_cell = adj
							found_safe = true
							break
					if not found_safe:
						for d_p2: Vector2i in CBTypes.DIRS:
							var adj2: Vector2i = tear_old_pos + d_p2
							if state.is_cell_free_for_actor(adj2):
								safe_cell = adj2
								found_safe = true
								break
					if not found_safe:
						for d_p3: Vector2i in CBTypes.DIRS:
							var adj3: Vector2i = tear_old_pos + d_p3
							if state.is_walkable(adj3):
								safe_cell = adj3
								found_safe = true
								break
					if not found_safe:
						var best_dist: int = 999999
						for gk: Variant in state.grid.keys():
							var gc: Vector2i = gk as Vector2i
							if state.is_walkable(gc):
								var gd: int = CBTypes.manhattan(gc, tear_old_pos)
								if gd < best_dist:
									best_dist = gd
									safe_cell = gc
									found_safe = true
					state.prev_player_pos = tear_old_pos
					state.player_pos = safe_cell
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.PLAYER_DAMAGED,
						tear_old_pos,
						safe_cell,
						safe_cell - tear_old_pos,
						-1,
						mv.cause_id,
						"",
						{"displaced_to": safe_cell}
					))
				elif torn_now.has(state.prev_player_pos) and state.prev_player_pos != state.player_pos:
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.CLOSE_CALL,
						state.prev_player_pos,
						state.prev_player_pos,
						Vector2i.ZERO,
						-1,
						mv.cause_id
					))

				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.ARENA_TORN,
					torn_now[0],
					torn_now[torn_now.size() - 1],
					mv.dir,
					-1,
					mv.cause_id,
					"",
					{"cells": torn_now, "bridges": mv.bridge_cells}
				))

				var live_bridges: Array[Vector2i] = []
				var is_expand: bool = bool(mv.params.get("expand_chasm", false))
				var btrap_map: Dictionary = mv.params.get("bridge_trap_map", {})
				for bi: int in range(mv.bridge_cells.size()):
					var bc: Vector2i = mv.bridge_cells[bi]
					if not state.grid.has(bc) or CBLichCausality._is_goal_tile(state.get_tile(bc)):
						continue
					if state.get_tile(bc) == int(CBTypes.TileType.TREE):
						_destroy_obstacle_at(state, bc, Vector2i.ZERO, -1, events)
					var enemy_on_bridge: CBTypes.EnemyState = state.get_enemy_at(bc)
					var trap_choice: String = ""
					if btrap_map.has(bc):
						trap_choice = String(btrap_map[bc])
					elif is_expand:
						trap_choice = "FLOOR"
					else:
						trap_choice = "BLAST" if ((bi == 0) or (bc == state.player_pos) or (enemy_on_bridge != null)) else "SPIKE"
					if bc == state.player_pos or enemy_on_bridge != null:
						if trap_choice == "FLOOR" and not is_expand:
							trap_choice = "BLAST"
					if trap_choice == "BLAST":
						state.set_tile(bc, int(CBTypes.TileType.BLAST_TRAP))
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.BLAST_TRAP_PLACED,
							bc,
							bc,
							Vector2i.ZERO,
							-1,
							mv.cause_id
						))
						if bc == state.player_pos:
							_prime_blast_trap_at(state, bc, 2, newly_primed_blasts, events)
						elif enemy_on_bridge != null:
							if _prime_blast_trap_at(state, bc, 1, newly_primed_blasts, events):
								new_danger = true
					elif trap_choice == "SPIKE":
						state.set_tile(bc, int(CBTypes.TileType.SPIKE_TRAP))
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.TRAP_PLACED,
							bc,
							bc,
							Vector2i.ZERO,
							-1,
							mv.cause_id
						))
					else:
						state.set_tile(bc, int(CBTypes.TileType.FLOOR))
					live_bridges.append(bc)

				if is_expand and state.chasm_active:
					state.chasm_gap_width = int(mv.params.get("gap_width", state.chasm_gap_width + 2))
					for pk_exp: Variant in state.chasm_seam_map.keys():
						state.chasm_seam_map[int(pk_exp)] = int(state.chasm_seam_map[pk_exp]) - 1
					for tc_exp: Vector2i in torn_now:
						if not state.chasm_torn_cells.has(tc_exp):
							state.chasm_torn_cells.append(tc_exp)
					for lb_exp: Vector2i in live_bridges:
						if not state.chasm_bridge_cells.has(lb_exp):
							state.chasm_bridge_cells.append(lb_exp)
					state.chasm_age = 0
				elif not mv.seam_map.is_empty():
					state.chasm_active = true
					state.chasm_axis = 0 if mv.dir.x != 0 else 1
					state.chasm_gap_width = maxi(1, int(mv.params.get("gap_width", 1)))
					state.chasm_seam_map = mv.seam_map.duplicate()
					state.chasm_torn_cells = torn_now.duplicate()
					state.chasm_bridge_cells = live_bridges
					state.chasm_age = 0

				state.recompute_bounds()
				_refresh_goal_bfs_baseline(state)
		CBTypes.LichMove.CUSTOM_TEAR:
			var removed_cells: Array[Vector2i] = []
			var custom_player_hit: bool = false
			for tc_c: Vector2i in mv.preview_cells:
				if not state.grid.has(tc_c):
					continue
				if tc_c == state.player_pos:
					custom_player_hit = true
				state.primed_blasts.erase(tc_c)
				newly_primed_blasts.erase(tc_c)
				var en_c: CBTypes.EnemyState = state.get_enemy_at(tc_c)
				if en_c != null:
					state.remove_enemy(en_c)
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.ENEMY_FELL_ABYSS,
						tc_c,
						tc_c,
						Vector2i.ZERO,
						en_c.id,
						mv.cause_id
					))
				state.grid.erase(tc_c)
				state.torn_cells[tc_c] = true
				removed_cells.append(tc_c)
			if custom_player_hit:
				state.player_hp -= 1
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.PLAYER_DAMAGED,
					state.player_pos,
					state.player_pos,
					Vector2i.ZERO,
					-1,
					mv.cause_id
				))
			if not removed_cells.is_empty():
				state.last_tear_cells = removed_cells.duplicate()
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.ARENA_TORN,
					mv.target_a,
					mv.target_b,
					Vector2i.ZERO,
					-1,
					mv.cause_id,
					"",
					{"cells": removed_cells}
				))
				state.recompute_bounds()
		CBTypes.LichMove.SHIFT_ROW:
			var fallback_shifted: Dictionary = {}
			if _execute_shift_row(state, mv, pacing, events, fallback_shifted, newly_primed_blasts):
				new_danger = true
		CBTypes.LichMove.COMPRESS_ARENA:
			var fallback_comp_shifted: Dictionary = {}
			_execute_compress_arena(state, mv, pacing, events, fallback_comp_shifted, newly_primed_blasts)
		CBTypes.LichMove.SPLIT_TEAR:
			var fallback_sp_shifted: Dictionary = {}
			if _execute_split_tear(state, mv, pacing, events, fallback_sp_shifted, newly_primed_blasts):
				new_danger = true
		CBTypes.LichMove.COMPOSITE_ACT:
			var fallback_comp_s: Dictionary = {}
			if _execute_composite_act(state, mv, pacing, events, tutorial, fallback_comp_s, newly_primed_blasts):
				new_danger = true
	return new_danger


static func _is_tectonic_move(mv: CBTypes.PendingLichMove) -> bool:
	if mv == null:
		return false
	if mv.move == CBTypes.LichMove.SHIFT_ROW or mv.move == CBTypes.LichMove.COMPRESS_ARENA or mv.move == CBTypes.LichMove.SPLIT_TEAR:
		return true
	if mv.move == CBTypes.LichMove.COMPOSITE_ACT:
		for sv: Variant in (mv.params.get("sub_moves", []) as Array):
			var sm: CBTypes.PendingLichMove = sv as CBTypes.PendingLichMove
			if sm != null and (sm.move == CBTypes.LichMove.SHIFT_ROW or sm.move == CBTypes.LichMove.COMPRESS_ARENA or sm.move == CBTypes.LichMove.SPLIT_TEAR):
				return true
	return false


static func _execute_composite_act(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent],
	tutorial: CBTutorialScript,
	shifted_enemy_ids: Dictionary,
	newly_primed_blasts: Dictionary
) -> bool:
	var full_safe: bool = CBLichCausality.is_move_connectivity_safe(state, mv)
	var any_danger: bool = false
	var executed_any: bool = false
	var subs: Array = mv.params.get("sub_moves", [])
	for sv: Variant in subs:
		var sm: CBTypes.PendingLichMove = sv as CBTypes.PendingLichMove
		if sm == null:
			continue
		if not full_safe:
			if sm.move == CBTypes.LichMove.SWAP_BLOCKS:
				if not state.grid.has(sm.target_a) or not state.grid.has(sm.target_b):
					continue
				if CBLichCausality._is_goal_tile(state.get_tile(sm.target_a)) or CBLichCausality._is_goal_tile(state.get_tile(sm.target_b)):
					continue
			if not CBLichCausality.is_move_connectivity_safe(state, sm):
				continue
		executed_any = true
		if sm.move == CBTypes.LichMove.SHIFT_ROW:
			if _execute_shift_row(state, sm, pacing, events, shifted_enemy_ids, newly_primed_blasts, true):
				any_danger = true
		elif sm.move == CBTypes.LichMove.SPLIT_TEAR:
			if _execute_split_tear(state, sm, pacing, events, shifted_enemy_ids, newly_primed_blasts):
				any_danger = true
		elif sm.move == CBTypes.LichMove.COMPRESS_ARENA:
			_execute_compress_arena(state, sm, pacing, events, shifted_enemy_ids, newly_primed_blasts)
		else:
			if _execute_lich_move(state, sm, pacing, events, tutorial, newly_primed_blasts):
				any_danger = true
	if executed_any:
		_refresh_goal_bfs_baseline(state)
	return any_danger


static func _execute_split_tear(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent],
	shifted_enemy_ids: Dictionary,
	newly_primed_blasts: Dictionary
) -> bool:
	if not CBLichCausality.is_move_connectivity_safe(state, mv):
		return false
	var normal: Vector2i = mv.dir
	var axis: int = int(mv.params.get("axis", 0 if normal.x != 0 else 1))
	var sv: int = int(mv.params.get("seam_coord", 0))
	var neg_raw: Array = mv.params.get("neg_cells", [])
	var pos_raw: Array = mv.params.get("pos_cells", [])
	var btrap_map: Dictionary = mv.params.get("bridge_trap_map", {})

	var neg_set: Dictionary = {}
	var pos_set: Dictionary = {}
	var staged_tiles: Dictionary = {}
	var staged_blasts: Dictionary = {}
	var staged_new_blasts: Dictionary = {}
	var moved_neg: Array[Vector2i] = []
	var moved_pos: Array[Vector2i] = []

	for nv: Variant in neg_raw:
		var np: Vector2i = nv as Vector2i
		if not state.grid.has(np):
			continue
		neg_set[np] = true
		var dst_n: Vector2i = np - normal
		staged_tiles[dst_n] = state.get_tile(np)
		if state.primed_blasts.has(np):
			staged_blasts[dst_n] = int(state.primed_blasts[np])
		if newly_primed_blasts.has(np):
			staged_new_blasts[dst_n] = true
		moved_neg.append(dst_n)

	for pv: Variant in pos_raw:
		var pp: Vector2i = pv as Vector2i
		if not state.grid.has(pp):
			continue
		pos_set[pp] = true
		var dst_p: Vector2i = pp + normal
		staged_tiles[dst_p] = state.get_tile(pp)
		if state.primed_blasts.has(pp):
			staged_blasts[dst_p] = int(state.primed_blasts[pp])
		if newly_primed_blasts.has(pp):
			staged_new_blasts[dst_p] = true
		moved_pos.append(dst_p)

	for np_er: Variant in neg_raw:
		var np_c: Vector2i = np_er as Vector2i
		state.grid.erase(np_c)
		state.primed_blasts.erase(np_c)
		newly_primed_blasts.erase(np_c)
	for pp_er: Variant in pos_raw:
		var pp_c: Vector2i = pp_er as Vector2i
		state.grid.erase(pp_c)
		state.primed_blasts.erase(pp_c)
		newly_primed_blasts.erase(pp_c)

	for dst_k: Variant in staged_tiles.keys():
		var dc: Vector2i = dst_k as Vector2i
		state.grid[dc] = int(staged_tiles[dc])
		state.torn_cells.erase(dc)
		if staged_blasts.has(dc):
			state.primed_blasts[dc] = int(staged_blasts[dc])
		if staged_new_blasts.has(dc):
			newly_primed_blasts[dc] = true

	var torn_now: Array[Vector2i] = []
	for p_coord_v: Variant in mv.seam_map.keys():
		var pc_i: int = int(p_coord_v)
		var b_perps: Array = mv.params.get("bridge_perps", [])
		if b_perps.has(pc_i):
			continue
		var c0 := Vector2i(sv - 1, pc_i) if axis == 0 else Vector2i(pc_i, sv - 1)
		var c1 := Vector2i(sv, pc_i) if axis == 0 else Vector2i(pc_i, sv)
		if not state.grid.has(c0):
			state.torn_cells[c0] = true
			torn_now.append(c0)
		if not state.grid.has(c1):
			state.torn_cells[c1] = true
			torn_now.append(c1)

	var new_danger: bool = false
	var live_bridges: Array[Vector2i] = []
	for bc: Vector2i in mv.bridge_cells:
		var b_kind: String = String(btrap_map.get(bc, "FLOOR"))
		if b_kind == "BLAST":
			state.set_tile(bc, int(CBTypes.TileType.BLAST_TRAP))
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BLAST_TRAP_PLACED, bc, bc, Vector2i.ZERO, -1, mv.cause_id))
		elif b_kind == "SPIKE":
			state.set_tile(bc, int(CBTypes.TileType.SPIKE_TRAP))
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.TRAP_PLACED, bc, bc, Vector2i.ZERO, -1, mv.cause_id))
		else:
			state.set_tile(bc, int(CBTypes.TileType.FLOOR))
		live_bridges.append(bc)

	if state.has_active_goal and (neg_set.has(state.active_goal_pos) or pos_set.has(state.active_goal_pos)):
		state.active_goal_pos += (-normal if neg_set.has(state.active_goal_pos) else normal)

	for en_sp: CBTypes.EnemyState in state.enemies:
		var shift_e: Vector2i = -normal if neg_set.has(en_sp.pos) else normal
		var old_ep: Vector2i = en_sp.pos
		en_sp.pos = old_ep + shift_e
		en_sp.has_telegraph = false
		en_sp.telegraph_target = Vector2i.ZERO
		en_sp.telegraph_cells.clear()
		en_sp.telegraph_dir = Vector2i.ZERO
		shifted_enemy_ids[en_sp.id] = true
		events.append(CBTypes.TurnEvent.new(CBTypes.EventType.ENEMY_MOVED, old_ep, en_sp.pos, shift_e, en_sp.id, mv.cause_id, "", {"shifted": true}))

	var p_shift: Vector2i = -normal if neg_set.has(state.player_pos) else normal
	var p_old: Vector2i = state.player_pos
	state.prev_player_pos = p_old
	state.player_pos = p_old + p_shift

	state.chasm_active = true
	state.chasm_axis = axis
	state.chasm_gap_width = 2
	state.chasm_seam_map = mv.seam_map.duplicate()
	state.chasm_torn_cells = torn_now.duplicate()
	state.chasm_bridge_cells = live_bridges
	state.chasm_age = 0
	state.last_tear_cells = torn_now.duplicate()

	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.ARENA_SPLIT,
		state.player_pos,
		state.player_pos,
		normal,
		-1,
		mv.cause_id,
		"",
		{
			"neg_cells": moved_neg,
			"pos_cells": moved_pos,
			"bridges": live_bridges,
			"carried_player": true,
			"carry_from": p_old,
			"carry_to": state.player_pos,
		}
	))
	state.recompute_bounds()
	_refresh_goal_bfs_baseline(state)
	return new_danger


static func _execute_compress_arena(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent],
	shifted_enemy_ids: Dictionary,
	newly_primed_blasts: Dictionary = {}
) -> void:
	if not CBLichCausality.is_move_connectivity_safe(state, mv):
		state.clear_chasm()
		return

	var gap_w: int = maxi(1, int(mv.params.get("gap_width", maxi(1, state.chasm_gap_width))))
	var steps: int = clampi(int(mv.params.get("steps", gap_w)), 1, gap_w)
	var crush_damage: int = maxi(1, int(mv.params.get("crush_damage", 1)))
	var shift_vec: Vector2i = mv.dir * steps

	var pull_set: Dictionary = {}
	var crush_set: Dictionary = {}
	for pc: Vector2i in mv.preview_cells:
		crush_set[pc] = true
	for pl: Vector2i in mv.pull_cells:
		pull_set[pl] = true

	# 1. Crush seam occupants & obstacles before shifting halves together
	for cc: Vector2i in mv.preview_cells:
		if state.grid.has(cc) and state.get_tile(cc) == int(CBTypes.TileType.TREE):
			_destroy_obstacle_at(state, cc, mv.dir, -1, events)
		state.primed_blasts.erase(cc)
		newly_primed_blasts.erase(cc)

	var en_snapshot: Array[CBTypes.EnemyState] = state.enemies.duplicate()
	var crushed_surviving_enemies: Array[CBTypes.EnemyState] = []
	for enemy: CBTypes.EnemyState in en_snapshot:
		if not state.enemies.has(enemy):
			continue
		if crush_set.has(enemy.pos):
			enemy.hp -= 2
			shifted_enemy_ids[enemy.id] = true
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.ENEMY_HIT,
				enemy.pos,
				enemy.pos,
				mv.dir,
				enemy.id,
				mv.cause_id,
				CBLichTaunts.get_special("COMPRESS_CRUSH"),
				{"hp": enemy.hp, "max_hp": enemy.max_hp}
			))
			if enemy.hp <= 0:
				state.remove_enemy(enemy)
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.ENEMY_KILLED,
					enemy.pos,
					enemy.pos,
					mv.dir,
					enemy.id,
					mv.cause_id
				))
			else:
				crushed_surviving_enemies.append(enemy)

	var player_crushed: bool = crush_set.has(state.player_pos)

	# 2. Atomically shift pull_cells -> p + shift_vec and close/narrow the seam
	var staged_tiles: Dictionary = {}
	var staged_blasts: Dictionary = {}
	var staged_new_blasts: Dictionary = {}
	var moved_dst_cells: Array[Vector2i] = []

	for p: Vector2i in mv.pull_cells:
		if not state.grid.has(p):
			continue
		var dst: Vector2i = p + shift_vec
		staged_tiles[dst] = state.get_tile(p)
		if state.primed_blasts.has(p):
			staged_blasts[dst] = int(state.primed_blasts[p])
		if newly_primed_blasts.has(p):
			staged_new_blasts[dst] = true
		moved_dst_cells.append(dst)

	for cc_er: Vector2i in mv.preview_cells:
		state.grid.erase(cc_er)
		state.primed_blasts.erase(cc_er)
		newly_primed_blasts.erase(cc_er)
	for p_er: Vector2i in mv.pull_cells:
		state.grid.erase(p_er)
		state.primed_blasts.erase(p_er)
		newly_primed_blasts.erase(p_er)

	for dst_k: Variant in staged_tiles.keys():
		var dst_c: Vector2i = dst_k as Vector2i
		state.grid[dst_c] = int(staged_tiles[dst_c])
		if staged_blasts.has(dst_c):
			state.primed_blasts[dst_c] = int(staged_blasts[dst_c])
		if staged_new_blasts.has(dst_c):
			newly_primed_blasts[dst_c] = true

	var remaining_w: int = gap_w - steps
	var axis_c: int = state.chasm_axis
	var dir_main: int = mv.dir.x if axis_c == 0 else mv.dir.y
	var s_min_sp: int = 0
	var s_max_sp: int = 0
	var seam_keys_upd: Array[int] = []
	for sk_u: Variant in mv.seam_map.keys():
		seam_keys_upd.append(int(sk_u))
	if not seam_keys_upd.is_empty():
		seam_keys_upd.sort()
		s_min_sp = seam_keys_upd[0]
		s_max_sp = seam_keys_upd[seam_keys_upd.size() - 1]

	# Update torn_cells: close closed chasm strip & shift moving holes
	if remaining_w <= 0:
		for ctc: Vector2i in state.chasm_torn_cells:
			state.torn_cells.erase(ctc)
	if not state.torn_cells.is_empty():
		var updated_torn: Dictionary = {}
		for tk: Variant in state.torn_cells.keys():
			var tp: Vector2i = tk as Vector2i
			var shift_tp: Vector2i = tp
			var erased_by_squeeze: bool = false
			if not mv.seam_map.is_empty():
				var t_perp: int = tp.y if axis_c == 0 else tp.x
				var t_main: int = tp.x if axis_c == 0 else tp.y
				var sv_t: int = int(mv.seam_map[clampi(t_perp, s_min_sp, s_max_sp)])
				if dir_main < 0:
					if t_main >= sv_t + gap_w:
						shift_tp = tp + shift_vec
					elif t_main >= sv_t + gap_w - steps and t_main < sv_t + gap_w:
						erased_by_squeeze = true
				elif dir_main > 0:
					if t_main < sv_t:
						shift_tp = tp + shift_vec
					elif t_main >= sv_t and t_main <= sv_t + steps - 1:
						erased_by_squeeze = true
			if not erased_by_squeeze and not state.grid.has(shift_tp):
				updated_torn[shift_tp] = true
		state.torn_cells = updated_torn

	if state.has_active_goal and pull_set.has(state.active_goal_pos):
		state.active_goal_pos += shift_vec

	# 3. Move actors on pulling half & eject any surviving crushed actors
	for en_m: CBTypes.EnemyState in state.enemies:
		if pull_set.has(en_m.pos):
			var old_ep: Vector2i = en_m.pos
			var new_ep: Vector2i = old_ep + shift_vec
			en_m.pos = new_ep
			en_m.has_telegraph = false
			en_m.telegraph_target = Vector2i.ZERO
			en_m.telegraph_cells.clear()
			en_m.telegraph_dir = Vector2i.ZERO
			shifted_enemy_ids[en_m.id] = true
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.ENEMY_MOVED,
				old_ep,
				new_ep,
				mv.dir,
				en_m.id,
				mv.cause_id,
				"",
				{"shifted": true}
			))

	for cr_e: CBTypes.EnemyState in crushed_surviving_enemies:
		if not state.enemies.has(cr_e):
			continue
		cr_e.has_telegraph = false
		cr_e.telegraph_target = Vector2i.ZERO
		cr_e.telegraph_cells.clear()
		cr_e.telegraph_dir = Vector2i.ZERO
		var ej_pos: Vector2i = cr_e.pos
		if state.is_cell_free_for_actor(cr_e.pos + shift_vec):
			ej_pos = cr_e.pos + shift_vec
		elif state.is_cell_free_for_actor(cr_e.pos + mv.dir):
			ej_pos = cr_e.pos + mv.dir
		elif not state.is_walkable(ej_pos):
			for d_ej: Vector2i in CBTypes.DIRS:
				var cand_ej: Vector2i = cr_e.pos + d_ej
				if state.is_walkable(cand_ej) and (state.get_enemy_at(cand_ej) == null or state.get_enemy_at(cand_ej) == cr_e):
					ej_pos = cand_ej
					break
		cr_e.pos = ej_pos

	var escaped_crush: bool = (
		not player_crushed
		and crush_set.has(state.prev_player_pos)
		and state.prev_player_pos != state.player_pos
	)
	var carried_player: bool = false
	var carry_from: Vector2i = state.player_pos
	var carry_to: Vector2i = state.player_pos
	if player_crushed:
		var old_p: Vector2i = state.player_pos
		state.player_hp -= crush_damage
		var safe_p: Vector2i = old_p
		var bank: Vector2i = old_p + mv.dir
		var bank_far: Vector2i = old_p + shift_vec
		var found_p: bool = false
		if state.is_cell_free_for_actor(bank) and state.get_tile(bank) == int(CBTypes.TileType.FLOOR):
			safe_p = bank
			found_p = true
		elif state.is_cell_free_for_actor(bank_far) and state.get_tile(bank_far) == int(CBTypes.TileType.FLOOR):
			safe_p = bank_far
			found_p = true
		elif state.is_cell_free_for_actor(bank):
			safe_p = bank
			found_p = true
		elif state.is_cell_free_for_actor(old_p):
			safe_p = old_p
			found_p = true
		if not found_p:
			for d_p: Vector2i in CBTypes.DIRS:
				var adj_p: Vector2i = old_p + d_p
				if state.is_cell_free_for_actor(adj_p):
					safe_p = adj_p
					found_p = true
					break
		if not found_p:
			for d_p2: Vector2i in CBTypes.DIRS:
				var adj_p2: Vector2i = old_p + d_p2
				if state.is_walkable(adj_p2):
					safe_p = adj_p2
					found_p = true
					break
		if not found_p:
			var best_dp: int = 999999
			for gk2: Variant in state.grid.keys():
				var gc2: Vector2i = gk2 as Vector2i
				if state.is_walkable(gc2):
					var dp2: int = CBTypes.manhattan(gc2, old_p)
					if dp2 < best_dp:
						best_dp = dp2
						safe_p = gc2
						found_p = true
		state.prev_player_pos = old_p
		state.player_pos = safe_p
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.PLAYER_DAMAGED,
			old_p,
			safe_p,
			safe_p - old_p,
			-1,
			mv.cause_id,
			"",
			{"displaced_to": safe_p}
		))
	elif pull_set.has(state.player_pos):
		carry_from = state.player_pos
		carry_to = state.player_pos + shift_vec
		state.prev_player_pos = carry_from
		state.player_pos = carry_to
		carried_player = true

	if escaped_crush:
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.CLOSE_CALL,
			state.prev_player_pos if not carried_player else carry_from,
			state.prev_player_pos if not carried_player else carry_from,
			mv.dir,
			-1,
			mv.cause_id
		))

	var cr_snapshot: Array[Vector2i] = mv.preview_cells.duplicate()
	if remaining_w <= 0:
		state.clear_chasm()
		if bool(mv.params.get("restore_window", false)):
			state.torn_cells.clear()
			var rest_res: Dictionary = CBForestBuilder.sync_window_around_center(state, pacing, state.turn_index * 97 + state.window_shape_seed)
			var rest_grown: Array[Vector2i] = rest_res["grown"] as Array[Vector2i]
			if not rest_grown.is_empty():
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.TILES_GROWN,
					rest_grown[0],
					state.window_center,
					Vector2i.ZERO,
					-1,
					mv.cause_id,
					"",
					{"cells": rest_grown}
				))
	else:
		state.chasm_gap_width = remaining_w
		if dir_main > 0:
			var shifted_seam: Dictionary = {}
			for sk_s: Variant in state.chasm_seam_map.keys():
				shifted_seam[int(sk_s)] = int(state.chasm_seam_map[sk_s]) + steps
			state.chasm_seam_map = shifted_seam
		var rem_torn: Array[Vector2i] = []
		for ct_rem: Vector2i in state.chasm_torn_cells:
			if not state.grid.has(ct_rem) and state.torn_cells.has(ct_rem):
				rem_torn.append(ct_rem)
		var rem_bridges: Array[Vector2i] = []
		for br_rem: Vector2i in state.chasm_bridge_cells:
			if state.grid.has(br_rem) and not crush_set.has(br_rem):
				rem_bridges.append(br_rem)
		state.chasm_torn_cells = rem_torn
		state.chasm_bridge_cells = rem_bridges
		state.chasm_age = 0

	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.ARENA_COMPRESSED,
		mv.target_a,
		mv.target_b,
		mv.dir,
		-1,
		mv.cause_id,
		"",
		{
			"moved_cells": moved_dst_cells,
			"crushed_cells": cr_snapshot,
			"steps": steps,
			"shift_vec": shift_vec,
			"carried_player": carried_player,
			"carry_from": carry_from,
			"carry_to": carry_to,
		}
	))
	state.recompute_bounds()
	_refresh_goal_bfs_baseline(state)


static func _intercept_collapse_fall(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent],
	ev_start: int,
	hp_before: int,
	grid_before: int
) -> String:
	state.player_hp = hp_before
	for idx: int in range(events.size() - 1, ev_start - 1, -1):
		if events[idx].type == CBTypes.EventType.PLAYER_DAMAGED:
			events.remove_at(idx)
	var survived: bool = (grid_before <= 1)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.SCENARIO_COLLAPSE_FALL,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_DUNGEON_TEAR,
		"",
		{"survived_to_end": survived}
	))
	return "COLLAPSE_FULL" if survived else "COLLAPSE_EARLY"


static func _execute_shift_row(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent],
	shifted_enemy_ids: Dictionary,
	newly_primed_blasts: Dictionary = {},
	defer_window_shift: bool = false
) -> bool:
	if not bool(mv.params.get("ignore_connectivity", false)) and not CBLichCausality.is_move_connectivity_safe(state, mv):
		return false
	var new_danger: bool = false
	var lanes_dict: Dictionary = CBLichAbilities.get_shift_lanes(mv)
	if lanes_dict.is_empty():
		return false
	var dist: int = clampi(int(mv.params.get("distance", 1)), 1, 3)
	var carry_actors: bool = bool(mv.params.get("carry_actors", true))

	var lane_keys: Array[int] = []
	for lk: Variant in lanes_dict.keys():
		lane_keys.append(int(lk))
	lane_keys.sort()

	for pk: int in lane_keys:
		var lane_check: Array[Vector2i] = lanes_dict[pk] as Array[Vector2i]
		if lane_check.size() < maxi(3, dist + 1):
			return false
		for sc: Vector2i in lane_check:
			if not state.grid.has(sc) or CBLichCausality._is_goal_tile(state.get_tile(sc)):
				return false

	var carried_player: bool = false
	var carry_from: Vector2i = state.player_pos
	var carry_to: Vector2i = state.player_pos
	var edge_anchor: Vector2i = Vector2i.ZERO

	for pk2: int in lane_keys:
		var seg: Array[Vector2i] = lanes_dict[pk2] as Array[Vector2i]
		var ldir: Vector2i = CBLichAbilities.get_lane_dir(mv, pk2)
		var seg_len: int = seg.size()
		edge_anchor = seg[seg_len - 1]

		var orig_tiles: Array[int] = []
		var orig_fuses: Array[int] = []
		var orig_was_new: Array[bool] = []
		var orig_enemies: Array[CBTypes.EnemyState] = []
		var player_idx: int = -1
		for idx: int in range(seg_len):
			var c: Vector2i = seg[idx]
			orig_tiles.append(state.get_tile(c))
			orig_fuses.append(int(state.primed_blasts.get(c, 0)))
			orig_was_new.append(newly_primed_blasts.has(c))
			orig_enemies.append(state.get_enemy_at(c))
			if state.player_pos == c:
				player_idx = idx
			state.primed_blasts.erase(c)
			newly_primed_blasts.erase(c)

		# Exit tail (tiles shifted off the end of this strip)
		for tail_i: int in range(maxi(0, seg_len - dist), seg_len):
			var t_cell: Vector2i = seg[tail_i]
			CBJamHazards.try_crush_incubator_at(state, t_cell, events, "shift")
			if orig_tiles[tail_i] == int(CBTypes.TileType.TREE):
				CBJamHazards.on_object_removed(state, t_cell, events)
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.TREE_FELL_ABYSS,
					t_cell,
					t_cell,
					ldir,
					-1,
					mv.cause_id
				))

		if carry_actors:
			var lane_clamped: bool = false
			for e_i: int in range(maxi(0, seg_len - dist), seg_len):
				var e_cell: Vector2i = seg[e_i]
				var edge_e: CBTypes.EnemyState = orig_enemies[e_i]
				if edge_e != null and state.enemies.has(edge_e):
					state.remove_enemy(edge_e)
					events.append(CBTypes.TurnEvent.new(
						CBTypes.EventType.ENEMY_FELL_ABYSS,
						e_cell,
						e_cell + ldir * dist,
						ldir,
						edge_e.id
					))
			if player_idx >= seg_len - dist:
				lane_clamped = true
				var p_cell: Vector2i = seg[player_idx]
				state.player_hp -= 1
				state.prev_player_pos = p_cell
				state.player_pos = edge_anchor
				if p_cell != edge_anchor:
					carried_player = true
					carry_from = p_cell
					carry_to = edge_anchor
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.PLAYER_DAMAGED,
					p_cell,
					edge_anchor,
					ldir,
					-1,
					mv.cause_id
				))

			# Set vacated trailing slots to FLOOR
			for z_i: int in range(mini(dist, seg_len)):
				state.set_tile(seg[z_i], int(CBTypes.TileType.FLOOR))

			# Place shifted tiles + move interior enemies & player
			var ricochet_shifted: bool = false
			for src_i: int in range(0, seg_len - dist):
				var src: Vector2i = seg[src_i]
				var dst: Vector2i = seg[src_i + dist]
				var tval: int = orig_tiles[src_i]
				var occ_e: CBTypes.EnemyState = orig_enemies[src_i]
				if lane_clamped and dst == edge_anchor:
					state.set_tile(dst, int(CBTypes.TileType.FLOOR))
				else:
					state.set_tile(dst, tval)
					if tval == int(CBTypes.TileType.BLAST_TRAP) and orig_fuses[src_i] > 0:
						state.primed_blasts[dst] = orig_fuses[src_i]
						if orig_was_new[src_i]:
							newly_primed_blasts[dst] = true
				if (
					not ricochet_shifted
					and state.active_ricochet != null
					and ((state.active_ricochet as Dictionary).get("pos", Vector2i.ZERO) as Vector2i) == src
				):
					CBJamHazards.on_object_moved(state, src, dst)
					ricochet_shifted = true

				if occ_e != null and state.enemies.has(occ_e) and not shifted_enemy_ids.has(occ_e.id):
					shifted_enemy_ids[occ_e.id] = true
					if not (lane_clamped and dst == edge_anchor):
						occ_e.pos = dst
						occ_e.has_telegraph = false
						occ_e.telegraph_target = Vector2i.ZERO
						occ_e.telegraph_cells.clear()
						occ_e.telegraph_dir = Vector2i.ZERO
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_MOVED,
							src,
							dst,
							ldir,
							occ_e.id,
							mv.cause_id,
							"",
							{"shifted": true}
						))
				if not lane_clamped and not carried_player and player_idx == src_i:
					carry_from = src
					carry_to = dst
					state.prev_player_pos = src
					state.player_pos = dst
					carried_player = true
		else:
			# Rug-Pull: actors remain stationary while tiles sweep under them by +dist
			var shattered_src: Dictionary = {}
			if player_idx >= 0:
				var p_stay: Vector2i = seg[player_idx]
				var player_hit_tree: bool = false
				for s: int in range(1, mini(dist, player_idx) + 1):
					var src_idx: int = player_idx - s
					if orig_tiles[src_idx] == int(CBTypes.TileType.TREE):
						shattered_src[src_idx] = true
						if not player_hit_tree:
							player_hit_tree = true
							state.player_hp -= 1
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.PLAYER_DAMAGED,
								p_stay,
								p_stay,
								ldir,
								-1,
								mv.cause_id
							))
				if player_idx >= dist and not shattered_src.has(player_idx - dist):
					if orig_tiles[player_idx - dist] == int(CBTypes.TileType.SPIKE_TRAP):
						shattered_src[player_idx - dist] = true
						state.player_hp -= 1
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.TRAP_TRIGGERED,
							p_stay,
							p_stay,
							ldir,
							-1,
							mv.cause_id
						))
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.PLAYER_DAMAGED,
							p_stay,
							p_stay,
							ldir,
							-1,
							mv.cause_id
						))

			for e_stay_i: int in range(seg_len):
				var e_stay: CBTypes.EnemyState = orig_enemies[e_stay_i]
				if e_stay == null or not state.enemies.has(e_stay):
					continue
				var enemy_hit_tree: bool = false
				for s2: int in range(1, mini(dist, e_stay_i) + 1):
					var esrc_idx: int = e_stay_i - s2
					if not shattered_src.has(esrc_idx) and orig_tiles[esrc_idx] == int(CBTypes.TileType.TREE):
						shattered_src[esrc_idx] = true
						if not enemy_hit_tree and state.enemies.has(e_stay):
							enemy_hit_tree = true
							e_stay.hp -= state.rules.tree_hit_enemy_damage
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.TREE_HIT_ENEMY,
								e_stay.pos,
								e_stay.pos,
								ldir,
								e_stay.id,
								mv.cause_id,
								CBLichTaunts.get_special("TREE_HIT_ENEMY")
							))
							if e_stay.hp <= 0:
								state.remove_enemy(e_stay)
								events.append(CBTypes.TurnEvent.new(
									CBTypes.EventType.ENEMY_KILLED,
									e_stay.pos,
									e_stay.pos,
									ldir,
									e_stay.id
								))
				if state.enemies.has(e_stay) and e_stay_i >= dist and not shattered_src.has(e_stay_i - dist):
					if orig_tiles[e_stay_i - dist] == int(CBTypes.TileType.SPIKE_TRAP):
						shattered_src[e_stay_i - dist] = true
						e_stay.hp -= 1
						events.append(CBTypes.TurnEvent.new(
							CBTypes.EventType.ENEMY_HIT,
							e_stay.pos,
							e_stay.pos,
							ldir,
							e_stay.id,
							mv.cause_id,
							"",
							{"hp": e_stay.hp, "max_hp": e_stay.max_hp}
						))
						if e_stay.hp <= 0:
							state.remove_enemy(e_stay)
							events.append(CBTypes.TurnEvent.new(
								CBTypes.EventType.ENEMY_KILLED,
								e_stay.pos,
								e_stay.pos,
								ldir,
								e_stay.id
							))

			for k_w: int in range(seg_len):
				var w_cell: Vector2i = seg[k_w]
				if k_w < dist:
					state.set_tile(w_cell, int(CBTypes.TileType.FLOOR))
				else:
					var src_k: int = k_w - dist
					if shattered_src.has(src_k):
						state.set_tile(w_cell, int(CBTypes.TileType.FLOOR))
					else:
						var t_final: int = orig_tiles[src_k]
						state.set_tile(w_cell, t_final)
						if t_final == int(CBTypes.TileType.BLAST_TRAP) and orig_fuses[src_k] > 0:
							state.primed_blasts[w_cell] = orig_fuses[src_k]
							if orig_was_new[src_k]:
								newly_primed_blasts[w_cell] = true

			# Prime landed BLAST_TRAP under stationary actors
			if player_idx >= 0 and state.get_tile(seg[player_idx]) == int(CBTypes.TileType.BLAST_TRAP):
				_prime_blast_trap_at(state, seg[player_idx], 2, newly_primed_blasts, events)
			for e_b: CBTypes.EnemyState in orig_enemies:
				if e_b != null and state.enemies.has(e_b) and state.get_tile(e_b.pos) == int(CBTypes.TileType.BLAST_TRAP):
					if _prime_blast_trap_at(state, e_b.pos, 1, newly_primed_blasts, events):
						new_danger = true

	var mid_key: int = lane_keys[int(lane_keys.size() / 2)]
	var mid_lane: Array[Vector2i] = lanes_dict[mid_key] as Array[Vector2i]
	state.has_last_shift = true
	state.last_shift_dir = CBLichAbilities.get_lane_dir(mv, mid_key)
	state.last_shift_line = mid_key
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.ROW_SHIFTED,
		mid_lane[0],
		edge_anchor,
		mv.dir,
		-1,
		mv.cause_id,
		"",
		{
			"cells": mv.preview_cells,
			"lane_count": lane_keys.size(),
			"distance": dist,
			"carry_actors": carry_actors,
			"lane_dirs": mv.params.get("lane_dirs", {}),
			"carried_player": carried_player,
			"carry_from": carry_from,
			"carry_to": carry_to,
		}
	))
	_refresh_goal_bfs_baseline(state)
	return new_danger


static func _has_any_legal_step_or_attack(state: CBWorldState) -> bool:
	for d: Vector2i in CBTypes.DIRS:
		var n: Vector2i = state.player_pos + d
		if state.is_walkable(n) or state.get_enemy_at(n) != null:
			return true
	return false


static func _pick_enemy_step(state: CBWorldState, enemy: CBTypes.EnemyState) -> Vector2i:
	var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, enemy.pos, state.player_pos)
	if path.size() >= 2:
		var step: Vector2i = path[1]
		if state.is_cell_free_for_actor(step):
			return step

	var cur_d: int = CBTypes.manhattan(enemy.pos, state.player_pos)
	var best_pos: Vector2i = enemy.pos
	var best_d: int = cur_d
	for d: Vector2i in CBTypes.DIRS:
		var nxt: Vector2i = enemy.pos + d
		if not state.is_cell_free_for_actor(nxt):
			continue
		var nd: int = CBTypes.manhattan(nxt, state.player_pos)
		if nd < best_d:
			best_d = nd
			best_pos = nxt
	return best_pos
