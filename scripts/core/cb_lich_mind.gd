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

enum TempoState {
	QUIET,
	POISED,
	ACT,
	BURST,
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
var habit_rusher: float = 0.0
var habit_dodger: float = 0.0
var habit_pendulum: float = 0.0
var close_call_streak: int = 0

var config: CBLichMindConfig = CBLichMindConfig.create_default()
var gambit_cooldown: int = 0
var bait_swap_cooldown: int = 0
var turns_since_bark: int = 3
var active_plan: CBLichPlan = null
var turns_since_last_remark: int = 0
var pending_reasoning_taunt: String = ""
var announced_habits: Dictionary = {}
var last_clutter_trees: int = 0
var last_clutter_detour: int = 0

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

# v1.9.7 Living Trickster: Gate 1 Tempo, POISED/Bluff, 3-side Orbit, Trickster Acts, Episodic Memory
var attention: float = 25.0
var tempo_state: TempoState = TempoState.QUIET
var burst_chain_remaining: int = 0
var lich_stun_turns: int = 0
var trigger_cooldowns: Dictionary = {}
var last_trigger_tag: String = ""
var last_best_opp: float = 0.0
var _near_goal_fired_pos: Vector2i = Vector2i(999999, 999999)

var poised_active: bool = false
var poised_focus_cell: Vector2i = Vector2i.ZERO
var poised_threat_cells: Array[Vector2i] = []
var poised_move_kind: int = int(CBTypes.LichMove.NONE)
var poised_turns: int = 0
var _poised_start_dist: int = 999
var _poised_was_aligned: bool = false

var perch_cooldown: int = 0
var trickster_used_round: Dictionary = {}
var dodge_side_streak_dir: int = 0
var dodge_side_streak_count: int = 0
var pending_high_prio_taunt: bool = false
var _last_bluff_bark_turn: int = -100
var _saw_respect_worthy_event: bool = false
var _last_dodge_streak_tag: String = ""


func reset_for_new_run() -> void:
	habit_trap_breaker = 0.0
	habit_edge_baiter = 0.0
	habit_rusher = 0.0
	habit_dodger = 0.0
	habit_pendulum = 0.0
	reset_for_new_board(1, CBTypes.Biome.FOREST)


func reset_for_new_board(round_idx: int, biome: CBTypes.Biome) -> void:
	stress = 0.05
	boredom = 0.0
	respect = 0.0
	recent_damage_turns = 0
	close_call_streak = 0
	gambit_cooldown = 0
	bait_swap_cooldown = 0
	turns_since_bark = 3
	active_plan = null
	turns_since_last_remark = 0
	pending_reasoning_taunt = ""
	announced_habits.clear()
	last_clutter_trees = 0
	last_clutter_detour = 0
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
	attention = config.attn_start if config != null else 25.0
	tempo_state = TempoState.QUIET
	burst_chain_remaining = 0
	lich_stun_turns = 0
	trigger_cooldowns.clear()
	last_trigger_tag = ""
	last_best_opp = 0.0
	_near_goal_fired_pos = Vector2i(999999, 999999)
	poised_active = false
	poised_focus_cell = Vector2i.ZERO
	poised_threat_cells.clear()
	poised_move_kind = int(CBTypes.LichMove.NONE)
	poised_turns = 0
	_poised_start_dist = 999
	_poised_was_aligned = false
	perch_cooldown = 0
	trickster_used_round.clear()
	dodge_side_streak_dir = 0
	dodge_side_streak_count = 0
	pending_high_prio_taunt = false
	_last_bluff_bark_turn = -100
	_saw_respect_worthy_event = false
	_last_dodge_streak_tag = ""


static func tempo_state_name(ts: TempoState) -> String:
	match ts:
		TempoState.QUIET:
			return "QUIET"
		TempoState.POISED:
			return "POISED"
		TempoState.ACT:
			return "ACT"
		TempoState.BURST:
			return "BURST"
		_:
			return "QUIET"


static func perch_side_name(side: CBTypes.CameraSide) -> String:
	match side:
		CBTypes.CameraSide.WEST:
			return "WEST"
		CBTypes.CameraSide.EAST:
			return "EAST"
		CBTypes.CameraSide.SOUTH:
			return "SOUTH"
		_:
			return "NORTH"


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


func _compute_boldness(biome: CBTypes.Biome, round_idx: int, beacons_claimed: int, bonus: float = 0.0) -> float:
	var base: float = 0.25
	if biome == CBTypes.Biome.CASTLE:
		base = 0.56
	elif biome == CBTypes.Biome.DUNGEON:
		base = 0.80
	var round_bonus: float = clampf(float(maxi(0, round_idx - 1)) * 0.03, 0.0, 0.12)
	var beacon_bonus: float = float(beacons_claimed) * 0.09
	return clampf(base + round_bonus + beacon_bonus + bonus, 0.15, 1.0)


func observe_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	hp_ratio = clampf(float(state.player_hp) / float(maxi(1, state.player_max_hp)), 0.0, 1.0)
	boldness = _compute_boldness(state.biome, state.round_index, state.beacons_claimed, state.rules.boldness_bonus)

	var decay: float = config.habit_decay_rate if config != null else 0.94
	habit_trap_breaker = clampf(habit_trap_breaker * decay, 0.0, 1.0)
	habit_edge_baiter = clampf(habit_edge_baiter * decay, 0.0, 1.0)
	habit_rusher = clampf(habit_rusher * decay, 0.0, 1.0)
	habit_dodger = clampf(habit_dodger * decay, 0.0, 1.0)
	habit_pendulum = clampf(habit_pendulum * decay, 0.0, 1.0)
	if gambit_cooldown > 0:
		gambit_cooldown -= 1
	if bait_swap_cooldown > 0:
		bait_swap_cooldown -= 1
	if perch_cooldown > 0:
		perch_cooldown -= 1
	var expired_trigs: Array[String] = []
	for tk: Variant in trigger_cooldowns.keys():
		var tks: String = String(tk)
		var rem: int = int(trigger_cooldowns[tks]) - 1
		if rem <= 0:
			expired_trigs.append(tks)
		else:
			trigger_cooldowns[tks] = rem
	for ek: String in expired_trigs:
		trigger_cooldowns.erase(ek)
	turns_since_last_remark += 1
	turns_since_bark += 1

	var took_damage: bool = false
	var saw_close_call: bool = false
	var saw_enemy_kill: bool = false
	var saw_spectacle: bool = false
	var saw_lich_exec: bool = false
	var saw_player_step: bool = false
	var saw_cast_broken: bool = false
	_saw_respect_worthy_event = false

	for ev: CBTypes.TurnEvent in events:
		match ev.type:
			CBTypes.EventType.PLAYER_STEP:
				saw_player_step = true
			CBTypes.EventType.PLAYER_DAMAGED:
				took_damage = true
			CBTypes.EventType.CLOSE_CALL:
				saw_close_call = true
				if ev.dir != Vector2i.ZERO:
					var pstep: Vector2i = state.player_pos - state.prev_player_pos
					var cross: int = ev.dir.x * pstep.y - ev.dir.y * pstep.x
					if cross != 0:
						var dside: int = -1 if cross < 0 else 1
						if dside == dodge_side_streak_dir:
							dodge_side_streak_count += 1
						else:
							dodge_side_streak_dir = dside
							dodge_side_streak_count = 1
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
				if not bool(ev.extra.get("ff", false)):
					_saw_respect_worthy_event = true
			CBTypes.EventType.ENEMY_FRIENDLY_FIRE:
				var ff_killed: bool = bool(ev.extra.get("killed", false))
				if ff_killed:
					saw_enemy_kill = true
					_saw_respect_worthy_event = true
				respect = clampf(respect + (0.18 if ff_killed else 0.12), 0.0, 1.0)
				boredom = maxf(0.0, boredom - 0.16)
			CBTypes.EventType.TREE_HIT_ENEMY:
				habit_edge_baiter = clampf(habit_edge_baiter + 0.10, 0.0, 1.0)
				respect = clampf(respect + 0.12, 0.0, 1.0)
			CBTypes.EventType.TRAP_BLOCKED, CBTypes.EventType.SWAP_BLOCKED:
				habit_trap_breaker = clampf(habit_trap_breaker + 0.18, 0.0, 1.0)
				respect = clampf(respect + 0.10, 0.0, 1.0)
				saw_lich_exec = true
				saw_cast_broken = true
				if bool(ev.extra.get("was_cd1", false)):
					_saw_respect_worthy_event = true
			CBTypes.EventType.ARENA_TORN, CBTypes.EventType.ARENA_SPLIT, CBTypes.EventType.ARENA_COMPRESSED:
				saw_spectacle = true
				saw_lich_exec = true
			CBTypes.EventType.ROW_SHIFTED:
				saw_lich_exec = true
				if int(ev.extra.get("lane_count", 1)) >= 3 or int(ev.extra.get("distance", 1)) >= 2:
					saw_spectacle = true
			CBTypes.EventType.BLAST_DETONATED:
				saw_spectacle = true
			CBTypes.EventType.SUMMON_BLOCKED:
				saw_lich_exec = true
				saw_cast_broken = true
				if bool(ev.extra.get("was_cd1", false)):
					_saw_respect_worthy_event = true
			CBTypes.EventType.SWAP_EXECUTED, CBTypes.EventType.TREE_PUSHED, CBTypes.EventType.TRAP_PLACED, CBTypes.EventType.BLAST_TRAP_PLACED, CBTypes.EventType.ENEMY_SUMMONED, CBTypes.EventType.TREE_FELL_ABYSS:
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
		habit_dodger = clampf(habit_dodger + 0.16, 0.0, 1.0)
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
		if delta_g > 0:
			habit_rusher = clampf(habit_rusher + 0.12, 0.0, 1.0)
	_prev_goal_dist = cur_goal_dist
	_had_prev_goal_dist = (cur_goal_dist < 900)

