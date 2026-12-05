class_name CBTransitionScenario
extends RefCounted

## Contract for seamless transition cutscenes and future interactive scripted scenarios / minigames.

var id: String = ""
var is_interactive: bool = false
var fall_completes_scenario: bool = false
var target_exit_pos: Vector2i = Vector2i(6, 0)
var _shift_queued: bool = false


func setup_grid(_state: CBWorldState) -> void:
	pass


func build_intro_sequence(_state: CBWorldState) -> Array[Dictionary]:
	var empty: Array[Dictionary] = []
	return empty


func evaluate_step(_state: CBWorldState, _events: Array[CBTypes.TurnEvent]) -> bool:
	return false


func on_player_step(state: CBWorldState, dir: Vector2i, pacing: CBPacingProfile) -> Dictionary:
	var res: Dictionary = CBTurnResolver.resolve_move(state, dir, pacing, null, self)
	var tr: String = String(res.get("transition", ""))
	if tr == "COLLAPSE_EARLY" or tr == "COLLAPSE_FULL":
		return {
			"events": res.get("events", []),
			"transition": tr,
			"new_dangerous_telegraph": false,
			"scenario_completed": true,
		}
	var completed: bool = is_interactive and (state.player_pos == target_exit_pos or tr == "COMPLETE_SCENARIO")
	return {
		"events": res.get("events", []),
		"transition": "COMPLETE_SCENARIO" if completed else tr,
		"new_dangerous_telegraph": bool(res.get("new_dangerous_telegraph", false)),
		"scenario_completed": completed,
	}


func cleanup_to_next_stage(_state: CBWorldState) -> void:
	pass


static func find_for_transition(
	from_biome: CBTypes.Biome,
	to_biome: CBTypes.Biome,
	_next_round: int
) -> CBTransitionScenario:
	if from_biome == CBTypes.Biome.FOREST and to_biome == CBTypes.Biome.CASTLE:
		return create_castle_bridge()
	if from_biome == CBTypes.Biome.CASTLE and to_biome == CBTypes.Biome.DUNGEON:
		return create_dungeon_collapse()
	return null


static func create_castle_bridge() -> CBTransitionScenario:
	return _CastleBridgeScenario.new()


static func create_dungeon_collapse() -> CBTransitionScenario:
	return _DungeonCollapseScenario.new()


static func create_debug_scripted_corridor() -> CBTransitionScenario:
	return _DebugCorridorScenario.new()


class _BiomeIntroScenario extends CBTransitionScenario:
	func _init(p_id: String) -> void:
		id = p_id
		is_interactive = false

	func build_intro_sequence(_state: CBWorldState) -> Array[Dictionary]:
		if id == "transition_to_castle":
			return CBScriptedSequence.build_transition_to_castle()
		return CBScriptedSequence.build_transition_to_dungeon()


