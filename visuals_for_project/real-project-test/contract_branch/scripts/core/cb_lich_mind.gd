class_name CBLichMind
extends RefCounted

## Embedding-led Director Brain + 1-Ply Lookahead + Lightweight Player Habit Profiling.
## Evaluates once per turn in Phase 4 (pure core logic, zero scene-tree dependencies).

enum Mood {
	OBSERVE,
	PLAYFUL,
	HERD,
	AMBUSH,
	CATASTROPHE,
	MERCY_TEST,
}

# Axes of the 6D Decision Embedding Space:
# [0] direct_threat   - immediate HP hazard / Rug-Pull / trap under predicted path
# [1] path_disrupt    - increases BFS distance to Beacon/Portal or blocks direct lane
# [2] board_reshape   - shifts rows, swaps obstacles, closes or alters ground geometry
# [3] combo_setup     - lays mines/traps/summons/guard-rooms for multi-turn tension
# [4] spectacle       - set-piece event/catastrophe (cross-split, split-tear, abyss cascade, 5-row wave)
# [5] give_space      - breathing room (OBSERVE), avoids choking player under high stress

const AXIS_COUNT: int = 6
const HISTORY_LIMIT: int = 8
const RECENT_MOVES_LIMIT: int = 5

var mood: Mood = Mood.PLAYFUL
var mood_hold_turns: int = 0

var stress: float = 0.0
var boredom: float = 0.0
var respect: float = 0.0
var boldness: float = 0.25
var hp_ratio: float = 1.0
var recent_damage_turns: int = 0

var pos_history: Array[Vector2i] = []
var dir_history: Array[Vector2i] = []
var goal_delta_history: Array[int] = []
var recent_lich_moves: Array[int] = []

var player_intent: String = "EXPLORE"
var rush_score: float = 0.0
var combat_score: float = 0.0
var hesitation_score: float = 0.0

# Persistent cross-round player habits (reset on new run only)
var habit_trap_breaker: float = 0.0
var habit_edge_baiter: float = 0.0
var close_call_streak: int = 0

var pending_event_trigger: String = ""
var active_gambit: String = ""
var aborted_label: String = ""
var aborted_cooldown: int = 0

var _prev_goal_dist: int = 999
var _had_prev_goal_dist: bool = false

# Telemetry / Mind-Reading Snapshot (read by F5 overlay & stress logs)
var last_target_vec: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var last_chosen_label: String = "NONE"
var last_chosen_score: float = 0.0
var last_top_candidates: Array[Dictionary] = []


func reset_for_new_run() -> void:
	habit_trap_breaker = 0.0
	habit_edge_baiter = 0.0
	reset_for_new_board(1, CBTypes.Biome.FOREST)


func reset_for_new_board(round_idx: int, biome: CBTypes.Biome) -> void:
	stress = 0.05
	boredom = 0.0
	respect = 0.0
	recent_damage_turns = 0
	close_call_streak = 0
	pending_event_trigger = ""
	active_gambit = ""
	aborted_label = ""
	aborted_cooldown = 0
	mood = Mood.PLAYFUL if biome == CBTypes.Biome.FOREST else (Mood.HERD if biome == CBTypes.Biome.CASTLE else Mood.AMBUSH)
	mood_hold_turns = 0
	pos_history.clear()
	dir_history.clear()
	goal_delta_history.clear()
	recent_lich_moves.clear()
	player_intent = "EXPLORE"
	rush_score = 0.0
	combat_score = 0.0
	hesitation_score = 0.0
	_prev_goal_dist = 999
	_had_prev_goal_dist = false
	boldness = _compute_boldness(biome, round_idx, 0)
	last_target_vec = [0.2, 0.3, 0.3, 0.2, 0.1, 0.2]
	last_chosen_label = "IDLE"
	last_chosen_score = 0.0
	last_top_candidates.clear()


static func mood_name(m: Mood) -> String:
	match m:
		Mood.OBSERVE:
			return "OBSERVE"
		Mood.PLAYFUL:
			return "PLAYFUL"
		Mood.HERD:
			return "HERD"
		Mood.AMBUSH:
			return "AMBUSH"
		Mood.CATASTROPHE:
			return "CATASTROPHE"
		Mood.MERCY_TEST:
			return "MERCY_TEST"
		_:
			return "UNKNOWN"


func _compute_boldness(biome: CBTypes.Biome, round_idx: int, beacons_claimed: int) -> float:
	var base: float = 0.25
	if biome == CBTypes.Biome.CASTLE:
		base = 0.56
	elif biome == CBTypes.Biome.DUNGEON:
		base = 0.80
	var round_bonus: float = clampf(float(maxi(0, round_idx - 1)) * 0.03, 0.0, 0.12)
	var beacon_bonus: float = float(beacons_claimed) * 0.09
	return clampf(base + round_bonus + beacon_bonus, 0.15, 1.0)