	_update_player_intent(state, saw_enemy_kill)
	if hesitation_score >= 0.45 or (pos_history.size() >= 3 and pos_history[pos_history.size() - 1] == pos_history[pos_history.size() - 3]):
		habit_pendulum = clampf(habit_pendulum + 0.18, 0.0, 1.0)
	_update_active_plan_on_turn(state, events)
	_check_habit_threshold_remark()
	_update_mood(state)

	# v1.9.7 Gate 1: Attention accumulation (frozen while pending_lich_move != null)
	if state.stage == CBTypes.Stage.ON_GAME and state.pending_lich_move == null:
		var cfg: CBLichMindConfig = config if config != null else CBLichMindConfig.create_default()
		var gain: float = cfg.attn_gain_forest
		if state.biome == CBTypes.Biome.CASTLE:
			gain = cfg.attn_gain_castle
		elif state.biome == CBTypes.Biome.DUNGEON:
			gain = cfg.attn_gain_dungeon
		if state.rules.lich_cd_delta < 0:
			gain += float(absi(state.rules.lich_cd_delta)) * 5.0
		elif state.rules.lich_cd_delta > 0:
			gain = maxf(2.0, gain - 3.0)
		if state.enemies.size() >= 2 or _has_adjacent_enemy(state):
			gain *= 0.45
		gain *= CBLichBalance.get_attn_gain_mult(state)
		attention = clampf(attention + gain, 0.0, 100.0)

		# Event-driven attention spikes (each gated by individual 3-4 turn CD)
		if state.has_active_goal and cur_goal_dist <= 4 and state.active_goal_pos != _near_goal_fired_pos:
			_near_goal_fired_pos = state.active_goal_pos
			_fire_attention_trigger("NEAR_GOAL", 28.0, 4)
		if saw_cast_broken:
			_fire_attention_trigger("CAST_BROKEN", 30.0, 3)
		var respect_will_intercept: bool = (
			cfg.allow_trickster_acts
			and _saw_respect_worthy_event
			and not trickster_used_round.has("TRICKSTER_RESPECT_PAUSE")
		)
		if saw_enemy_kill and not respect_will_intercept:
			_fire_attention_trigger("ENEMY_KILLED", 24.0, 3)
		if dir_history.size() >= 3:
			var n_d: int = dir_history.size()
			if dir_history[n_d - 1] == dir_history[n_d - 2] and dir_history[n_d - 2] == dir_history[n_d - 3]:
				_fire_attention_trigger("STRAIGHT_RUSH", 22.0, 4)
		if state.turns_since_progress >= 3:
			_fire_attention_trigger("STALLING", 24.0, 4)
		if saw_close_call:
			_fire_attention_trigger("CLOSE_CALL", 18.0, 3)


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
	if not state.rules.forbid_mercy_moods and (state.player_hp <= 1 or (hp_ratio <= 0.41 and recent_damage_turns >= 2)):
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

	if not state.rules.forbid_mercy_moods and stress >= 0.72 and state.queued_lich_moves.is_empty():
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

	for bi: int in range(mini(AXIS_COUNT, state.rules.mind_bias_6d.size())):
		v[bi] += state.rules.mind_bias_6d[bi]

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


func predict_player_probs_2ply(state: CBWorldState) -> Dictionary:
	var p1: Dictionary = predict_player_next_probs(state)
	var p2_raw: Dictionary = {}
	var sum_p2: float = 0.0
	var goal_tgt: Vector2i = state.active_goal_pos if (state.has_active_goal and state.grid.has(state.active_goal_pos)) else CBForestBuilder.find_frontier_cell(state)
	for k1: Variant in p1.keys():
		var c1: Vector2i = k1 as Vector2i
		var prob1: float = float(p1[c1])
		if prob1 < 0.08:
			continue
		var step_dir: Vector2i = c1 - state.player_pos
		var local_w: Dictionary = {}
		var local_sum: float = 0.0
		for d2: Vector2i in CBTypes.DIRS:
			var c2: Vector2i = c1 + d2
			if not state.is_walkable(c2):
				continue
			var w2: float = 1.0
			if d2 == step_dir:
				w2 += 0.9
			if CBTypes.manhattan(c2, goal_tgt) < CBTypes.manhattan(c1, goal_tgt):
				w2 += 1.4 * (0.4 + rush_score)
			if state.get_tile(c2) == int(CBTypes.TileType.SPIKE_TRAP):
				w2 *= 0.25
			if state.primed_blasts.has(c2) and int(state.primed_blasts[c2]) <= 2:
				w2 *= 0.25
			local_w[c2] = w2
			local_sum += w2
		if local_sum > 0.0001:
			for k2: Variant in local_w.keys():
				var c2_k: Vector2i = k2 as Vector2i
				var add_p: float = prob1 * (float(local_w[c2_k]) / local_sum)
				p2_raw[c2_k] = float(p2_raw.get(c2_k, 0.0)) + add_p
				sum_p2 += add_p
	var p2: Dictionary = {}
	if sum_p2 > 0.0001:
		for k_f: Variant in p2_raw.keys():
			p2[k_f] = float(p2_raw[k_f]) / sum_p2
	return {"p1": p1, "p2": p2}


static func count_safe_exits_after_move(state: CBWorldState, mv: CBTypes.PendingLichMove) -> int:
	var danger_set: Dictionary = {}
	for e: CBTypes.EnemyState in state.enemies:
		if e.hp > 0 and e.has_telegraph:
			danger_set[e.telegraph_target] = true
			for tc: Vector2i in e.telegraph_cells:
				danger_set[tc] = true
	for bk: Variant in state.primed_blasts.keys():
		if int(state.primed_blasts[bk]) <= 1:
			var bc: Vector2i = bk as Vector2i
			danger_set[bc] = true
			for bd: Vector2i in CBTypes.DIRS:
				danger_set[bc + bd] = true
	if mv != null:
		for dv: Variant in (mv.params.get("danger_cells", []) as Array):
			danger_set[dv as Vector2i] = true
		if mv.move == CBTypes.LichMove.PUSH_TREE or mv.move == CBTypes.LichMove.TEAR_ARENA or mv.move == CBTypes.LichMove.COMPRESS_ARENA or mv.move == CBTypes.LichMove.CUSTOM_TEAR:
			for pc: Vector2i in mv.preview_cells:
				danger_set[pc] = true
			if mv.move == CBTypes.LichMove.PUSH_TREE and mv.target_b != Vector2i.ZERO:
				danger_set[mv.target_b] = true
	var safe_count: int = 0
	for d: Vector2i in CBTypes.DIRS:
		var nb: Vector2i = state.player_pos + d
		var en_at: CBTypes.EnemyState = state.get_enemy_at(nb)
		var can_step_or_kill: bool = state.is_walkable(nb) and (en_at == null or en_at.hp <= 1)
		if can_step_or_kill and not danger_set.has(nb):
			safe_count += 1
	return safe_count


func evaluate_board_clutter(state: CBWorldState) -> Dictionary:
	var target: Vector2i = state.active_goal_pos if (state.has_active_goal and state.grid.has(state.active_goal_pos)) else CBForestBuilder.find_frontier_cell(state)
	var bfs_d: int = CBForestBuilder.compute_goal_distance(state)
	var manh_d: int = CBTypes.manhattan(state.player_pos, target)
	var detour_excess: int = maxi(0, bfs_d - manh_d) if bfs_d < 900 else 0