class _DebugCorridorScenario extends CBTransitionScenario:
	func _init() -> void:
		id = "debug_scripted_corridor"
		is_interactive = true
		target_exit_pos = Vector2i(6, 0)

	func setup_grid(state: CBWorldState) -> void:
		state.clear_for_new_board()
		state.stage = CBTypes.Stage.SCRIPTED_SCENARIO
		state.biome = CBTypes.Biome.CASTLE
		state.window_center = Vector2i(3, 0)
		state.window_radius = 3
		for y: int in range(-1, 2):
			for x: int in range(0, 7):
				state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
		state.set_tile(Vector2i(2, -1), int(CBTypes.TileType.TREE))
		state.set_tile(target_exit_pos, int(CBTypes.TileType.NEXT_ROUND_PORTAL))
		state.player_pos = Vector2i(0, 0)
		state.prev_player_pos = Vector2i(0, 0)
		state.active_goal_pos = target_exit_pos
		state.active_goal_tile_type = CBTypes.TileType.NEXT_ROUND_PORTAL
		state.has_active_goal = true
		state.lich_cooldown = 10
		state.recompute_bounds()

		var sh: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {
			"axis": 1,
			"center_line": 2,
			"width": 1,
			"distance": 1,
			"carry_actors": true,
			"require_interesting": false,
		})
		if sh != null:
			state.pending_lich_move = sh
			_shift_queued = true

	func build_intro_sequence(_state: CBWorldState) -> Array[Dictionary]:
		return [
			CBScriptedSequence.step_lock_ui(true, true),
			CBScriptedSequence.step_camera("CENTER", 0.90, 0.30),
			CBScriptedSequence.step_lich_say(
				CBLocale.pick("Коридор испытаний ждёт. Доберись до портала.", "The trial corridor awaits. Reach the portal."),
				CBTypes.VoiceTone.MOCKING,
				"DRAMATIC_BANNER",
				false
			),
			CBScriptedSequence.step_camera(null, 1.0, 0.25),
			CBScriptedSequence.step_lock_ui(false, false),
		]

	func on_player_step(state: CBWorldState, dir: Vector2i, pacing: CBPacingProfile) -> Dictionary:
		var target: Vector2i = state.player_pos + dir
		if not state.grid.has(target) or state.get_tile(target) == int(CBTypes.TileType.WALL):
			return {
				"events": [CBTypes.TurnEvent.new(CBTypes.EventType.PLAYER_BUMPED_WALL, state.player_pos, target, dir)],
				"transition": "",
				"new_dangerous_telegraph": false,
				"scenario_completed": false,
			}
		if state.get_tile(target) == int(CBTypes.TileType.TREE):
			return {
				"events": [CBTypes.TurnEvent.new(CBTypes.EventType.PLAYER_BUMPED_TREE, state.player_pos, target, dir)],
				"transition": "",
				"new_dangerous_telegraph": false,
				"scenario_completed": false,
			}
		var evs: Array[CBTypes.TurnEvent] = []
		var old_p: Vector2i = state.player_pos
		state.prev_player_pos = old_p
		state.player_pos = target
		state.last_move_dir = dir
		state.turn_index += 1
		evs.append(CBTypes.TurnEvent.new(CBTypes.EventType.PLAYER_STEP, old_p, target, dir))
		if state.pending_lich_move != null:
			var mv: CBTypes.PendingLichMove = state.pending_lich_move
			state.pending_lich_move = null
			var shifted: Dictionary = {}
			if mv.move == CBTypes.LichMove.SHIFT_ROW:
				CBTurnResolver._execute_shift_row(state, mv, pacing, evs, shifted)
		var done: bool = (state.player_pos == target_exit_pos)
		return {
			"events": evs,
			"transition": "COMPLETE_SCENARIO" if done else "",
			"new_dangerous_telegraph": false,
			"scenario_completed": done,
		}

	func cleanup_to_next_stage(state: CBWorldState) -> void:
		state.pending_lich_move = null
		state.active_scenario_id = ""
		state.active_sequence_id = ""