func observe_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	hp_ratio = clampf(float(state.player_hp) / float(maxi(1, state.player_max_hp)), 0.0, 1.0)
	boldness = _compute_boldness(state.biome, state.round_index, state.beacons_claimed)

	var took_damage: bool = false
	var saw_close_call: bool = false
	var saw_enemy_kill: bool = false
	var saw_spectacle: bool = false
	var saw_lich_exec: bool = false
	var saw_player_step: bool = false

	for ev: CBTypes.TurnEvent in events:
		match ev.type:
			CBTypes.EventType.PLAYER_STEP:
				saw_player_step = true
			CBTypes.EventType.PLAYER_DAMAGED:
				took_damage = true
			CBTypes.EventType.CLOSE_CALL:
				saw_close_call = true
			CBTypes.EventType.BEACON_CLAIMED:
				pending_event_trigger = "BEACON_CLAIMED"
				respect = clampf(respect + 0.08, 0.0, 1.0)
			CBTypes.EventType.PORTAL_OPENED:
				pending_event_trigger = "PORTAL_OPENED"
			CBTypes.EventType.ENEMY_KILLED:
				saw_enemy_kill = true
				respect = clampf(respect + 0.14, 0.0, 1.0)
				if state.enemies.is_empty():
					pending_event_trigger = "ENEMY_KILLED"
			CBTypes.EventType.ENEMY_FELL_ABYSS:
				saw_enemy_kill = true
				habit_edge_baiter = clampf(habit_edge_baiter + 0.18, 0.0, 1.0)
				respect = clampf(respect + 0.16, 0.0, 1.0)
			CBTypes.EventType.TREE_HIT_ENEMY:
				habit_edge_baiter = clampf(habit_edge_baiter + 0.10, 0.0, 1.0)
				respect = clampf(respect + 0.12, 0.0, 1.0)
			CBTypes.EventType.TRAP_BLOCKED, CBTypes.EventType.SWAP_BLOCKED:
				habit_trap_breaker = clampf(habit_trap_breaker + 0.18, 0.0, 1.0)
				respect = clampf(respect + 0.10, 0.0, 1.0)
				saw_lich_exec = true
			CBTypes.EventType.ARENA_TORN, CBTypes.EventType.ARENA_SPLIT, CBTypes.EventType.ARENA_COMPRESSED:
				saw_spectacle = true
				saw_lich_exec = true
			CBTypes.EventType.ROW_SHIFTED:
				saw_lich_exec = true
				if int(ev.extra.get("lane_count", 1)) >= 3 or int(ev.extra.get("distance", 1)) >= 2:
					saw_spectacle = true
			CBTypes.EventType.BLAST_DETONATED:
				saw_spectacle = true
			CBTypes.EventType.SWAP_EXECUTED, CBTypes.EventType.TREE_PUSHED, CBTypes.EventType.TRAP_PLACED, CBTypes.EventType.BLAST_TRAP_PLACED, CBTypes.EventType.ENEMY_SUMMONED, CBTypes.EventType.TREE_FELL_ABYSS, CBTypes.EventType.SUMMON_BLOCKED:
				saw_lich_exec = true

	if aborted_cooldown > 0:
		aborted_cooldown -= 1
		if aborted_cooldown == 0:
			aborted_label = ""
	if state.turns_since_lich == 0 and not saw_lich_exec and last_chosen_label != "" and last_chosen_label != "OBSERVE" and last_chosen_label != "IDLE":
		aborted_label = last_chosen_label
		aborted_cooldown = 3

	if took_damage:
		recent_damage_turns = 3
		close_call_streak = 0
	elif recent_damage_turns > 0:
		recent_damage_turns -= 1

	if saw_close_call:
		close_call_streak += 1
		respect = clampf(respect + 0.10, 0.0, 1.0)
		if close_call_streak >= 2 and pending_event_trigger == "":
			pending_event_trigger = "CLOSE_CALL_STREAK"
	elif saw_player_step:
		close_call_streak = maxi(0, close_call_streak - 1)

	if not saw_enemy_kill and not saw_close_call:
		respect = clampf(respect - 0.025, 0.0, 1.0)

	# Calculate board threat / player stress
	var telegraphed_enemies: int = 0
	for e: CBTypes.EnemyState in state.enemies:
		if e.has_telegraph:
			telegraphed_enemies += 1

	var imminent_blasts: int = 0
	for bk: Variant in state.primed_blasts.keys():
		if int(state.primed_blasts[bk]) <= 1:
			imminent_blasts += 1

	var raw_stress: float = 0.0
	raw_stress += float(telegraphed_enemies) * 0.24
	raw_stress += float(maxi(0, state.enemies.size() - telegraphed_enemies)) * 0.12
	raw_stress += float(imminent_blasts) * 0.22 + float(maxi(0, state.primed_blasts.size() - imminent_blasts)) * 0.10
	if state.chasm_active:
		raw_stress += 0.16
	if recent_damage_turns > 0:
		raw_stress += 0.22 * (float(recent_damage_turns) / 3.0)
	if state.player_hp <= 2:
		raw_stress += 0.24 if state.player_hp <= 1 else 0.12
	if saw_close_call:
		raw_stress += 0.10
	raw_stress = clampf(raw_stress, 0.0, 1.0)

	if raw_stress > stress:
		stress = lerpf(stress, raw_stress, 0.65)
	else:
		stress = clampf(lerpf(stress, raw_stress, 0.35), 0.0, 1.0)

	# Boredom rises on quiet turns and cools down on dramatic events
	if saw_spectacle:
		boredom = maxf(0.0, boredom - 0.50)
	elif saw_lich_exec or saw_close_call or saw_enemy_kill:
		boredom = maxf(0.0, boredom - 0.18)
	else:
		boredom = clampf(boredom + (0.14 if state.turns_since_lich >= 1 else 0.08), 0.0, 1.0)

	# Update player trajectory ring buffers
	pos_history.append(state.player_pos)
	if pos_history.size() > HISTORY_LIMIT:
		pos_history.remove_at(0)
	if saw_player_step and state.last_move_dir != Vector2i.ZERO:
		dir_history.append(state.last_move_dir)
		if dir_history.size() > HISTORY_LIMIT:
			dir_history.remove_at(0)

	var cur_goal_dist: int = CBForestBuilder.compute_goal_distance(state)
	if _had_prev_goal_dist and cur_goal_dist < 900 and _prev_goal_dist < 900:
		var delta_g: int = _prev_goal_dist - cur_goal_dist
		goal_delta_history.append(delta_g)
		if goal_delta_history.size() > HISTORY_LIMIT:
			goal_delta_history.remove_at(0)
	_prev_goal_dist = cur_goal_dist
	_had_prev_goal_dist = (cur_goal_dist < 900)

	_update_player_intent(state, saw_enemy_kill)
	_update_mood(state)