	var local_trees: int = 0
	var total_trees: int = 0
	for k: Variant in state.grid.keys():
		var p: Vector2i = k as Vector2i
		if int(state.grid[p]) == int(CBTypes.TileType.TREE):
			total_trees += 1
			if absi(p.x - state.player_pos.x) <= 2 and absi(p.y - state.player_pos.y) <= 2:
				local_trees += 1
	var tree_ratio: float = float(total_trees) / float(maxi(1, state.grid.size()))
	var max_detour: int = config.max_detour_excess if config != null else 3
	var max_local: int = config.max_local_trees_5x5 if config != null else 6
	var is_cluttered: bool = (detour_excess >= max_detour) or (local_trees >= max_local) or (tree_ratio >= 0.27 + state.rules.obstacle_density_delta)
	last_clutter_trees = local_trees
	last_clutter_detour = detour_excess
	return {
		"detour_excess": detour_excess,
		"local_trees_5x5": local_trees,
		"tree_ratio": tree_ratio,
		"is_cluttered": is_cluttered,
	}


func _update_active_plan_on_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if active_plan == null:
		return
	active_plan.ttl -= 1
	var broke_seal: bool = false
	for ev: CBTypes.TurnEvent in events:
		if ev.type == CBTypes.EventType.SWAP_BLOCKED or ev.type == CBTypes.EventType.TRAP_BLOCKED or ev.type == CBTypes.EventType.SUMMON_BLOCKED:
			broke_seal = true
			break
	if active_plan.expected_cells.has(state.player_pos) or (broke_seal and active_plan.setup_cell == state.player_pos):
		active_plan.step_index = 2
		return
	if active_plan.ttl <= 0 or (active_plan.setup_cell != Vector2i.ZERO and not state.grid.has(active_plan.setup_cell)):
		respect = clampf(respect + 0.05, 0.0, 1.0)
		active_plan = null
		return


func _check_habit_threshold_remark() -> void:
	var bark_cd: int = config.bark_cooldown_turns if config != null else 3
	if config == null or turns_since_bark < bark_cd or turns_since_last_remark < bark_cd:
		return
	var th: float = config.habit_trigger_threshold
	var pairs: Array[Array] = [
		["habit_trap_breaker", habit_trap_breaker, "HABIT_TRAP_BREAKER"],
		["habit_pendulum", habit_pendulum, "HABIT_PENDULUM"],
		["habit_rusher", habit_rusher, "HABIT_RUSHER"],
		["habit_edge_baiter", habit_edge_baiter, "HABIT_EDGE_BAITER"],
		["habit_dodger", habit_dodger, "HABIT_DODGER"],
	]
	for p_arr: Array in pairs:
		var hk: String = String(p_arr[0])
		var hval: float = float(p_arr[1])
		if hval >= th and not announced_habits.has(hk):
			announced_habits[hk] = true
			pending_reasoning_taunt = CBLichTaunts.get_special(String(p_arr[2]))
			turns_since_last_remark = 0
			return


func decide_next_move(
	state: CBWorldState,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent] = []
) -> CBTypes.PendingLichMove:
	if pacing != null and pacing.lich_mind_config != null:
		config = pacing.lich_mind_config
	var cfg: CBLichMindConfig = config if config != null else CBLichMindConfig.create_default()
	pending_high_prio_taunt = false
	_last_dodge_streak_tag = ""

	# Step 0: TRICKSTER_RESPECT_PAUSE (cancels immediate retaliation, grants 2-turn breathing room)
	if cfg.allow_trickster_acts and _saw_respect_worthy_event and not trickster_used_round.has("TRICKSTER_RESPECT_PAUSE"):
		_saw_respect_worthy_event = false
		trickster_used_round["TRICKSTER_RESPECT_PAUSE"] = true
		poised_active = false
		poised_turns = 0
		burst_chain_remaining = 0
		lich_stun_turns = 2
		attention = minf(attention, 45.0)
		respect = clampf(respect + 0.15, 0.0, 1.0)
		tempo_state = TempoState.QUIET
		last_chosen_label = "TRICKSTER_RESPECT_PAUSE"
		last_chosen_score = 0.0
		var r_taunt: String = CBLichTaunts.get_trickster_taunt("TRICKSTER_RESPECT_PAUSE", state.turn_index)
		turns_since_bark = 0
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.LICH_RESPECT_PAUSE,
			state.player_pos,
			state.player_pos,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_MIND_TACTIC,
			r_taunt,
			{"trickster_id": "TRICKSTER_RESPECT_PAUSE"}
		))
		return null
	_saw_respect_worthy_event = false

	# Step 1: Resolve active POISED phase before Gate 1
	if poised_active:
		poised_turns += 1
		if not state.grid.has(poised_focus_cell):
			# Edge Case 3: sliding window crumbled focus cell -> silent reset, no bluff
			poised_active = false
			poised_turns = 0
			tempo_state = TempoState.QUIET
		else:
			var cur_dist_focus: int = CBTypes.manhattan(state.player_pos, poised_focus_cell)
			var stayed_or_approached: bool = poised_threat_cells.has(state.player_pos) or cur_dist_focus < _poised_start_dist
			if stayed_or_approached:
				poised_active = false
				poised_turns = 0
				attention = minf(100.0, attention + 20.0)
			elif cfg.allow_bluff and (_poised_was_aligned or poised_turns == 1):
				poised_active = false
				poised_turns = 0
				attention = clampf(attention, 56.0, 62.0)
				respect = clampf(respect + 0.06, 0.0, 1.0)
				tempo_state = TempoState.QUIET
				last_chosen_label = "BLUFF"
				last_chosen_score = 0.0
				var b_taunt: String = ""
				if state.turn_index - _last_bluff_bark_turn >= 4:
					b_taunt = CBLichTaunts.get_bluff_taunt(state.turn_index)
					_last_bluff_bark_turn = state.turn_index
					turns_since_bark = 0
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.LICH_BLUFFED,
					poised_focus_cell,
					state.player_pos,
					Vector2i.ZERO,
					-1,
					CBTypes.CauseId.CAUSE_MIND_TACTIC,
					b_taunt,
					{"attention": attention}
				))
				return null
			elif poised_turns >= 2:
				poised_active = false
				poised_turns = 0
				tempo_state = TempoState.QUIET

	# Step 2: Rare Trickster Acts (TRICKSTER_FINISH_ENEMY / TRICKSTER_CLEAR_PATH, <= 1 per type per round)
	var clutter: Dictionary = evaluate_board_clutter(state)
	if cfg.allow_trickster_acts and lich_stun_turns == 0 and burst_chain_remaining == 0:
		var fin_mv: CBTypes.PendingLichMove = _try_trickster_finish_enemy(state)
		if fin_mv != null:
			trickster_used_round["TRICKSTER_FINISH_ENEMY"] = true
			attention = maxf(0.0, attention - 40.0)
			tempo_state = TempoState.ACT
			last_chosen_label = "TRICKSTER_FINISH_ENEMY"
			last_chosen_score = 1.0
			pending_reasoning_taunt = CBLichTaunts.get_trickster_taunt("TRICKSTER_FINISH_ENEMY", state.turn_index)
			pending_high_prio_taunt = true
			_maybe_update_perch_orbit(state, events)
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.LICH_TRICKSTER_ACT,
				fin_mv.target_a,
				fin_mv.target_b,
				fin_mv.dir,
				-1,
				CBTypes.CauseId.CAUSE_MIND_TACTIC,
				"",
				{"trickster_id": "TRICKSTER_FINISH_ENEMY"}
			))
			recent_lich_moves.append(int(fin_mv.move))
			if recent_lich_moves.size() > RECENT_MOVES_LIMIT:
				recent_lich_moves.remove_at(0)
			return fin_mv

		var clr_mv: CBTypes.PendingLichMove = _try_trickster_clear_path(state, clutter)
		if clr_mv != null:
			trickster_used_round["TRICKSTER_CLEAR_PATH"] = true
			attention = maxf(0.0, attention - 35.0)
			boredom = maxf(0.0, boredom - 0.30)
			tempo_state = TempoState.ACT
			last_chosen_label = "TRICKSTER_CLEAR_PATH"
			last_chosen_score = 1.0
			pending_reasoning_taunt = CBLichTaunts.get_trickster_taunt("TRICKSTER_CLEAR_PATH", state.turn_index)
			pending_high_prio_taunt = true
			_maybe_update_perch_orbit(state, events)
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.LICH_TRICKSTER_ACT,
				clr_mv.target_a,
				clr_mv.target_b,
				clr_mv.dir,
				-1,
				CBTypes.CauseId.CAUSE_MIND_TACTIC,
				"",
				{"trickster_id": "TRICKSTER_CLEAR_PATH"}
			))
			recent_lich_moves.append(int(clr_mv.move))
			if recent_lich_moves.size() > RECENT_MOVES_LIMIT:
				recent_lich_moves.remove_at(0)
			return clr_mv

	# Step 3: Gate 2 — Rank active candidates (where to strike)
	last_target_vec = compute_target_vector(state)
	var probs_2ply: Dictionary = predict_player_probs_2ply(state)
	var base_goal_dist: int = CBForestBuilder.compute_goal_distance(state)

	var candidates: Array[Dictionary] = _gather_candidates(state, pacing, clutter)
	var scored: Array[Dictionary] = []

	for cand: Dictionary in candidates:
		if cand.get("move", null) == null:
			continue
		var eval_res: Dictionary = _score_candidate(state, cand, last_target_vec, probs_2ply, base_goal_dist, clutter)
		if not bool(eval_res.get("rejected", false)):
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
		var fb_mv: CBTypes.PendingLichMove = _build_deadend_unclutter_fallback(state)
		if fb_mv != null:
			scored.append({
				"label": "DEADEND_UNCLUTTER",
				"move": fb_mv,
				"vec": [0.25, 0.35, 0.85, 0.45, 0.25, 0.0],
				"score": 1.2,
				"reason": "open_deadend_pocket",
				"is_spectacle": "false",
			})
		else:
			tempo_state = TempoState.QUIET
			last_chosen_label = "QUIET"
			last_chosen_score = 0.0
			last_best_opp = 0.0
			return null

	var best: Dictionary = scored[0]
	var raw_best: float = float(best["score"])
	last_best_opp = clampf((raw_best - cfg.opp_floor) / maxf(0.1, cfg.opp_span), 0.0, 1.0)

	# Step 4: Gate 1 — Evaluate Tempo Gate (when to act: QUIET / POISED / ACT / BURST)
	return evaluate_tempo_gate(state, scored, last_best_opp, events)