class _CastleBridgeScenario extends CBTransitionScenario:
	var bridge_wave2_archetype: CBTypes.EnemyArchetype = CBTypes.EnemyArchetype.CHARGER
	var _demo_triggered: bool = false
	var _wave1_triggered: bool = false
	var _wave2_triggered: bool = false
	var _shift_turn_counter: int = 0
	var _shear_toggle: int = 0

	func _init() -> void:
		id = "transition_to_castle"
		is_interactive = true
		target_exit_pos = Vector2i(1, -9)

	func setup_grid(state: CBWorldState) -> void:
		_demo_triggered = false
		_wave1_triggered = false
		_wave2_triggered = false
		_shift_turn_counter = 0
		_shear_toggle = 0

		state.clear_for_new_board()
		state.stage = CBTypes.Stage.SCRIPTED_SCENARIO
		state.biome = CBTypes.Biome.CASTLE
		state.camera_side = int(CBTypes.CameraSide.SOUTH)
		state.camera_mode = int(CBTypes.CameraMode.FOLLOW_HERO)
		state.window_center = Vector2i(1, -3)
		state.window_radius = 6

		for y_f: int in range(1, 3):
			for x_f: int in range(0, 4):
				var p_f := Vector2i(x_f, y_f)
				state.set_tile(p_f, int(CBTypes.TileType.FLOOR))
				state.tile_visual_biome[p_f] = int(CBTypes.Biome.FOREST)
		state.set_tile(Vector2i(0, 2), int(CBTypes.TileType.TREE))
		state.set_tile(Vector2i(3, 2), int(CBTypes.TileType.TREE))

		for y_b: int in range(-7, 1):
			for x_b: int in range(0, 4):
				state.set_tile(Vector2i(x_b, y_b), int(CBTypes.TileType.FLOOR))

		for y_g: int in range(-9, -7):
			for x_g: int in range(0, 4):
				state.set_tile(Vector2i(x_g, y_g), int(CBTypes.TileType.FLOOR))
		state.set_tile(Vector2i(1, -9), int(CBTypes.TileType.NEXT_ROUND_PORTAL))
		state.set_tile(Vector2i(2, -9), int(CBTypes.TileType.NEXT_ROUND_PORTAL))

		state.player_pos = Vector2i(1, 1)
		state.prev_player_pos = Vector2i(1, 1)
		state.active_goal_pos = Vector2i(1, -9)
		state.active_goal_tile_type = CBTypes.TileType.NEXT_ROUND_PORTAL
		state.has_active_goal = true
		state.lich_cooldown = 0

		state.add_enemy(Vector2i(1, -2), 2, true, CBTypes.EnemyArchetype.STALKER)
		state.add_enemy(Vector2i(2, -2), 2, true, CBTypes.EnemyArchetype.STALKER)
		state.recompute_bounds()

	func build_intro_sequence(_state: CBWorldState) -> Array[Dictionary]:
		return CBScriptedSequence.build_transition_to_castle()

	func evaluate_step(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> bool:
		var new_danger: bool = false

		# Tact 1: Silent demo on first step forward
		if not _demo_triggered and state.player_pos.y <= 0:
			_demo_triggered = true
			var demo_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {
				"lane_lines": [-2],
				"dir": Vector2i(1, 0),
				"distance": 3,
				"carry_actors": true,
				"require_interesting": false,
				"respect_repeat_guard": false,
			})
			if demo_mv != null:
				state.pending_lich_move = demo_mv
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.LICH_TELEGRAPHED,
					demo_mv.target_a,
					demo_mv.target_b,
					demo_mv.dir,
					-1,
					demo_mv.cause_id
				))
				return true

		# Tact 4: Gate push disables spawning at y <= -7
		var allow_spawn: bool = state.player_pos.y > -7

		# Tact 2: Wave 1 (2 STALKERs from gate)
		if allow_spawn and not _wave1_triggered and state.player_pos.y <= -2:
			_wave1_triggered = true
			_spawn_from_gate(state, events, CBTypes.EnemyArchetype.STALKER, 2)

		# Tact 3: Wave 2 (1 CHARGER teaser from gate)
		if allow_spawn and not _wave2_triggered and state.player_pos.y <= -5 and _alive_enemy_count(state) <= 1:
			_wave2_triggered = true
			_spawn_from_gate(state, events, bridge_wave2_archetype, 1)

		# Adaptive SHIFT_ROW on the very next turn after Tact 1 (every 1 turn)
		if _demo_triggered and state.pending_lich_move == null:
			_shift_turn_counter += 1
			var adaptive_mv: CBTypes.PendingLichMove = _pick_adaptive_shift(state)
			if adaptive_mv != null:
				state.pending_lich_move = adaptive_mv
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.LICH_TELEGRAPHED,
					adaptive_mv.target_a,
					adaptive_mv.target_b,
					adaptive_mv.dir,
					-1,
					adaptive_mv.cause_id
				))
				new_danger = true

		return new_danger

	func cleanup_to_next_stage(state: CBWorldState) -> void:
		state.camera_mode = int(CBTypes.CameraMode.ARENA_CENTER)
		state.pending_lich_move = null
		state.tile_visual_biome.clear()
		state.active_scenario_id = ""
		state.active_sequence_id = ""

	func _alive_enemy_count(state: CBWorldState) -> int:
		var cnt: int = 0
		for en: CBTypes.EnemyState in state.enemies:
			if en.hp > 0:
				cnt += 1
		return cnt

	func _spawn_from_gate(
		state: CBWorldState,
		events: Array[CBTypes.TurnEvent],
		archetype: CBTypes.EnemyArchetype,
		max_to_spawn: int
	) -> void:
		var spawn_slots: Array[Vector2i] = [
			Vector2i(1, -8),
			Vector2i(2, -8),
			Vector2i(0, -8),
			Vector2i(3, -8),
		]
		var spawned: int = 0
		for slot: Vector2i in spawn_slots:
			if spawned >= max_to_spawn or _alive_enemy_count(state) >= 2:
				break
			if not state.is_cell_free_for_actor(slot):
				continue
			var enemy: CBTypes.EnemyState = state.add_enemy(slot, 2, true, archetype)
			spawned += 1
			var gate_origin := Vector2i(clampi(slot.x, 1, 2), -9)
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.BRIDGE_GATE_SPAWN,
				gate_origin,
				slot,
				Vector2i(0, 1),
				enemy.id,
				CBTypes.CauseId.CAUSE_CASTLE_SHIFT
			))

	func _pick_adaptive_shift(state: CBWorldState) -> CBTypes.PendingLichMove:
		var candidates: Array[Dictionary] = []

		# Candidate 1: 2-row SHEAR during Wave 2 when player is in [-6..-3]
		if _wave2_triggered and state.player_pos.y >= -6 and state.player_pos.y <= -3:
			var y0: int = clampi(state.player_pos.y - 1, -7, -1)
			var shear_dir: Vector2i = Vector2i(1, 0) if (_shear_toggle % 2 == 0) else Vector2i(-1, 0)
			_shear_toggle += 1
			candidates.append({
				"lane_lines": [y0, y0 + 1],
				"pattern": "SHEAR",
				"width": 2,
				"dir": shear_dir,
				"distance": 1,
				"carry_actors": true,
				"require_interesting": false,
				"respect_repeat_guard": false,
			})

		# Candidate 2: Edge-enemy priority (push enemy 1 cell from bridge edge)
		for en: CBTypes.EnemyState in state.enemies:
			if en.hp <= 0 or en.pos.y < -7 or en.pos.y > 0:
				continue
			if en.pos.x <= 1 or en.pos.x >= 2:
				var e_dir: Vector2i = Vector2i(-1, 0) if en.pos.x <= 1 else Vector2i(1, 0)
				candidates.append({
					"lane_lines": [en.pos.y],
					"dir": e_dir,
					"distance": 1,
					"carry_actors": true,
					"require_interesting": false,
					"respect_repeat_guard": false,
				})

		# Candidate 3: Player row or row ahead
		var alt_dir: Vector2i = Vector2i(-1, 0) if (_shift_turn_counter % 4 == 0) else Vector2i(1, 0)
		var p_row: int = clampi(state.player_pos.y, -7, 0)
		var ahead_row: int = clampi(state.player_pos.y - 1, -7, 0)
		for row_y: int in [p_row, ahead_row]:
			candidates.append({
				"lane_lines": [row_y],
				"dir": alt_dir,
				"distance": 1,
				"carry_actors": true,
				"require_interesting": false,
				"respect_repeat_guard": false,
			})
			candidates.append({
				"lane_lines": [row_y],
				"dir": -alt_dir,
				"distance": 1,
				"carry_actors": true,
				"require_interesting": false,
				"respect_repeat_guard": false,
			})

		for opts: Dictionary in candidates:
			var lanes_ok: bool = true
			for ly_v: Variant in (opts.get("lane_lines", []) as Array):
				var ly: int = int(ly_v)
				if ly < -7 or ly > 0:
					lanes_ok = false
					break
			if not lanes_ok:
				continue
			var mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, opts)
			if mv == null:
				continue
			if not _has_bridge_row_overlap(state, mv, 2):
				continue
			if not CBLichCausality.is_move_connectivity_safe(state, mv):
				continue
			return mv
		return null

	func _has_bridge_row_overlap(state: CBWorldState, mv: CBTypes.PendingLichMove, min_overlap: int) -> bool:
		var lanes_dict: Dictionary = CBLichAbilities.get_shift_lanes(mv)
		if lanes_dict.is_empty():
			return false
		var dist: int = clampi(int(mv.params.get("distance", 1)), 1, 3)

		var row_xs: Dictionary = {}
		for y_i: int in range(-9, 3):
			row_xs[y_i] = {}
		for key: Variant in state.grid.keys():
			var p: Vector2i = key as Vector2i
			if CBWorldState.is_passable_tile(int(state.grid[p])) and row_xs.has(p.y):
				(row_xs[p.y] as Dictionary)[p.x] = true

		for lk_v: Variant in lanes_dict.keys():
			var row_y: int = int(lk_v)
			if row_y < -7 or row_y > 0:
				return false
			var seg: Array[Vector2i] = lanes_dict[lk_v] as Array[Vector2i]
			var ldir: Vector2i = CBLichAbilities.get_lane_dir(mv, row_y)
			var seg_len: int = seg.size()
			var new_row_set: Dictionary = {}
			for idx: int in range(seg_len):
				var src_idx: int = idx - dist
				if src_idx >= 0:
					var src_c: Vector2i = seg[src_idx]
					if CBWorldState.is_passable_tile(state.get_tile(src_c)):
						new_row_set[seg[idx].x] = true
				else:
					# Trailing cells become FLOOR in _execute_shift_row
					new_row_set[seg[idx].x] = true
			if ldir.x == 0:
				return false
			row_xs[row_y] = new_row_set

		for y_adj: int in range(-9, 2):
			var s1: Dictionary = row_xs[y_adj] as Dictionary
			var s2: Dictionary = row_xs[y_adj + 1] as Dictionary
			var overlap: int = 0
			for x_k: Variant in s1.keys():
				if s2.has(x_k):
					overlap += 1
			if overlap < min_overlap:
				return false
		return true