func _update_player_intent(state: CBWorldState, saw_enemy_kill: bool) -> void:
	var positive_steps: int = 0
	for gd: int in goal_delta_history:
		if gd > 0:
			positive_steps += 1
	rush_score = float(positive_steps) / float(maxi(1, goal_delta_history.size()))

	# Hesitation: revisiting same tiles within last 6 turns
	var unique_pos: Dictionary = {}
	for p: Vector2i in pos_history:
		unique_pos[p] = true
	if pos_history.size() >= 4:
		var uniq_ratio: float = float(unique_pos.size()) / float(pos_history.size())
		hesitation_score = clampf((1.0 - uniq_ratio) * 1.6, 0.0, 1.0)
	else:
		hesitation_score = 0.0

	var near_enemy: bool = false
	for e: CBTypes.EnemyState in state.enemies:
		if CBTypes.manhattan(e.pos, state.player_pos) <= 2:
			near_enemy = true
			break
	if saw_enemy_kill:
		combat_score = clampf(combat_score + 0.35, 0.0, 1.0)
	elif near_enemy:
		combat_score = clampf(combat_score + 0.15, 0.0, 1.0)
	else:
		combat_score = clampf(combat_score - 0.12, 0.0, 1.0)

	if combat_score >= 0.45:
		player_intent = "COMBAT"
	elif rush_score >= 0.62:
		player_intent = "RUSH"
	elif hesitation_score >= 0.45:
		player_intent = "CAUTIOUS"
	else:
		player_intent = "EXPLORE"


func _update_mood(state: CBWorldState) -> void:
	if state.player_hp <= 1 or (hp_ratio <= 0.41 and recent_damage_turns >= 2):
		mood = Mood.MERCY_TEST
		mood_hold_turns = 2
		return

	if not pending_event_trigger.is_empty():
		mood = Mood.CATASTROPHE if boldness >= 0.42 else Mood.AMBUSH
		mood_hold_turns = 2
		return

	if boredom >= 0.72 and stress < 0.70:
		mood = Mood.CATASTROPHE if boldness >= 0.45 else Mood.AMBUSH
		mood_hold_turns = 2
		return

	if stress >= 0.72 and state.queued_lich_moves.is_empty():
		mood = Mood.OBSERVE
		mood_hold_turns = 1
		return

	if mood_hold_turns > 0:
		mood_hold_turns -= 1
		return

	if state.biome == CBTypes.Biome.FOREST:
		if player_intent == "RUSH":
			mood = Mood.HERD
		else:
			mood = Mood.PLAYFUL
	elif state.biome == CBTypes.Biome.CASTLE:
		if player_intent == "RUSH" or respect >= 0.45:
			mood = Mood.HERD
		else:
			mood = Mood.AMBUSH
	else:
		if boredom >= 0.45 or state.chasm_active:
			mood = Mood.CATASTROPHE if (not state.chasm_active and stress < 0.55) else Mood.AMBUSH
		elif player_intent == "RUSH":
			mood = Mood.HERD
		else:
			mood = Mood.AMBUSH
	mood_hold_turns = 2