func evaluate_tempo_gate(
	state: CBWorldState,
	scored: Array[Dictionary],
	best_opp: float,
	events: Array[CBTypes.TurnEvent]
) -> CBTypes.PendingLichMove:
	var cfg: CBLichMindConfig = config if config != null else CBLichMindConfig.create_default()
	var best: Dictionary = scored[0]

	# Branch 1: Second move of a BURST chain (immediate follow-up, then attention = 0.0)
	if burst_chain_remaining > 0:
		var burst_pick: Dictionary = best
		for item: Dictionary in scored:
			if bool(item.get("is_plan_payoff", false)):
				burst_pick = item
				break
		burst_chain_remaining = 0
		attention = 0.0
		tempo_state = TempoState.BURST
		return _commit_selected_candidate(state, burst_pick, false)

	# Branch 2: Stunned silence (0-dodge overexert or TRICKSTER_RESPECT_PAUSE)
	if lich_stun_turns > 0:
		lich_stun_turns -= 1
		tempo_state = TempoState.QUIET
		last_chosen_label = "STUNNED"
		last_chosen_score = 0.0
		return null

	var impulse: float = attention + best_opp * cfg.opp_impulse_weight
	var delta_mercy: float = 0.0
	if not state.rules.forbid_mercy_moods and (stress >= 0.55 or state.player_hp <= 1):
		delta_mercy = 18.0
	var eff_act: float = cfg.attn_act_threshold + delta_mercy
	var eff_poised: float = cfg.attn_poised_threshold + delta_mercy * 0.55

	# Branch 3: ACT or BURST
	if impulse >= eff_act:
		var best_mv_act: CBTypes.PendingLichMove = best["move"] as CBTypes.PendingLichMove
		var is_tectonic_setpiece: bool = (
			best_mv_act.move == CBTypes.LichMove.SPLIT_TEAR
			or best_mv_act.move == CBTypes.LichMove.TEAR_ARENA
			or best_mv_act.move == CBTypes.LichMove.COMPOSITE_ACT
		)
		var can_burst: bool = (
			not is_tectonic_setpiece
			and attention >= cfg.attn_burst_threshold
			and (state.round_index >= 2 or state.rules.lich_cd_delta < 0)
			and (stress < 0.55 or state.rules.forbid_mercy_moods)
			and not _has_adjacent_enemy(state)
		)
		if can_burst:
			burst_chain_remaining = 1
			tempo_state = TempoState.BURST
			return _commit_selected_candidate(state, best, false)
		tempo_state = TempoState.ACT
		return _commit_selected_candidate(state, best, true)

	# Branch 4: Enter POISED (0 floor icons, Lich leans & hovers hand, optional 3-side orbit)
	if impulse >= eff_poised and poised_turns == 0:
		var best_mv: CBTypes.PendingLichMove = best["move"] as CBTypes.PendingLichMove
		poised_active = true
		poised_turns = 0
		poised_move_kind = int(best_mv.move)
		poised_focus_cell = best_mv.target_a if state.grid.has(best_mv.target_a) else best_mv.target_b
		poised_threat_cells = _collect_threat_cells(best_mv)
		_poised_start_dist = CBTypes.manhattan(state.player_pos, poised_focus_cell)
		_poised_was_aligned = poised_threat_cells.has(state.player_pos) or _poised_start_dist <= 2
		tempo_state = TempoState.POISED
		last_chosen_label = "POISED"
		last_chosen_score = float(best["score"])
		_maybe_update_perch_orbit(state, events)
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.LICH_POISED,
			poised_focus_cell,
			state.player_pos,
			best_mv.dir,
			-1,
			CBTypes.CauseId.CAUSE_MIND_TACTIC,
			"",
			{"perch_side": int(state.lich_perch_side), "move_kind": poised_move_kind}
		))
		return null

	# Branch 5: QUIET (preserve OBSERVE label when mood is OBSERVE under high stress)
	tempo_state = TempoState.QUIET
	last_chosen_label = "OBSERVE" if mood == Mood.OBSERVE else "QUIET"
	last_chosen_score = 0.0
	return null


func _commit_selected_candidate(state: CBWorldState, winner: Dictionary, deduct_attention: bool) -> CBTypes.PendingLichMove:
	var cfg: CBLichMindConfig = config if config != null else CBLichMindConfig.create_default()
	last_chosen_label = String(winner["label"])
	last_chosen_score = float(winner["score"])
	active_gambit = String(winner.get("gambit", ""))

	var mv: CBTypes.PendingLichMove = winner.get("move", null) as CBTypes.PendingLichMove
	if mv == null:
		return null

	if deduct_attention:
		var cost: float = _move_attention_cost(mv, active_gambit)
		if state.rules.lich_cd_delta < 0:
			cost = maxf(20.0, cost - 12.0)
		attention = maxf(0.0, attention - cost)

	if active_gambit != "":
		gambit_cooldown = cfg.gambit_cooldown_turns
	if bool(winner.get("is_bait_swap", false)):
		bait_swap_cooldown = cfg.bait_swap_cooldown_turns

	var plan_obj: CBLichPlan = winner.get("plan_obj", null) as CBLichPlan
	if plan_obj != null:
		active_plan = plan_obj
	elif bool(winner.get("is_plan_payoff", false)):
		if bool(mv.params.get("zero_dodge_overexert", false)):
			pending_reasoning_taunt = CBLichTaunts.get_special("PLAN_ZERO_DODGE_SPENT")
		else:
			pending_reasoning_taunt = CBLichTaunts.get_special("PLAN_PAYOFF_HIT")
		turns_since_last_remark = 0
		active_plan = null

	if bool(winner.get("dodge_streak_hit", false)) and dodge_side_streak_dir != 0:
		pending_reasoning_taunt = CBLichTaunts.get_dodge_streak_taunt(dodge_side_streak_dir)
		pending_high_prio_taunt = true
		_last_dodge_streak_tag = "DODGE_STREAK_LEFT" if dodge_side_streak_dir < 0 else "DODGE_STREAK_RIGHT"
		dodge_side_streak_count = 0
		dodge_side_streak_dir = 0
	elif not last_trigger_tag.is_empty() and pending_reasoning_taunt.is_empty():
		var trig_taunt: String = CBLichTaunts.get_trigger_taunt(last_trigger_tag, state.turn_index)
		if not trig_taunt.is_empty():
			pending_reasoning_taunt = trig_taunt
		last_trigger_tag = ""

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


func _fire_attention_trigger(tag: String, delta: float, cd_turns: int) -> void:
	if trigger_cooldowns.has(tag):
		return
	attention = clampf(attention + delta, 0.0, 100.0)
	trigger_cooldowns[tag] = cd_turns
	last_trigger_tag = tag