class _DungeonCollapseScenario extends CBTransitionScenario:
	var _step_count: int = 0
	var _final_1x1_armed: bool = false

	func _init() -> void:
		id = "transition_to_dungeon"
		is_interactive = true
		fall_completes_scenario = true

	func setup_grid(state: CBWorldState) -> void:
		_step_count = 0
		_final_1x1_armed = false

		state.clear_for_new_board()
		state.stage = CBTypes.Stage.SCRIPTED_SCENARIO
		state.biome = CBTypes.Biome.CASTLE
		state.camera_side = int(CBTypes.CameraSide.SOUTH)
		state.camera_mode = int(CBTypes.CameraMode.ARENA_CENTER)
		state.window_center = Vector2i.ZERO
		state.window_radius = 3

		for y: int in range(-3, 4):
			for x: int in range(-3, 4):
				state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))

		for pillar: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
			state.set_tile(pillar, int(CBTypes.TileType.TREE))

		state.player_pos = Vector2i.ZERO
		state.prev_player_pos = Vector2i.ZERO
		state.has_active_goal = false
		state.lich_cooldown = 0
		state.recompute_bounds()

	func build_intro_sequence(_state: CBWorldState) -> Array[Dictionary]:
		return CBScriptedSequence.build_transition_to_dungeon()

	func evaluate_step(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> bool:
		_step_count += 1
		if state.pending_lich_move != null:
			return false

		var mv: CBTypes.PendingLichMove = null
		var taunt_text: String = ""

		# Phase 3: Sentence 1x1 (Move-Only safe reduction: >2 -> 2 -> 1 -> fall)
		if state.grid.size() <= 4 or _step_count >= 10:
			if state.grid.size() > 2:
				var keep_neighbor: Vector2i = state.player_pos
				var found_nb: bool = false
				for d_k: Vector2i in CBTypes.DIRS:
					var nb_k: Vector2i = state.player_pos + d_k
					if state.is_walkable(nb_k):
						keep_neighbor = nb_k
						found_nb = true
						break
				if not found_nb:
					for k_f: Variant in state.grid.keys():
						var pf: Vector2i = k_f as Vector2i
						if pf != state.player_pos and state.is_walkable(pf):
							keep_neighbor = pf
							break
				var rem_cells: Array[Vector2i] = []
				for k: Variant in state.grid.keys():
					var p: Vector2i = k as Vector2i
					if p != state.player_pos and p != keep_neighbor:
						rem_cells.append(p)
				if rem_cells.is_empty():
					mv = _make_custom_tear([state.player_pos])
				else:
					mv = _make_custom_tear(rem_cells)
			elif state.grid.size() == 2:
				# Tear current player_pos so stepping onto the remaining neighbor leaves exact 1x1
				mv = _make_custom_tear([state.player_pos])
			else:
				_final_1x1_armed = true
				mv = _make_custom_tear([state.player_pos])
				taunt_text = CBLocale.pick("Некуда бежать.", "Nowhere left to run.")
		# Phase 1: Turns 1-3
		elif _step_count <= 3:
			if _step_count == 1:
				taunt_text = CBLocale.pick("Портала нет. Беги.", "There is no portal. Run.")
				mv = CBLichAbilities.build_tear(state, {
					"gap_width": 1,
					"bridge_count": 1,
					"bridge_traps": false,
					"jagged": false,
				})
				if mv != null:
					mv.params["ignore_connectivity"] = true
				else:
					mv = _build_outer_slice_tear(state, 7, false)
			else:
				mv = _try_collapse_shift(state)
				if mv == null:
					mv = _build_outer_slice_tear(state, 8, false)
		# Phase 2: Turns 4-9
		else:
			if _step_count % 2 == 0:
				mv = _try_collapse_shift(state)
			if mv == null:
				mv = _build_outer_slice_tear(state, 5, true)
			if _step_count == 4:
				taunt_text = CBLocale.pick("Меньше пола…", "Less floor…")
			elif _step_count == 6:
				taunt_text = CBLocale.pick("Куда теперь?", "Where to now?")
			elif _step_count == 8:
				taunt_text = CBLocale.pick("Почти некуда бежать.", "Almost nowhere to run.")

		if mv == null:
			mv = _build_outer_slice_tear(state, 4, false)
		if mv == null:
			return false

		state.pending_lich_move = mv
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.LICH_TELEGRAPHED,
			mv.target_a,
			mv.target_b,
			mv.dir,
			-1,
			mv.cause_id,
			taunt_text
		))
		return true

	func cleanup_to_next_stage(state: CBWorldState) -> void:
		state.pending_lich_move = null
		state.active_scenario_id = ""
		state.active_sequence_id = ""
		state.camera_mode = int(CBTypes.CameraMode.ARENA_CENTER)

	func _make_custom_tear(cells: Array[Vector2i]) -> CBTypes.PendingLichMove:
		if cells.is_empty():
			return null
		return CBTypes.PendingLichMove.new(
			CBTypes.LichMove.CUSTOM_TEAR,
			CBTypes.CauseId.CAUSE_DUNGEON_TEAR,
			cells[0],
			cells[cells.size() - 1],
			Vector2i.ZERO,
			cells
		)

	func _try_collapse_shift(state: CBWorldState) -> CBTypes.PendingLichMove:
		var axis_choice: int = 0 if (_step_count % 4 == 0) else 1
		var center_l: int = state.player_pos.y if axis_choice == 0 else state.player_pos.x
		var mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {
			"axis": axis_choice,
			"center_line": center_l,
			"width": 2,
			"distance": 1,
			"carry_actors": true,
			"require_interesting": false,
			"respect_repeat_guard": false,
		})
		if mv != null:
			mv.params["ignore_connectivity"] = true
		return mv

	func _build_outer_slice_tear(state: CBWorldState, count_target: int, include_trail: bool) -> CBTypes.PendingLichMove:
		var candidates: Array[Vector2i] = []
		for k: Variant in state.grid.keys():
			var p: Vector2i = k as Vector2i
			if p != state.player_pos:
				candidates.append(p)
		if candidates.is_empty():
			return null

		candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: int = CBTypes.manhattan(a, state.player_pos)
			var db: int = CBTypes.manhattan(b, state.player_pos)
			if da != db:
				return da > db
			return a.length_squared() > b.length_squared()
		)

		var picked: Array[Vector2i] = []
		if include_trail and state.prev_player_pos != state.player_pos and state.grid.has(state.prev_player_pos):
			picked.append(state.prev_player_pos)

		for c: Vector2i in candidates:
			if picked.size() >= count_target:
				break
			if not picked.has(c):
				picked.append(c)

		# Leave at least 1 cell (player_pos) until Phase 3 1x1 sentence
		if picked.size() >= state.grid.size() and state.grid.size() > 1:
			picked.resize(state.grid.size() - 1)
		return _make_custom_tear(picked)