## Layer 1 + Layer 2: Compute continuous 6D desired behavior embedding vector.
## [0: direct_threat, 1: path_disrupt, 2: board_reshape, 3: combo_setup, 4: spectacle, 5: give_space]
func compute_target_vector(state: CBWorldState) -> Array[float]:
	var v: Array[float] = [
		0.20 + boldness * 0.42 + combat_score * 0.15 - stress * 0.35,
		0.30 + rush_score * 0.45 + boldness * 0.15,
		0.32 + boldness * 0.30 + (0.20 if state.biome != CBTypes.Biome.FOREST else 0.10),
		0.24 + boldness * 0.25 + habit_trap_breaker * 0.22 + (0.18 if not state.enemies.is_empty() else 0.0),
		0.12 + boredom * 0.65 + (0.48 if not pending_event_trigger.is_empty() else 0.0) + boldness * 0.25,
		clampf(stress * 0.92 + (1.0 - hp_ratio) * 0.48 - boredom * 0.30, 0.0, 1.35),
	]

	match mood:
		Mood.OBSERVE:
			v[5] += 0.55
			v[0] *= 0.45
		Mood.MERCY_TEST:
			v[0] *= 0.25
			v[1] += 0.35
			v[2] += 0.25
			v[5] += 0.45
		Mood.PLAYFUL:
			v[1] += 0.28
			v[2] += 0.28
			v[3] += 0.18
			v[4] += 0.12
		Mood.HERD:
			v[1] += 0.42
			v[2] += 0.30
		Mood.AMBUSH:
			v[0] += 0.28
			v[3] += 0.38
			v[2] += 0.15
		Mood.CATASTROPHE:
			v[4] += 0.68
			v[2] += 0.25
			v[1] += 0.20

	# If a chasm has stayed open too long, encourage finishing or reshaping it
	if state.chasm_active and state.chasm_age >= 2:
		v[2] += 0.35
		v[4] += 0.25

	for i: int in range(AXIS_COUNT):
		v[i] = maxf(0.0, v[i])
	return v


## Layer 3: Predict probability P(cell) over the player's walkable orthogonal neighbors next turn.
func predict_player_next_probs(state: CBWorldState) -> Dictionary:
	var probs: Dictionary = {}
	var target: Vector2i = state.active_goal_pos if (state.has_active_goal and state.grid.has(state.active_goal_pos)) else CBForestBuilder.find_frontier_cell(state)
	var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, state.player_pos, target)
	var next_on_path: Vector2i = path[1] if path.size() >= 2 else state.player_pos

	var raw_weights: Dictionary = {}
	var sum_w: float = 0.0
	for d: Vector2i in CBTypes.DIRS:
		var cand: Vector2i = state.player_pos + d
		if not state.is_walkable(cand):
			continue
		var w: float = 1.0
		if cand == next_on_path:
			w += 2.6 * (0.4 + rush_score)
		if d == state.last_move_dir:
			w += 0.9
		if state.get_tile(cand) == int(CBTypes.TileType.SPIKE_TRAP):
			w *= 0.25
		if state.primed_blasts.has(cand) and int(state.primed_blasts[cand]) <= 1:
			w *= 0.20

		# Enemy adjacency or attack telegraph reaction
		var adj_enemy: bool = false
		for e: CBTypes.EnemyState in state.enemies:
			if CBTypes.manhattan(e.pos, cand) == 1:
				adj_enemy = true
			if e.has_telegraph and (e.telegraph_target == cand or e.telegraph_cells.has(cand)):
				w *= 0.20
		if adj_enemy and combat_score >= 0.45:
			w += 1.4

		# Check active Lich telegraph swap/trap lure habit
		if state.pending_lich_move != null and state.pending_lich_move.target_a == cand:
			w += habit_trap_breaker * 1.1

		raw_weights[cand] = w
		sum_w += w

	if sum_w <= 0.0001:
		return probs
	for k: Variant in raw_weights.keys():
		var c: Vector2i = k as Vector2i
		probs[c] = float(raw_weights[c]) / sum_w
	return probs


func decide_next_move(state: CBWorldState, pacing: CBPacingProfile) -> CBTypes.PendingLichMove:
	last_target_vec = compute_target_vector(state)
	var p_probs: Dictionary = predict_player_next_probs(state)
	var base_goal_dist: int = CBForestBuilder.compute_goal_distance(state)

	var candidates: Array[Dictionary] = _gather_candidates(state, pacing)
	var scored: Array[Dictionary] = []

	for cand: Dictionary in candidates:
		var eval_res: Dictionary = _score_candidate(state, cand, last_target_vec, p_probs, base_goal_dist)
		scored.append(eval_res)

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) > float(b["score"])
	)

	last_top_candidates.clear()
	for idx: int in range(mini(3, scored.size())):
		var item: Dictionary = scored[idx]
		last_top_candidates.append({
			"label": String(item["label"]),
			"score": float(item["score"]),
			"reason": String(item["reason"]),
		})

	if scored.is_empty():
		last_chosen_label = "OBSERVE"
		last_chosen_score = 0.0
		return null

	var winner: Dictionary = scored[0]
	last_chosen_label = String(winner["label"])
	last_chosen_score = float(winner["score"])
	active_gambit = String(winner.get("gambit", ""))

	var mv: CBTypes.PendingLichMove = winner.get("move", null) as CBTypes.PendingLichMove
	if mv == null:
		# OBSERVE selected intentionally: let pending_event_trigger stay only if not consumed, cool stress slightly
		return null

	# Enqueue follow-up steps if this is a multi-turn gambit/catastrophe
	var q_list: Array = winner.get("queued", [])
	for qv: Variant in q_list:
		var qmv: CBTypes.PendingLichMove = qv as CBTypes.PendingLichMove
		if qmv != null:
			state.queued_lich_moves.append(qmv)

	if not pending_event_trigger.is_empty() and String(winner.get("is_spectacle", "false")) == "true":
		pending_event_trigger = ""

	if not String(winner.get("is_spectacle", "false")) == "false":
		boredom = maxf(0.0, boredom - 0.35)

	recent_lich_moves.append(int(mv.move))
	if recent_lich_moves.size() > RECENT_MOVES_LIMIT:
		recent_lich_moves.remove_at(0)

	return mv