func _has_adjacent_enemy(state: CBWorldState) -> bool:
	for e: CBTypes.EnemyState in state.enemies:
		if e.hp > 0 and CBTypes.manhattan(e.pos, state.player_pos) <= 1:
			return true
	return false


func _move_attention_cost(mv: CBTypes.PendingLichMove, gambit_id: String) -> float:
	if not gambit_id.is_empty() or mv.move == CBTypes.LichMove.COMPOSITE_ACT or mv.move == CBTypes.LichMove.SPLIT_TEAR:
		return 75.0
	match mv.move:
		CBTypes.LichMove.SWAP_BLOCKS, CBTypes.LichMove.PLACE_TRAP:
			return 50.0
		CBTypes.LichMove.PUSH_TREE, CBTypes.LichMove.SUMMON_RARE_ENEMY, CBTypes.LichMove.COMPLEX_TRAP:
			return 58.0
		CBTypes.LichMove.SHIFT_ROW, CBTypes.LichMove.TEAR_ARENA, CBTypes.LichMove.COMPRESS_ARENA:
			return 65.0
		_:
			return 58.0


func _collect_threat_cells(mv: CBTypes.PendingLichMove) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for pc: Vector2i in mv.preview_cells:
		if not cells.has(pc):
			cells.append(pc)
	if not cells.has(mv.target_b):
		cells.append(mv.target_b)
	if mv.move == CBTypes.LichMove.PLACE_TRAP or mv.move == CBTypes.LichMove.COMPLEX_TRAP or mv.move == CBTypes.LichMove.SUMMON_RARE_ENEMY:
		if not cells.has(mv.target_a):
			cells.append(mv.target_a)
	return cells


func _maybe_update_perch_orbit(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	var cfg: CBLichMindConfig = config if config != null else CBLichMindConfig.create_default()
	if not cfg.allow_perch_orbit:
		return
	if state.stage != CBTypes.Stage.ON_GAME:
		return
	# Lock 1: never move while telegraph is active or inside a BURST chain
	if state.pending_lich_move != null or burst_chain_remaining > 0:
		return
	# Lock 2: cooldown >= 5 turns
	if perch_cooldown > 0:
		return
	# Lock 3: hysteresis (only NORTH / WEST / EAST; SOUTH is strictly forbidden)
	var dx_player: int = state.player_pos.x - state.window_center.x
	var dx_goal: int = (state.active_goal_pos.x - state.window_center.x) if state.has_active_goal else 0
	var desired: CBTypes.CameraSide = CBTypes.CameraSide.NORTH
	if dx_player >= 2:
		desired = CBTypes.CameraSide.EAST
	elif dx_player <= -2:
		desired = CBTypes.CameraSide.WEST
	elif dx_goal >= 2:
		desired = CBTypes.CameraSide.EAST
	elif dx_goal <= -2:
		desired = CBTypes.CameraSide.WEST
	if desired != state.lich_perch_side:
		var old_side: CBTypes.CameraSide = state.lich_perch_side
		state.lich_perch_side = desired
		perch_cooldown = cfg.perch_cooldown_turns
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.LICH_PERCH_MOVED,
			state.window_center,
			state.player_pos,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_MIND_TACTIC,
			"",
			{"from_side": int(old_side), "to_side": int(desired)}
		))


func _try_trickster_finish_enemy(state: CBWorldState) -> CBTypes.PendingLichMove:
	if trickster_used_round.has("TRICKSTER_FINISH_ENEMY"):
		return null
	var target_e: CBTypes.EnemyState = null
	for e: CBTypes.EnemyState in state.enemies:
		if e.hp == 1 and e.turns_alive >= 4:
			target_e = e
			break
	if target_e == null:
		return null

	# Try PUSH_TREE hitting target_e with 0 threat to player
	for key: Variant in state.grid.keys():
		var tpos: Vector2i = key as Vector2i
		if int(state.grid[tpos]) != int(CBTypes.TileType.TREE):
			continue
		for d: Vector2i in CBTypes.DIRS:
			var cur: Vector2i = tpos + d
			var path: Array[Vector2i] = []
			var hits_enemy: bool = false
			var hits_player: bool = false
			while state.grid.has(cur):
				path.append(cur)
				if cur == state.player_pos:
					hits_player = true
					break
				if cur == target_e.pos:
					hits_enemy = true
					break
				if not CBLichCausality.is_slide_passable(state.grid, cur):
					break
				cur += d
			if hits_enemy and not hits_player and not path.is_empty():
				var mv := CBTypes.PendingLichMove.new(
					CBTypes.LichMove.PUSH_TREE,
					CBTypes.CauseId.CAUSE_MIND_TACTIC,
					tpos,
					target_e.pos,
					d,
					path
				)
				if CBLichCausality.is_move_connectivity_safe(state, mv) and count_safe_exits_after_move(state, mv) >= 1:
					return mv

	# Fallback in CASTLE/DUNGEON: SHIFT_ROW moving target_e without touching player
	if state.biome != CBTypes.Biome.FOREST:
		var sh: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {"width": 1, "distance": 2, "carry_actors": true})
		if sh != null and sh.preview_cells.has(target_e.pos) and not sh.preview_cells.has(state.player_pos):
			if CBLichCausality.is_move_connectivity_safe(state, sh) and count_safe_exits_after_move(state, sh) >= 1:
				return sh
	return null


func _try_trickster_clear_path(state: CBWorldState, clutter: Dictionary) -> CBTypes.PendingLichMove:
	if trickster_used_round.has("TRICKSTER_CLEAR_PATH") or state.chasm_active:
		return null
	if not bool(clutter.get("is_cluttered", false)):
		return null
	if state.turns_since_progress < 2 or not state.enemies.is_empty():
		return null
	var base_dist: int = CBForestBuilder.compute_goal_distance(state)
	if base_dist >= 900:
		return null

	# Collect trees near player that might be blocking the shortest route
	var near_trees: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var p: Vector2i = key as Vector2i
		if int(state.grid[p]) == int(CBTypes.TileType.TREE) and CBTypes.manhattan(p, state.player_pos) <= 3:
			near_trees.append(p)
	near_trees.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return CBTypes.manhattan(a, state.player_pos) < CBTypes.manhattan(b, state.player_pos)
	)

	# Option A: SWAP_BLOCKS moving blocking tree to a distant floor cell (0 player threat, BFS -2)
	var far_floors: Array[Vector2i] = []
	for key2: Variant in state.grid.keys():
		var f: Vector2i = key2 as Vector2i
		if int(state.grid[f]) == int(CBTypes.TileType.FLOOR) and CBTypes.manhattan(f, state.player_pos) >= 3 and f != state.player_pos:
			far_floors.append(f)
	for t: Vector2i in near_trees:
		for f: Vector2i in far_floors:
			var temp_grid: Dictionary = state.clone_grid()
			temp_grid[t] = int(CBTypes.TileType.FLOOR)
			temp_grid[f] = int(CBTypes.TileType.TREE)
			var goal_t: Vector2i = state.active_goal_pos if (state.has_active_goal and temp_grid.has(state.active_goal_pos)) else CBForestBuilder.find_frontier_cell(state)
			var new_dists: Dictionary = CBForestBuilder.bfs_distances(temp_grid, state.player_pos)
			if new_dists.has(goal_t) and int(new_dists[goal_t]) <= base_dist - 2:
				var sw := CBTypes.PendingLichMove.new(
					CBTypes.LichMove.SWAP_BLOCKS,
					CBTypes.CauseId.CAUSE_MIND_TACTIC,
					t,
					f,
					Vector2i.ZERO,
					[t, f]
				)
				if CBLichCausality.is_move_connectivity_safe(state, sw) and count_safe_exits_after_move(state, sw) >= 1:
					return sw

	# Option B: PUSH_TREE sideways/into abyss with 0 player threat reducing BFS by >= 2
	for t2: Vector2i in near_trees:
		for d: Vector2i in CBTypes.DIRS:
			var cur: Vector2i = t2 + d
			var path: Array[Vector2i] = []
			var hits_player: bool = false
			var fell_abyss: bool = false
			var dest: Vector2i = t2
			while state.grid.has(cur):
				if cur == state.player_pos:
					hits_player = true
					break
				if not CBLichCausality.is_slide_passable(state.grid, cur):
					break
				path.append(cur)
				dest = cur
				cur += d
			if not hits_player and not state.grid.has(cur) and not path.is_empty():
				fell_abyss = true
			if hits_player or path.is_empty():
				continue
			var temp_g2: Dictionary = state.clone_grid()
			temp_g2[t2] = int(CBTypes.TileType.FLOOR)
			if not fell_abyss:
				temp_g2[dest] = int(CBTypes.TileType.TREE)
			var goal_t2: Vector2i = state.active_goal_pos if (state.has_active_goal and temp_g2.has(state.active_goal_pos)) else CBForestBuilder.find_frontier_cell(state)
			var new_d2: Dictionary = CBForestBuilder.bfs_distances(temp_g2, state.player_pos)
			if new_d2.has(goal_t2) and int(new_d2[goal_t2]) <= base_dist - 2:
				var pmv := CBTypes.PendingLichMove.new(
					CBTypes.LichMove.PUSH_TREE,
					CBTypes.CauseId.CAUSE_MIND_TACTIC,
					t2,
					dest,
					d,
					path,
					fell_abyss
				)
				if CBLichCausality.is_move_connectivity_safe(state, pmv) and count_safe_exits_after_move(state, pmv) >= 1:
					return pmv
	return null