func _gather_candidates(state: CBWorldState, pacing: CBPacingProfile) -> Array[Dictionary]:
	var cands: Array[Dictionary] = []

	# 0. Intentional Pause (OBSERVE): always available when not strictly trapped
	cands.append({
		"label": "OBSERVE",
		"move": null,
		"vec": [0.0, 0.0, 0.0, 0.0, 0.0, 1.0],
		"reason": "breathing_room",
		"is_spectacle": "false",
	})

	# 1. Beacon Guard Summon slot (preserving pacing spawn limit per biome)
	var max_spawns: int = 1 if state.biome == CBTypes.Biome.FOREST else 2
	if state.beacons_claimed >= 1 and state.enemies_spawned_in_round < max_spawns and state.enemies.is_empty():
		var sum_mv: CBTypes.PendingLichMove = CBLichAbilities.build_summon(state)
		if sum_mv != null:
			cands.append({
				"label": "SUMMON_GUARD",
				"move": sum_mv,
				"vec": [0.55, 0.45, 0.15, 0.85, 0.25, 0.0],
				"reason": "beacon_guard",
				"is_spectacle": "false",
			})

	# 2. Active Chasm follow-ups (DUNGEON / CASTLE SPLIT_TEAR)
	if state.chasm_active:
		if state.chasm_age >= 1:
			var comp_full: CBTypes.PendingLichMove = CBLichAbilities.build_compress(state, {"steps": 0})
			if comp_full != null:
				cands.append({
					"label": "COMPRESS_FULL",
					"move": comp_full,
					"vec": [0.75, 0.35, 0.90, 0.40, 0.70, 0.0],
					"reason": "slam_chasm_shut",
					"is_spectacle": "true",
				})
			if state.chasm_gap_width >= 2:
				var comp_step: CBTypes.PendingLichMove = CBLichAbilities.build_compress(state, {"steps": 1})
				if comp_step != null:
					cands.append({
						"label": "COMPRESS_STEP",
						"move": comp_step,
						"vec": [0.55, 0.45, 0.75, 0.50, 0.45, 0.0],
						"reason": "narrow_chasm",
						"is_spectacle": "false",
					})
		if state.biome == CBTypes.Biome.DUNGEON and state.chasm_gap_width <= 3:
			var expand_mv: CBTypes.PendingLichMove = CBLichAbilities.build_expand_tear(state)
			if expand_mv != null:
				cands.append({
					"label": "EXPAND_CHASM",
					"move": expand_mv,
					"vec": [0.65, 0.80, 0.75, 0.35, 0.95, 0.0],
					"reason": "widen_chasm",
					"is_spectacle": "true",
				})

	# 3. Standard tactical moves
	var push_mv: CBTypes.PendingLichMove = CBLichAbilities.build_push_tree(state)
	if push_mv != null:
		cands.append({
			"label": "PUSH_TREE",
			"move": push_mv,
			"vec": [0.78, 0.35, 0.55, 0.45, 0.25, 0.0],
			"reason": "line_attack",
			"is_spectacle": "false",
		})

	var stall_swap: CBTypes.PendingLichMove = CBLichCausality._try_roam_or_stall_swap(state)
	if stall_swap != null:
		cands.append({
			"label": "SWAP_OBSTACLE",
			"move": stall_swap,
			"vec": [0.10, 0.78, 0.65, 0.25, 0.10, 0.0],
			"reason": "block_route",
			"is_spectacle": "false",
		})

	# 4. Biome-specific Tricks, Variations & Signature Gambits
	if state.biome == CBTypes.Biome.FOREST:
		# Act 1 Gambit: Simultaneous 2-tree wall + optional 3rd push ("FOREST_WALL")
		var fwall_mv: CBTypes.PendingLichMove = CBLichAbilities.build_forest_wall_prank(state)
		if fwall_mv != null:
			cands.append({
				"label": "FOREST_WALL_GAMBIT",
				"move": fwall_mv,
				"vec": [0.35, 0.92, 0.75, 0.45, 0.55, 0.0],
				"reason": "multi_block_wall",
				"gambit": "FOREST_WALL",
				"is_spectacle": "true",
			})

	elif state.biome == CBTypes.Biome.CASTLE:
		_append_castle_and_shift_candidates(state, cands)

	elif state.biome == CBTypes.Biome.DUNGEON:
		_append_castle_and_shift_candidates(state, cands)
		_append_dungeon_candidates(state, cands)

	# Ensure turns_since_progress >= stall_pressure pushes an action rather than passive stalling
	if state.turns_since_progress >= pacing.stall_pressure_turns and cands.size() > 1:
		for c_st: Dictionary in cands:
			if c_st["move"] == null:
				(c_st["vec"] as Array)[5] = 0.05
	return cands


func _append_castle_and_shift_candidates(state: CBWorldState, cands: Array[Dictionary]) -> void:
	var w_pref: int = 3 if state.window_radius >= 4 else 2

	# Standard multi-row shift
	var sh_std: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {"width": w_pref, "distance": 1, "carry_actors": true})
	if sh_std != null:
		cands.append({
			"label": "SHIFT_UNIFORM",
			"move": sh_std,
			"vec": [0.35, 0.60, 0.85, 0.30, 0.35, 0.0],
			"reason": "conveyor_shift",
			"is_spectacle": "false",
		})

	# Distance-2 push shift
	var sh_d2: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {"width": w_pref, "distance": 2, "carry_actors": true})
	if sh_d2 != null:
		cands.append({
			"label": "SHIFT_DIST2",
			"move": sh_d2,
			"vec": [0.58, 0.68, 0.90, 0.35, 0.55, 0.0],
			"reason": "deep_conveyor",
			"is_spectacle": "false",
		})

	# Rug-Pull: sweep trees/traps under stationary actors
	var sh_rug: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {"width": w_pref, "distance": 2, "carry_actors": false, "require_threat": true})
	if sh_rug == null:
		sh_rug = CBLichAbilities.build_shift(state, {"width": 2, "distance": 1, "carry_actors": false, "require_threat": true})
	if sh_rug != null:
		cands.append({
			"label": "RUG_PULL",
			"move": sh_rug,
			"vec": [0.92, 0.40, 0.65, 0.65, 0.45, 0.0],
			"reason": "sweep_under_feet",
			"is_spectacle": "false",
		})

	# Shear opposite lanes
	var sh_shear: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {"width": w_pref, "pattern": "SHEAR", "distance": 1, "carry_actors": true})
	if sh_shear != null:
		cands.append({
			"label": "SHIFT_SHEAR",
			"move": sh_shear,
			"vec": [0.45, 0.72, 0.88, 0.40, 0.55, 0.0],
			"reason": "counter_shear",
			"is_spectacle": "false",
		})

	# Double shift in 1 turn (composite)
	var dbl_sh: CBTypes.PendingLichMove = CBLichAbilities.build_castle_double_shift_one_turn(state)
	if dbl_sh != null:
		cands.append({
			"label": "DOUBLE_SHIFT_COMBO",
			"move": dbl_sh,
			"vec": [0.65, 0.75, 0.95, 0.55, 0.72, 0.0],
			"reason": "dual_axis_shift",
			"gambit": "DOUBLE_SHIFT",
			"is_spectacle": "true",
		})

	# Spike trap
	var spike_mv: CBTypes.PendingLichMove = CBLichAbilities.build_trap(state, {"kind": "SPIKE"})
	if spike_mv != null:
		cands.append({
			"label": "PLACE_SPIKE",
			"move": spike_mv,
			"vec": [0.48, 0.55, 0.15, 0.82, 0.10, 0.0],
			"reason": "trap_choke",
			"is_spectacle": "false",
		})

	# Act 2 Signature Gambits / Set-Pieces (CASTLE focus)
	if state.biome == CBTypes.Biome.CASTLE:
		if not state.chasm_active:
			var split_tear: CBTypes.PendingLichMove = CBLichAbilities.build_split_tear(state, {"bridge_count": 2, "bridge_traps": true})
			if split_tear != null:
				cands.append({
					"label": "SPLIT_TEAR",
					"move": split_tear,
					"vec": [0.55, 0.85, 0.90, 0.50, 0.92, 0.0],
					"reason": "tear_arena_apart",
					"gambit": "SPLIT_TEAR",
					"is_spectacle": "true",
				})

		if state.queued_lich_moves.is_empty():
			var cross_wave: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_castle_cross_split_gambit(state, {"distance": 2})
			if cross_wave.size() >= 2:
				var q_rest: Array[CBTypes.PendingLichMove] = []
				for qi: int in range(1, cross_wave.size()):
					q_rest.append(cross_wave[qi])
				cands.append({
					"label": "CROSS_SPLIT_GAMBIT",
					"move": cross_wave[0],
					"queued": q_rest,
					"vec": [0.50, 0.80, 0.95, 0.45, 0.98, 0.0],
					"reason": "half_arena_cross_split",
					"gambit": "CROSS_SPLIT",
					"is_spectacle": "true",
				})

			if state.window_radius >= 4:
				var exp5: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_shift_wave(state, {"preset": "EXPAND_5", "distance": 1, "carry_actors": true})
				if not exp5.is_empty():
					var q_exp5: Array[CBTypes.PendingLichMove] = []
					for ei: int in range(1, exp5.size()):
						q_exp5.append(exp5[ei])
					cands.append({
						"label": "WAVE_EXPAND_5",
						"move": exp5[0],
						"queued": q_exp5,
						"vec": [0.45, 0.65, 0.90, 0.35, 0.90, 0.0],
						"reason": "5_row_wave",
						"gambit": "EXPAND_5",
						"is_spectacle": "true",
					})