func _gather_candidates(state: CBWorldState, pacing: CBPacingProfile, clutter: Dictionary = {}) -> Array[Dictionary]:
	if clutter.is_empty():
		clutter = evaluate_board_clutter(state)
	var is_cluttered: bool = bool(clutter.get("is_cluttered", false))
	var obs_scale: float = config.observe_scale if config != null else 2.0
	var cands: Array[Dictionary] = []

	# 0. Intentional Pause (OBSERVE)
	if not state.rules.forbid_mercy_moods:
		cands.append({
			"label": "OBSERVE",
			"move": null,
			"vec": [0.0, 0.0, 0.0, 0.0, 0.0, obs_scale],
			"reason": "breathing_room",
			"is_spectacle": "false",
		})

	# 1. Beacon Guard Summon slot (single-slot countdown=2 in core when distance==2 and already has enemy)
	var max_simultaneous: int = (2 if state.biome == CBTypes.Biome.FOREST else 3) + state.rules.extra_enemies_per_round
	if state.beacons_claimed >= 1 and state.enemies_spawned_in_round < max_simultaneous and state.enemies.size() < max_simultaneous:
		var sum_mv: CBTypes.PendingLichMove = CBLichAbilities.build_summon(state)
		if sum_mv != null:
			if not state.enemies.is_empty() and CBTypes.manhattan(sum_mv.target_a, state.player_pos) == 2 and _is_in_window_core(state, sum_mv.target_a):
				sum_mv.countdown = 2
			var sum_threat: float = 0.78 if (combat_score >= 0.35 or state.rules.extra_enemies_per_round > 0) else 0.55
			cands.append({
				"label": "SUMMON_GUARD",
				"move": sum_mv,
				"vec": [sum_threat, 0.45, 0.15, 0.85, 0.25, 0.0],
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

	# 3.5. v1.12.0 jam hazards (Ricochet lightning & Incubator cocoons)
	if state.stage == CBTypes.Stage.ON_GAME:
		var ricochet_mv: CBTypes.PendingLichMove = CBLichAbilities.build_spawn_ricochet(state)
		if ricochet_mv != null:
			cands.append({
				"label": "SPAWN_RICOCHET",
				"move": ricochet_mv,
				"vec": [0.70, 0.55, 0.35, 0.75, 0.55, 0.0],
				"reason": "lightning_anchor",
				"is_spectacle": "false",
			})
		var incubator_mv: CBTypes.PendingLichMove = CBLichAbilities.build_spawn_incubator(state)
		if incubator_mv != null:
			cands.append({
				"label": "SPAWN_INCUBATOR",
				"move": incubator_mv,
				"vec": [0.35, 0.45, 0.30, 0.90, 0.30, 0.0],
				"reason": "cocoon_setup",
				"is_spectacle": "false",
			})

	# 4. Biome-specific Tricks, Variations & Signature Gambits (gated by gambit_cooldown & clutter)
	var allow_gambits: bool = (gambit_cooldown <= 0) or (pending_event_trigger == "BEACON_CLAIMED")
	if state.biome == CBTypes.Biome.FOREST:
		if allow_gambits and not is_cluttered:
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
		_append_castle_and_shift_candidates(state, cands, allow_gambits, is_cluttered)

	elif state.biome == CBTypes.Biome.DUNGEON:
		_append_castle_and_shift_candidates(state, cands, allow_gambits, is_cluttered)
		_append_dungeon_candidates(state, cands, allow_gambits, is_cluttered)

	# 5. Extracting SWAP (anti-wall), Rare Bait Swap (d=1), and 3 Atomic Relays
	_append_extract_and_bait_candidates(state, cands, is_cluttered)
	_append_atomic_relay_candidates(state, cands, clutter)

	# Ensure turns_since_progress >= stall_pressure pushes an action rather than passive stalling
	if state.turns_since_progress >= pacing.stall_pressure_turns and cands.size() > 1:
		for c_st: Dictionary in cands:
			if c_st["move"] == null:
				(c_st["vec"] as Array)[5] = 0.05
	return cands


func _append_castle_and_shift_candidates(state: CBWorldState, cands: Array[Dictionary], allow_gambits: bool = true, is_cluttered: bool = false) -> void:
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
	if allow_gambits and not is_cluttered:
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

	# Spike trap (plus early BLAST_TRAP in CASTLE if contract enables it)
	var spike_mv: CBTypes.PendingLichMove = CBLichAbilities.build_trap(state, {"kind": "SPIKE"})
	if spike_mv != null:
		cands.append({
			"label": "PLACE_SPIKE",
			"move": spike_mv,
			"vec": [0.48, 0.55, 0.15, 0.82, 0.10, 0.0],
			"reason": "trap_choke",
			"is_spectacle": "false",
		})
	if state.biome == CBTypes.Biome.CASTLE and state.rules.early_blast_in_castle:
		var early_blast: CBTypes.PendingLichMove = CBLichAbilities.build_trap(state, {"kind": "BLAST", "complex": true})
		if early_blast != null:
			cands.append({
				"label": "COMPLEX_BLAST",
				"move": early_blast,
				"vec": [0.68, 0.50, 0.25, 0.92, 0.45, 0.0],
				"reason": "early_blast_contract",
				"is_spectacle": "false",
			})

	# Act 2 Signature Gambits / Set-Pieces (CASTLE focus)
	if state.biome == CBTypes.Biome.CASTLE and allow_gambits:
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


func _append_dungeon_candidates(state: CBWorldState, cands: Array[Dictionary], allow_gambits: bool = true, is_cluttered: bool = false) -> void:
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
		pref_w = mini(3, pref_w + state.rules.extra_tear_width)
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

		if allow_gambits and state.queued_lich_moves.is_empty():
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

	if allow_gambits and not is_cluttered:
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


func _is_in_window_core(state: CBWorldState, cell: Vector2i) -> bool:
	var core_r: int = maxi(1, state.window_radius - 1)
	return absi(cell.x - state.window_center.x) <= core_r and absi(cell.y - state.window_center.y) <= core_r


func _append_extract_and_bait_candidates(state: CBWorldState, cands: Array[Dictionary], is_cluttered: bool) -> void:
	# 1. EXTRACT_FOR_PUSH: pull tree out of dense cluster (>= 2 tree neighbors) onto an open flanking lane (d=2..3)
	var dense_trees: Array[Vector2i] = []
	for k: Variant in state.grid.keys():
		var p: Vector2i = k as Vector2i
		if int(state.grid[p]) == int(CBTypes.TileType.TREE):
			var n_cnt: int = 0
			for d: Vector2i in CBTypes.DIRS:
				var nb: Vector2i = p + d
				if state.grid.has(nb) and int(state.grid[nb]) == int(CBTypes.TileType.TREE):
					n_cnt += 1
			if n_cnt >= 2:
				dense_trees.append(p)
	var max_cl: int = config.max_wall_cluster if config != null else 2
	if not dense_trees.is_empty():
		var p2_map: Dictionary = predict_player_probs_2ply(state)["p2"] as Dictionary
		for k2: Variant in p2_map.keys():
			var c2: Vector2i = k2 as Vector2i
			for d: Vector2i in CBTypes.DIRS:
				var flank: Vector2i = c2 + d * 2
				var md: int = CBTypes.manhattan(flank, state.player_pos)
				if md >= 2 and md <= 3 and state.is_walkable(flank) and state.get_enemy_at(flank) == null and not CBLichCausality.would_create_wall_cluster(state.grid, flank, max_cl):
					var ex_mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.SWAP_BLOCKS, CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL, dense_trees[0], flank, Vector2i.ZERO, [dense_trees[0], flank])
					if CBLichCausality.is_move_connectivity_safe(state, ex_mv):
						cands.append({
							"label": "EXTRACT_FOR_PUSH",
							"move": ex_mv,
							"vec": [0.25, 0.45, 0.85, 0.55, 0.20, 0.0],
							"reason": "unclutter_extract" if is_cluttered else "terraform_line",
							"is_spectacle": "false",
						})
						break
			if is_cluttered:
				break

	# 2. Rare BAIT_SWAP_D1: strictly requires all 4 conditions
	if habit_trap_breaker >= 0.40 and bait_swap_cooldown == 0:
		var push_ref: CBTypes.PendingLichMove = CBLichAbilities.build_push_tree(state)
		if push_ref != null:
			for d: Vector2i in CBTypes.DIRS:
				var adj: Vector2i = state.player_pos + d
				if state.is_walkable(adj) and state.get_enemy_at(adj) == null and push_ref.preview_cells.has(adj):
					var b_mv: CBTypes.PendingLichMove = CBLichAbilities.build_swap(state, {"target_a": adj})
					if b_mv != null and count_safe_exits_after_move(state, b_mv) > 0:
						cands.append({
							"label": "BAIT_SWAP_D1",
							"move": b_mv,
							"vec": [0.65, 0.50, 0.60, 0.85, 0.25, 0.0],
							"reason": "rare_bait_swap",
							"is_bait_swap": true,
							"is_spectacle": "false",
						})
						break


func _append_atomic_relay_candidates(state: CBWorldState, cands: Array[Dictionary], clutter: Dictionary) -> void:
	if active_plan != null:
		if active_plan.step_index >= 2:
			var payoff_mv: CBTypes.PendingLichMove = CBLichAbilities.build_push_tree(state)
			if payoff_mv == null and state.biome != CBTypes.Biome.FOREST:
				payoff_mv = CBLichAbilities.build_shift(state, {"width": 2, "distance": 2, "carry_actors": true, "require_threat": true})
			if payoff_mv != null:
				cands.append({
					"label": "RELAY_PAYOFF_" + active_plan.plan_id,
					"move": payoff_mv,
					"vec": [0.95, 0.55, 0.55, 0.75, 0.60, 0.0],
					"reason": "relay_payoff",
					"is_plan_payoff": true,
					"is_spectacle": "true",
				})
		return

	# Relay 1: RELAY_EXTRACT_AND_PUSH (Step 1: terraform tree onto flank line)
	var p2_map: Dictionary = predict_player_probs_2ply(state)["p2"] as Dictionary
	var max_cl: int = config.max_wall_cluster if config != null else 2
	for k2: Variant in p2_map.keys():
		var c2: Vector2i = k2 as Vector2i
		if CBTypes.manhattan(c2, state.player_pos) >= 2 and state.is_walkable(c2) and not CBLichCausality.would_create_wall_cluster(state.grid, c2, max_cl):
			var sw_mv: CBTypes.PendingLichMove = CBLichAbilities.build_swap(state, {"target_a": c2})
			if sw_mv != null:
				var r1 := CBLichPlan.new()
				r1.plan_id = "RELAY_EXTRACT_AND_PUSH"
				r1.step_index = 1
				r1.ttl = 3
				r1.setup_cell = c2
				r1.expected_cells = [c2]
				cands.append({
					"label": "RELAY_EXTRACT",
					"move": sw_mv,
					"vec": [0.40, 0.62, 0.72, 0.78, 0.25, 0.0],
					"reason": "relay_extract",
					"plan_obj": r1,
					"is_spectacle": "false",
				})
				break

	# Relay 2: RELAY_HERD_AND_STRIKE (Step 1: single-slot countdown=2 summon/trap in core on flank)
	if state.biome != CBTypes.Biome.FOREST:
		for d: Vector2i in CBTypes.DIRS:
			var flank_c: Vector2i = state.player_pos + d * 2
			if _is_in_window_core(state, flank_c) and state.is_cell_free_for_actor(flank_c):
				var tr_mv: CBTypes.PendingLichMove = CBLichAbilities.build_trap(state, {"cell": flank_c, "kind": "BLAST" if state.biome == CBTypes.Biome.DUNGEON else "SPIKE"})
				if tr_mv != null:
					tr_mv.countdown = 2
					var r2 := CBLichPlan.new()
					r2.plan_id = "RELAY_HERD_AND_STRIKE"
					r2.step_index = 1
					r2.ttl = 3
					r2.setup_cell = flank_c
					r2.expected_cells = [state.player_pos - d]
					cands.append({
						"label": "RELAY_HERD",
						"move": tr_mv,
						"vec": [0.48, 0.55, 0.25, 0.88, 0.25, 0.0],
						"reason": "relay_herd_2t",
						"plan_obj": r2,
						"is_spectacle": "false",
					})
					break

	# Relay 3: RELAY_GOAL_AMBUSH (at 4 <= dist_to_goal <= 6, detour_excess < 3)
	var goal_dist: int = CBForestBuilder.compute_goal_distance(state)
	var det: int = int(clutter.get("detour_excess", 0))
	if goal_dist >= 4 and goal_dist <= 6 and det < (config.max_detour_excess if config != null else 3) and state.has_active_goal:
		var g_path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, state.player_pos, state.active_goal_pos)
		if g_path.size() >= 4:
			var gate_c: Vector2i = g_path[g_path.size() - 2]
			var gate_mv: CBTypes.PendingLichMove = CBLichAbilities.build_trap(state, {"cell": gate_c, "kind": "SPIKE"}) if state.biome != CBTypes.Biome.FOREST else CBLichAbilities.build_swap(state, {"target_a": gate_c})
			if gate_mv != null:
				if gate_mv.move != CBTypes.LichMove.SWAP_BLOCKS and _is_in_window_core(state, gate_c):
					gate_mv.countdown = 2
				var r3 := CBLichPlan.new()
				r3.plan_id = "RELAY_GOAL_AMBUSH"
				r3.step_index = 1
				r3.ttl = 4
				r3.anchor_cell = gate_c
				r3.setup_cell = gate_c
				r3.expected_cells = [g_path[g_path.size() - 3]]
				cands.append({
					"label": "RELAY_GOAL",
					"move": gate_mv,
					"vec": [0.35, 0.85, 0.65, 0.80, 0.30, 0.0],
					"reason": "relay_goal_ambush",
					"plan_obj": r3,
					"is_spectacle": "false",
				})