func _append_dungeon_candidates(state: CBWorldState, cands: Array[Dictionary]) -> void:
	var blast_mv: CBTypes.PendingLichMove = CBLichAbilities.build_trap(state, {"kind": "BLAST", "complex": true})
	if blast_mv != null:
		cands.append({
			"label": "COMPLEX_BLAST",
			"move": blast_mv,
			"vec": [0.68, 0.50, 0.25, 0.92, 0.45, 0.0],
			"reason": "blast_zone",
			"is_spectacle": "false",
		})

	if not state.chasm_active:
		var pref_w: int = 3 if (state.grid.size() >= 34 and (state.turn_index % 2 == 1)) else 2
		var tear_mv: CBTypes.PendingLichMove = CBLichAbilities.build_tear(state, {"gap_width": pref_w, "bridge_count": 2, "bridge_traps": true, "jagged": true})
		if tear_mv == null:
			tear_mv = CBLichAbilities.build_tear(state, {"gap_width": 2, "bridge_count": 2, "bridge_traps": true, "jagged": true})
		if tear_mv != null:
			cands.append({
				"label": "TEAR_ARENA",
				"move": tear_mv,
				"vec": [0.62, 0.85, 0.85, 0.65, 0.88, 0.0],
				"reason": "jagged_chasm",
				"is_spectacle": "true",
			})

		if state.queued_lich_moves.is_empty():
			var casc: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_dungeon_abyss_cascade(state)
			if casc.size() >= 2:
				var q_casc: Array[CBTypes.PendingLichMove] = []
				for ci: int in range(1, casc.size()):
					q_casc.append(casc[ci])
				cands.append({
					"label": "ABYSS_CASCADE",
					"move": casc[0],
					"queued": q_casc,
					"vec": [0.72, 0.90, 0.92, 0.55, 1.00, 0.0],
					"reason": "cascading_abyss_1_to_5",
					"gambit": "ABYSS_CASCADE",
					"is_spectacle": "true",
				})

	var room_mv: CBTypes.PendingLichMove = CBLichAbilities.build_dungeon_guard_room(state)
	if room_mv != null:
		cands.append({
			"label": "GUARD_ROOM_GAMBIT",
			"move": room_mv,
			"vec": [0.62, 0.82, 0.80, 0.95, 0.78, 0.0],
			"reason": "trap_in_guard_room",
			"gambit": "GUARD_ROOM",
			"is_spectacle": "true",
		})