func _score_candidate(
	state: CBWorldState,
	cand: Dictionary,
	target_vec: Array[float],
	probs_2ply: Dictionary,
	base_goal_dist: int,
	clutter: Dictionary = {}
) -> Dictionary:
	var mv: CBTypes.PendingLichMove = cand.get("move", null) as CBTypes.PendingLichMove
	var mvec: Array[float] = []
	for fv: Variant in (cand["vec"] as Array):
		mvec.append(float(fv))

	var p_probs: Dictionary = probs_2ply.get("p1", {}) as Dictionary
	var p2_probs: Dictionary = probs_2ply.get("p2", {}) as Dictionary
	var lookahead_bonus: float = 0.0
	var reason: String = String(cand.get("reason", ""))
	var is_plan_payoff: bool = bool(cand.get("is_plan_payoff", false))
	var is_cluttered: bool = bool(clutter.get("is_cluttered", false))
	var rejected: bool = false

	# Check if any live enemy has an active red attack telegraph (Enemy Guard spacing valve)
	var enemy_danger_set: Dictionary = {}
	var has_close_enemy_threat: bool = (state.enemies.size() >= 2)
	for e_g: CBTypes.EnemyState in state.enemies:
		if e_g.hp > 0 and e_g.has_telegraph:
			enemy_danger_set[e_g.telegraph_target] = true
			for etc: Vector2i in e_g.telegraph_cells:
				enemy_danger_set[etc] = true
			if CBTypes.manhattan(e_g.pos, state.player_pos) <= 1:
				has_close_enemy_threat = true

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

		# Enemy-guard spacing valve: forbid overlapping PUSH_TREE onto player's safe escape tiles from a telegraphing enemy
		if not enemy_danger_set.is_empty() and mv.move == CBTypes.LichMove.PUSH_TREE:
			for d_esc: Vector2i in CBTypes.DIRS:
				var esc_p: Vector2i = state.player_pos + d_esc
				if state.is_walkable(esc_p) and not enemy_danger_set.has(esc_p):
					if threat_cells.has(esc_p):
						rejected = true
						break

		var intercept_prob: float = 0.0
		var intercept_p2: float = 0.0
		for tc: Vector2i in threat_cells:
			if p_probs.has(tc):
				intercept_prob += float(p_probs[tc])
			if p2_probs.has(tc):
				intercept_p2 += float(p2_probs[tc])
		if p_probs.has(mv.target_a):
			intercept_prob += float(p_probs[mv.target_a]) * 0.5
		if p2_probs.has(mv.target_a):
			intercept_p2 += float(p2_probs[mv.target_a]) * 0.5

		var safe_exits: int = count_safe_exits_after_move(state, mv)
		if safe_exits == 0 and p_probs.size() > 0:
			if is_plan_payoff:
				mv.params["zero_dodge_overexert"] = true
			else:
				rejected = true

		var fork_bonus: float = 0.0
		var fork_w: float = config.fork_bonus_weight if config != null else 0.35
		var zero_pen: float = config.zero_dodge_score_penalty if config != null else 0.55
		if safe_exits == 1 or safe_exits == 2:
			fork_bonus = fork_w
		elif safe_exits == 0 and p_probs.size() > 0:
			fork_bonus = -zero_pen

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
		lookahead_bonus = intercept_prob * 0.34 + intercept_p2 * 0.22 + fork_bonus + synergy * 0.30
		if is_plan_payoff and config != null:
			lookahead_bonus += config.relay_continue_bonus
		if is_cluttered and mv.move == CBTypes.LichMove.PUSH_TREE and mv.will_fall_off_edge:
			lookahead_bonus += 0.35
			reason = reason + "+unclutter"
		if is_cluttered and String(cand["label"]) == "EXTRACT_FOR_PUSH":
			lookahead_bonus += 0.30
		if String(cand["label"]) == "SUMMON_GUARD" and state.beacons_claimed >= 1 and state.enemies.is_empty() and state.player_hp >= 2:
			lookahead_bonus += 1.35
			reason = reason + "+beacon_guard"
		if mv.move == CBTypes.LichMove.SUMMON_RARE_ENEMY:
			lookahead_bonus += state.rules.mind_summon_bias
			if state.rules.mind_summon_bias > 0.0:
				reason = reason + "+summon_bias"
		if intercept_prob >= 0.35:
			reason = reason + "+intercept"
		if fork_bonus > 0.2:
			reason = reason + "+fork"
	else:
		if has_close_enemy_threat:
			lookahead_bonus += 0.35
			reason = reason + "+duel_space"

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

	if state.rules.prefer_rugpull_shifts and (String(cand["label"]) == "SHIFT_SHEAR" or String(cand["label"]) == "SHIFT_DIST2"):
		lookahead_bonus += 0.45
		reason = reason + "+shift_contract"

	var dodge_streak_hit: bool = false
	if (
		not rejected
		and mv != null
		and dodge_side_streak_count >= 2
		and dodge_side_streak_dir != 0
		and (
			mv.move == CBTypes.LichMove.SWAP_BLOCKS
			or mv.move == CBTypes.LichMove.PLACE_TRAP
			or mv.move == CBTypes.LichMove.PUSH_TREE
		)
	):
		var fwd: Vector2i = state.last_move_dir if state.last_move_dir != Vector2i.ZERO else Vector2i(1, 0)
		var lateral: Vector2i = Vector2i(fwd.y, -fwd.x) if dodge_side_streak_dir < 0 else Vector2i(-fwd.y, fwd.x)
		var expected_dodge_cell: Vector2i = state.player_pos + lateral
		var cov_cells: Array[Vector2i] = _collect_threat_cells(mv)
		if cov_cells.has(expected_dodge_cell) or mv.target_a == expected_dodge_cell or mv.target_b == expected_dodge_cell:
			if count_safe_exits_after_move(state, mv) >= 1:
				lookahead_bonus += 0.32
				dodge_streak_hit = true
				reason = reason + ("+DODGE_STREAK_LEFT" if dodge_side_streak_dir < 0 else "+DODGE_STREAK_RIGHT")

	var dot_score: float = 0.0
	for i: int in range(AXIS_COUNT):
		dot_score += target_vec[i] * mvec[i]

	var cand_label: String = String(cand.get("label", ""))
	var balance_weight: float = CBLichBalance.get_ability_weight(state, cand_label)
	if cand_label == "SPAWN_RICOCHET":
		balance_weight *= (config.ricochet_weight if config != null else 1.0)
	elif cand_label == "SPAWN_INCUBATOR":
		balance_weight *= (config.incubator_weight if config != null else 1.0)
	if mv != null and balance_weight <= 0.0:
		rejected = true

	var weighted_utility: float = (dot_score + lookahead_bonus) * (balance_weight if mv != null else 1.0)
	var total_score: float = (-999.0 if rejected else (weighted_utility - repeat_pen))
	var out: Dictionary = cand.duplicate()
	out["score"] = total_score
	out["reason"] = reason
	out["rejected"] = rejected
	out["dodge_streak_hit"] = dodge_streak_hit
	return out


func format_debug_summary(state: CBWorldState) -> String:
	var biome_str: String = CBBiomeProfile.for_biome(state.biome).display_name
	var lines: PackedStringArray = PackedStringArray()
	lines.append("[F5 ЛИЧ · %s R%d] Mood=%s  Bold=%.2f" % [biome_str, state.round_index, mood_name(mood), boldness])
	lines.append("TEMPO: %s | ATTN: %.0f | OPP: %.2f | PERCH: %s | TRIG: %s" % [
		tempo_state_name(tempo_state),
		attention,
		last_best_opp,
		perch_side_name(state.lich_perch_side),
		last_trigger_tag if not last_trigger_tag.is_empty() else "-",
	])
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
	var c_ids: PackedStringArray = PackedStringArray()
	for sc: CBContractDef in state.rules.signed_contracts:
		c_ids.append(sc.id)
	lines.append("CLUTTER: trees5x5=%d detour=+%d | RELAY: %s | CD=%d | GambitCD=%d | Preset=%s" % [
		last_clutter_trees,
		last_clutter_detour,
		active_plan.format_summary() if active_plan != null else "NONE",
		state.lich_cooldown,
		gambit_cooldown,
		config.preset_id if config != null else "default",
	])
	lines.append("HABITS: trap=%.2f rush=%.2f pend=%.2f dodge=%.2f bait=%.2f" % [
		habit_trap_breaker, habit_rusher, habit_pendulum, habit_dodger, habit_edge_baiter
	])
	lines.append("CONTRACTS: %d [%s] | FF_DMG=%d | CD_DELTA=%d" % [
		state.rules.signed_contracts.size(),
		", ".join(c_ids),
		state.rules.friendly_fire_damage,
		state.rules.lich_cd_delta,
	])
	return "\n".join(lines)


func _build_deadend_unclutter_fallback(state: CBWorldState) -> CBTypes.PendingLichMove:
	var pocket_trees: Array[Vector2i] = []
	var open_floors: Array[Vector2i] = []
	for k: Variant in state.grid.keys():
		var p: Vector2i = k as Vector2i
		var t: int = int(state.grid[p])
		var md: int = CBTypes.manhattan(p, state.player_pos)
		if t == int(CBTypes.TileType.TREE):
			if md >= 1 and md <= 3:
				pocket_trees.append(p)
		elif t == int(CBTypes.TileType.FLOOR):
			if md >= 2 and p != state.player_pos and state.get_enemy_at(p) == null:
				open_floors.append(p)

	pocket_trees.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return CBTypes.manhattan(a, state.player_pos) < CBTypes.manhattan(b, state.player_pos)
	)
	open_floors.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return CBTypes.manhattan(a, state.player_pos) > CBTypes.manhattan(b, state.player_pos)
	)

	# 1. Try pushing a nearby pocket tree sideways or off-edge with >= 1 safe exit
	for pt: Vector2i in pocket_trees:
		for d: Vector2i in CBTypes.DIRS:
			var push_mv: CBTypes.PendingLichMove = CBLichAbilities.build_push_tree(state, {
				"tree": pt,
				"dir": d,
				"require_threat": false,
			})
			if push_mv != null and count_safe_exits_after_move(state, push_mv) >= 1 and CBLichCausality.is_move_connectivity_safe(state, push_mv):
				return push_mv

	# 2. Try swapping a tree adjacent to the pocket (preferring dense clusters) onto an open floor cell
	var max_cl: int = config.max_wall_cluster if config != null else 2
	for relax_cluster: bool in [false, true]:
		for pt2: Vector2i in pocket_trees:
			var md_t: int = CBTypes.manhattan(pt2, state.player_pos)
			if md_t < 1 or md_t > 2:
				continue
			for fl: Vector2i in open_floors:
				if not relax_cluster and CBLichCausality.would_create_wall_cluster(state.grid, fl, max_cl):
					continue
				var sw_mv := CBTypes.PendingLichMove.new(
					CBTypes.LichMove.SWAP_BLOCKS,
					CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL,
					pt2,
					fl,
					Vector2i.ZERO,
					[pt2, fl]
				)
				if CBLichCausality.is_move_connectivity_safe(state, sw_mv):
					return sw_mv
	return null