func _score_candidate(
	state: CBWorldState,
	cand: Dictionary,
	target_vec: Array[float],
	p_probs: Dictionary,
	base_goal_dist: int
) -> Dictionary:
	var mv: CBTypes.PendingLichMove = cand.get("move", null) as CBTypes.PendingLichMove
	var mvec: Array[float] = []
	for fv: Variant in (cand["vec"] as Array):
		mvec.append(float(fv))

	var lookahead_bonus: float = 0.0
	var reason: String = String(cand.get("reason", ""))

	if mv != null:
		# Collect threatened cells for P(cell) intercept evaluation
		var threat_cells: Array[Vector2i] = []
		var dc_arr: Array = mv.params.get("danger_cells", [])
		for dv: Variant in dc_arr:
			threat_cells.append(dv as Vector2i)
		if (
			mv.move == CBTypes.LichMove.PUSH_TREE
			or mv.move == CBTypes.LichMove.TEAR_ARENA
			or mv.move == CBTypes.LichMove.COMPRESS_ARENA
			or mv.move == CBTypes.LichMove.PLACE_TRAP
			or mv.move == CBTypes.LichMove.COMPLEX_TRAP
			or mv.move == CBTypes.LichMove.SWAP_BLOCKS
		):
			for pc: Vector2i in mv.preview_cells:
				if not threat_cells.has(pc):
					threat_cells.append(pc)
			if not threat_cells.has(mv.target_b):
				threat_cells.append(mv.target_b)

		var intercept_prob: float = 0.0
		for tc: Vector2i in threat_cells:
			if p_probs.has(tc):
				intercept_prob += float(p_probs[tc])
		if p_probs.has(mv.target_a):
			intercept_prob += float(p_probs[mv.target_a]) * 0.5

		# Count how many probable escape steps remain safe (Golden Zone = 1..2 exits)
		var safe_exits: int = 0
		for pk: Variant in p_probs.keys():
			var p_cell: Vector2i = pk as Vector2i
			if not threat_cells.has(p_cell):
				safe_exits += 1

		var fork_bonus: float = 0.0
		if safe_exits == 1 or safe_exits == 2:
			fork_bonus = 0.34
		elif safe_exits == 0 and p_probs.size() > 0:
			fork_bonus = -0.35

		# Check path disruption delta if move creates obstacles/chasms near goal path
		var goal_disrupt: float = 0.0
		if base_goal_dist < 900 and (
			mv.move == CBTypes.LichMove.SWAP_BLOCKS
			or mv.move == CBTypes.LichMove.TEAR_ARENA
			or mv.move == CBTypes.LichMove.SPLIT_TEAR
			or mv.move == CBTypes.LichMove.COMPOSITE_ACT
		):
			goal_disrupt = 0.18 if rush_score >= 0.45 else 0.08

		# Synergy with existing enemies / traps / bridges
		var synergy: float = 0.0
		if not state.enemies.is_empty():
			for e: CBTypes.EnemyState in state.enemies:
				if threat_cells.has(e.pos):
					synergy += 0.16
		if state.chasm_active and (mv.move == CBTypes.LichMove.COMPRESS_ARENA or mv.move == CBTypes.LichMove.TEAR_ARENA):
			if state.chasm_bridge_cells.has(state.player_pos):
				synergy += 0.45
			for eb: CBTypes.EnemyState in state.enemies:
				if state.chasm_bridge_cells.has(eb.pos):
					synergy += 0.38
		if mv.move == CBTypes.LichMove.PUSH_TREE:
			for ppc: Vector2i in mv.preview_cells:
				if state.get_tile(ppc) == int(CBTypes.TileType.BLAST_TRAP):
					synergy += 0.35
					break

		# Boost move_vec components dynamically from lookahead evidence
		mvec[0] = clampf(mvec[0] + intercept_prob * 0.45, 0.0, 1.2)
		mvec[1] = clampf(mvec[1] + goal_disrupt + (intercept_prob * 0.25), 0.0, 1.2)
		mvec[3] = clampf(mvec[3] + synergy, 0.0, 1.2)
		lookahead_bonus = intercept_prob * 0.38 + fork_bonus + synergy * 0.30
		if intercept_prob >= 0.35:
			reason = reason + "+intercept"
		if fork_bonus > 0.2:
			reason = reason + "+fork"

	# Repeat penalty: avoid boring repetition
	var repeat_pen: float = 0.0
	if mv != null:
		if int(mv.move) == int(state.last_lich_move) and mv.move != CBTypes.LichMove.COMPRESS_ARENA:
			repeat_pen += 0.55
		var recent_count: int = 0
		for rm: int in recent_lich_moves:
			if rm == int(mv.move):
				recent_count += 1
		repeat_pen += float(recent_count) * 0.14
	elif state.turns_since_lich >= 2:
		# Don't stay idle for too many consecutive turns
		repeat_pen += 0.30 * float(state.turns_since_lich - 1)
	if aborted_cooldown > 0 and String(cand["label"]) == aborted_label:
		repeat_pen += 1.85
		reason = reason + "+aborted_cd"

	# Keep Compress reliable once chasm has aged >= 3 turns
	if state.chasm_active and mv != null and mv.move == CBTypes.LichMove.COMPRESS_ARENA and state.chasm_age >= 3:
		lookahead_bonus += 0.65
		reason = "overdue_chasm_slam"

	var dot_score: float = 0.0
	for i: int in range(AXIS_COUNT):
		dot_score += target_vec[i] * mvec[i]

	var total_score: float = dot_score + lookahead_bonus - repeat_pen
	var out: Dictionary = cand.duplicate()
	out["score"] = total_score
	out["reason"] = reason
	return out


func format_debug_summary(state: CBWorldState) -> String:
	var biome_str: String = CBBiomeProfile.for_biome(state.biome).display_name
	var lines: PackedStringArray = PackedStringArray()
	lines.append("[F5 ЛИЧ · %s R%d] Mood=%s  Bold=%.2f" % [biome_str, state.round_index, mood_name(mood), boldness])
	lines.append("HP=%d%%  Stress=%.2f  Bored=%.2f  Respect=%.2f" % [int(round(hp_ratio * 100.0)), stress, boredom, respect])
	lines.append("Intent=%s (rush=%.2f comb=%.2f hes=%.2f)" % [player_intent, rush_score, combat_score, hesitation_score])
	if pending_event_trigger != "" or active_gambit != "":
		lines.append("Trigger=%s  Gambit=%s" % [pending_event_trigger if pending_event_trigger != "" else "-", active_gambit if active_gambit != "" else "-"])
	lines.append("Vec[T%.2f P%.2f R%.2f C%.2f S%.2f Sp%.2f]" % [
		last_target_vec[0], last_target_vec[1], last_target_vec[2],
		last_target_vec[3], last_target_vec[4], last_target_vec[5]
	])
	if not last_top_candidates.is_empty():
		var top_parts: PackedStringArray = PackedStringArray()
		for tc: Dictionary in last_top_candidates:
			top_parts.append("%s(%.2f:%s)" % [String(tc["label"]), float(tc["score"]), String(tc["reason"])])
		lines.append("Top: " + " | ".join(top_parts))
	return "\n".join(lines)
