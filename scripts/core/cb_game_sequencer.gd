class_name CBGameSequencer
extends RefCounted

## Single owner of macro game stages, pacing profile, biome ladder, contract table timing, and clean round resets.

var state: CBWorldState = CBWorldState.new()
var pacing: CBPacingProfile = CBPacingProfile.create_on_game()
var tutorial: CBTutorialScript = CBTutorialScript.new()
var base_seed: int = 104729
var active_scenario: CBTransitionScenario = null
var pending_next_round_after_scenario: bool = false
var pending_next_round_after_contract: bool = false
var pending_respect_bonus: float = 0.0


func set_meta_memory(p_meta: CBMetaMemory) -> void:
	if p_meta != null:
		state.meta = p_meta


func start_new_game(
	p_pacing: CBPacingProfile = null,
	p_seed: int = 104729,
	p_skip_vow: bool = false,
	p_open_main_menu: bool = false
) -> void:
	pacing = p_pacing if p_pacing != null else CBPacingProfile.create_on_game()
	base_seed = p_seed
	active_scenario = null
	pending_next_round_after_scenario = false
	pending_next_round_after_contract = false
	pending_respect_bonus = 0.0
	CBBossChoreographer.reset_runtime()
	if state.stage != CBTypes.Stage.BOSS_FIGHT:
		state.reset_boss_state()
	state.active_scenario_id = ""
	state.active_sequence_id = ""
	state.rng.seed = p_seed
	state.reset_mind_for_new_run()
	state.biome = CBTypes.Biome.FOREST
	state.round_index = 1
	state.player_hp = state.player_max_hp

	if p_open_main_menu:
		open_main_menu()
		return

	if pacing.run_tutorial_on_start:
		tutorial.setup_tutorial(state)
		if pacing.show_vow_on_start and not p_skip_vow:
			open_vow_contract_table()
	else:
		if p_skip_vow or not pacing.show_vow_on_start:
			CBForestBuilder.build_forest_round(state, pacing, _round_seed())
		else:
			CBForestBuilder.build_forest_round(state, pacing, _round_seed())
			state.stage = CBTypes.Stage.CONTRACT_TABLE
			state.table_mode = "VOW"
			state.table_return_stage = CBTypes.Stage.ON_GAME
			state.table_cards = [CBContractCatalog.create_vow()]


func open_main_menu() -> void:
	CBBossChoreographer.reset_runtime()
	state.reset_boss_state()
	state.clear_for_new_board()
	state.stage = CBTypes.Stage.MAIN_MENU
	state.biome = CBTypes.Biome.FOREST
	state.round_index = 1
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	state.player_pos = Vector2i(0, 1)
	state.prev_player_pos = Vector2i(0, 1)
	state.recompute_bounds()


func start_story_from_menu(
	p_seed: int = -1,
	skip_tutorial_if_completed: bool = true,
	difficulty_id: String = "hard"
) -> void:
	CBBossChoreographer.reset_runtime()
	pacing.apply_difficulty(difficulty_id)
	var use_seed: int = p_seed
	if use_seed < 0:
		use_seed = randi() & 0x7fffffff
		if use_seed == 0:
			use_seed = 1
	start_new_game(pacing, use_seed, false, false)
	if skip_tutorial_if_completed and state.meta != null and state.meta.tutorial_completed:
		CBForestBuilder.build_forest_round(state, pacing, _round_seed())
		state.stage = CBTypes.Stage.CONTRACT_TABLE
		state.table_mode = "VOW"
		state.table_return_stage = CBTypes.Stage.ON_GAME
		state.table_cards = [CBContractCatalog.create_vow()]


func start_tutorial_from_menu() -> void:
	CBBossChoreographer.reset_runtime()
	start_new_game(pacing, base_seed, true, false)
	ensure_vow_signed()
	tutorial.setup_tutorial(state)


func return_to_main_menu() -> void:
	CBBossChoreographer.reset_runtime()
	state.reset_boss_state()
	active_scenario = null
	pending_next_round_after_scenario = false
	pending_next_round_after_contract = false
	pending_respect_bonus = 0.0
	state.active_scenario_id = ""
	state.active_sequence_id = ""
	state.reset_mind_for_new_run()
	open_main_menu()


func open_ending_table() -> void:
	state.stage = CBTypes.Stage.CONTRACT_TABLE
	state.table_mode = "ENDING"
	state.table_return_stage = CBTypes.Stage.MAIN_MENU
	state.table_cards = CBEndingCatalog.create_ending_cards()


func select_ending_at(card_index: int) -> String:
	if state.stage != CBTypes.Stage.CONTRACT_TABLE or state.table_mode != "ENDING" or state.table_cards.is_empty():
		return ""
	var idx: int = clampi(card_index, 0, state.table_cards.size() - 1)
	var chosen: CBContractDef = state.table_cards[idx]
	state.selected_ending_id = chosen.id
	state.table_cards.clear()
	state.table_mode = ""
	state.stage = CBTypes.Stage.CUTSCENE
	return chosen.id


func open_vow_contract_table() -> void:
	state.stage = CBTypes.Stage.CONTRACT_TABLE
	state.table_mode = "VOW"
	state.table_return_stage = CBTypes.Stage.TUTORIAL
	state.table_cards = [CBContractCatalog.create_vow()]


func open_draft_contract_table(return_stage: CBTypes.Stage = CBTypes.Stage.INTERMISSION_FIELD) -> void:
	state.stage = CBTypes.Stage.CONTRACT_TABLE
	state.table_mode = "DRAFT"
	state.table_return_stage = return_stage
	state.table_cards = CBContractCatalog.draw_three_for_table(state, state.rng)


func should_open_contract_table_after_round(round_idx: int) -> bool:
	if pacing.table_every_round:
		return true
	if round_idx <= pacing.rounds_per_biome * 3 and (round_idx % pacing.rounds_per_biome == 1):
		return true
	return false


func can_sign_contract(def: CBContractDef) -> bool:
	return def != null and (state.player_max_hp - def.hp_sacrifice_cost >= 1)


func sign_contract_at(card_index: int) -> CBContractDef:
	if state.stage != CBTypes.Stage.CONTRACT_TABLE or state.table_cards.is_empty():
		return null
	var idx: int = clampi(card_index, 0, state.table_cards.size() - 1)
	var chosen: CBContractDef = state.table_cards[idx]
	if not can_sign_contract(chosen):
		return null
	state.total_hp_sacrificed += chosen.hp_sacrifice_cost
	state.rules.sign_contract(chosen, state)
	state.player_max_hp = maxi(1, state.player_max_hp)
	state.player_hp = mini(state.player_hp, state.player_max_hp)
	state.table_cards.clear()
	state.table_mode = ""
	state.stage = state.table_return_stage
	if pending_next_round_after_contract:
		pending_next_round_after_contract = false
		var _adv_ev: Array[CBTypes.TurnEvent] = []
		_advance_after_round_end(_adv_ev)
	if state.stage == CBTypes.Stage.ON_GAME:
		var min_req: int = 0 if pacing.beacons_per_round <= 0 else 1
		state.beacons_required = maxi(min_req, pacing.beacons_per_round + state.rules.beacons_per_round_delta)
	return chosen


func ensure_vow_signed() -> void:
	if not state.rules.has_contract("vow_origin"):
		state.rules.sign_contract(CBContractCatalog.create_vow(), state)


func step_direction(dir: Vector2i) -> Dictionary:
	if state.stage == CBTypes.Stage.SCRIPTED_SCENARIO and active_scenario != null:
		return active_scenario.on_player_step(state, dir, pacing)
	return CBTurnResolver.resolve_move(state, dir, pacing, tutorial)


func _biome_for_round(round_idx: int) -> CBTypes.Biome:
	if round_idx <= pacing.rounds_per_biome:
		return CBTypes.Biome.FOREST
	if round_idx <= pacing.rounds_per_biome * 2:
		return CBTypes.Biome.CASTLE
	return CBTypes.Biome.DUNGEON


func check_transition_scenario(from_biome: CBTypes.Biome, to_biome: CBTypes.Biome, next_round: int) -> CBTransitionScenario:
	return CBTransitionScenario.find_for_transition(from_biome, to_biome, next_round)


func start_interactive_scenario(scenario: CBTransitionScenario, return_stage: CBTypes.Stage = CBTypes.Stage.ON_GAME) -> void:
	if scenario == null:
		return
	active_scenario = scenario
	pending_next_round_after_scenario = false
	state.return_stage_after_cutscene = return_stage
	state.active_scenario_id = scenario.id
	state.active_sequence_id = scenario.id
	scenario.setup_grid(state)


func complete_active_scenario() -> Array[CBTypes.TurnEvent]:
	var events: Array[CBTypes.TurnEvent] = []
	var prev_biome: CBTypes.Biome = state.biome
	if active_scenario != null:
		active_scenario.cleanup_to_next_stage(state)
		active_scenario = null
	state.active_scenario_id = ""
	state.active_sequence_id = ""
	if pending_next_round_after_scenario:
		pending_next_round_after_scenario = false
		advance_to_next_round()
		if pending_respect_bonus > 0.0:
			state.mind.respect = clampf(state.mind.respect + pending_respect_bonus, 0.0, 1.0)
			pending_respect_bonus = 0.0
		var taunt_text: String = ""
		if state.biome != prev_biome and state.rules.full_heal_on_biome_change:
			state.player_hp = state.player_max_hp
		if state.biome == CBTypes.Biome.CASTLE and prev_biome != CBTypes.Biome.CASTLE:
			taunt_text = CBLichTaunts.get_special("CASTLE_ENTER")
		elif state.biome == CBTypes.Biome.DUNGEON and prev_biome != CBTypes.Biome.DUNGEON:
			taunt_text = CBLichTaunts.get_special("DUNGEON_ENTER")
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.BOARD_SWEPT,
			Vector2i.ZERO,
			Vector2i.ZERO,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.NONE,
			taunt_text
		))
	else:
		state.stage = state.return_stage_after_cutscene
		if state.stage == CBTypes.Stage.ON_GAME and state.grid.is_empty():
			CBForestBuilder.build_forest_round(state, pacing, _round_seed())
		events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT))
	return events


func apply_transition(transition_id: String) -> Array[CBTypes.TurnEvent]:
	var events: Array[CBTypes.TurnEvent] = []
	match transition_id:
		"SKIP_TUTORIAL":
			if state.meta != null:
				state.meta.tutorial_skipped_count += 1
			ensure_vow_signed()
			state.biome = CBTypes.Biome.FOREST
			state.round_index = 1
			state.player_hp = state.player_max_hp
			CBForestBuilder.build_forest_round(state, pacing, _round_seed())
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT))
		"NEXT_ROUND":
			if state.stage == CBTypes.Stage.TUTORIAL:
				if state.meta != null:
					state.meta.tutorial_completed = true
				ensure_vow_signed()
				state.biome = CBTypes.Biome.FOREST
				state.round_index = 1
				state.player_hp = state.player_max_hp
				CBForestBuilder.build_forest_round(state, pacing, _round_seed())
				events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT))
			elif state.stage == CBTypes.Stage.ON_GAME:
				if state.meta != null:
					state.meta.blend_habits_from_mind(state.mind)
					state.meta.took_damage_in_current_round = false
				var finished_round: int = state.round_index
				if should_open_contract_table_after_round(finished_round):
					open_draft_contract_table(CBTypes.Stage.ON_GAME)
					pending_next_round_after_contract = true
					return events
				return _advance_after_round_end(events)
			elif state.stage == CBTypes.Stage.INTERMISSION_FIELD:
				return _advance_after_round_end(events)
		"COMPLETE_SCENARIO":
			events = complete_active_scenario()
		"COLLAPSE_EARLY":
			pending_respect_bonus = 0.0
			events = complete_active_scenario()
		"COLLAPSE_FULL":
			pending_respect_bonus = 0.20
			events = complete_active_scenario()
		"JUMP_CASTLE":
			events = debug_jump_to_castle()
		"JUMP_DUNGEON":
			events = debug_jump_to_dungeon()
		"RESPAWN_ROUND":
			if state.meta != null:
				state.meta.blend_habits_from_mind(state.mind)
				state.meta.took_damage_in_current_round = false
			state.player_hp = state.player_max_hp
			CBForestBuilder.build_forest_round(state, pacing, _round_seed())
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT))
		"RESTART_SCENARIO":
			state.player_hp = state.player_max_hp
			if active_scenario != null:
				active_scenario.setup_grid(state)
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT))
		"BOSS_CHECKPOINT_RESPAWN":
			if state.meta != null:
				state.meta.blend_habits_from_mind(state.mind)
				state.meta.took_damage_in_current_round = false
			events = CBBossChoreographer.respawn_at_checkpoint(state)
		"BOSS_VICTORY":
			open_ending_table()
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOSS_VICTORY))
			CBBossChoreographer.reset_runtime()
			if state.stage != CBTypes.Stage.BOSS_FIGHT:
				state.reset_boss_state()
	return events


func _advance_after_round_end(events: Array[CBTypes.TurnEvent]) -> Array[CBTypes.TurnEvent]:
	if pacing.enable_story_boss and state.round_index >= pacing.rounds_per_biome * 3:
		return CBBossChoreographer.enter_boss_sanctum(state, false)
	var prev_biome: CBTypes.Biome = state.biome
	var next_biome: CBTypes.Biome = _biome_for_round(state.round_index + 1)
	if pacing.play_transition_scenarios:
		var sc: CBTransitionScenario = check_transition_scenario(prev_biome, next_biome, state.round_index + 1)
		if sc != null:
			active_scenario = sc
			pending_next_round_after_scenario = true
			state.return_stage_after_cutscene = CBTypes.Stage.ON_GAME
			state.active_scenario_id = sc.id
			state.active_sequence_id = sc.id
			state.stage = CBTypes.Stage.CUTSCENE
			return events
	advance_to_next_round()
	var taunt_text: String = ""
	if state.biome != prev_biome and state.rules.full_heal_on_biome_change:
		state.player_hp = state.player_max_hp
	if state.biome == CBTypes.Biome.CASTLE and prev_biome != CBTypes.Biome.CASTLE:
		taunt_text = CBLichTaunts.get_special("CASTLE_ENTER")
	elif state.biome == CBTypes.Biome.DUNGEON and prev_biome != CBTypes.Biome.DUNGEON:
		taunt_text = CBLichTaunts.get_special("DUNGEON_ENTER")
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOARD_SWEPT,
		Vector2i.ZERO,
		Vector2i.ZERO,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.NONE,
		taunt_text
	))
	return events


func advance_to_next_round() -> void:
	var prev_biome: CBTypes.Biome = state.biome
	state.round_index += 1
	if state.round_index <= pacing.rounds_per_biome:
		state.biome = CBTypes.Biome.FOREST
	elif state.round_index <= pacing.rounds_per_biome * 2:
		state.biome = CBTypes.Biome.CASTLE
	else:
		state.biome = CBTypes.Biome.DUNGEON
	if state.biome != prev_biome:
		state.biome_max_hp_bonus += 1
		state.rules.recompute(state)
	CBForestBuilder.build_forest_round(state, pacing, _round_seed())


func debug_open_contract_table() -> void:
	var ret: CBTypes.Stage = state.stage if state.stage != CBTypes.Stage.CONTRACT_TABLE else state.table_return_stage
	if not state.rules.has_contract("vow_origin") and state.stage == CBTypes.Stage.TUTORIAL:
		state.stage = CBTypes.Stage.CONTRACT_TABLE
		state.table_mode = "VOW"
		state.table_return_stage = ret
		state.table_cards = [CBContractCatalog.create_vow()]
	else:
		ensure_vow_signed()
		open_draft_contract_table(ret)


func debug_jump_to_castle() -> Array[CBTypes.TurnEvent]:
	active_scenario = null
	pending_next_round_after_scenario = false
	pending_next_round_after_contract = false
	state.active_scenario_id = ""
	state.active_sequence_id = ""
	ensure_vow_signed()
	state.biome = CBTypes.Biome.CASTLE
	state.round_index = pacing.rounds_per_biome + 1
	state.player_hp = state.player_max_hp
	CBForestBuilder.build_forest_round(state, pacing, _round_seed())
	var evs: Array[CBTypes.TurnEvent] = [
		CBTypes.TurnEvent.new(
			CBTypes.EventType.BOARD_SWEPT,
			Vector2i.ZERO,
			Vector2i.ZERO,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.NONE,
			CBLichTaunts.get_special("CASTLE_ENTER")
		)
	]
	return evs


func debug_jump_to_dungeon() -> Array[CBTypes.TurnEvent]:
	active_scenario = null
	pending_next_round_after_scenario = false
	pending_next_round_after_contract = false
	state.active_scenario_id = ""
	state.active_sequence_id = ""
	ensure_vow_signed()
	state.biome = CBTypes.Biome.DUNGEON
	state.round_index = pacing.rounds_per_biome * 2 + 1
	state.player_hp = state.player_max_hp
	CBForestBuilder.build_forest_round(state, pacing, _round_seed())
	var evs: Array[CBTypes.TurnEvent] = [
		CBTypes.TurnEvent.new(
			CBTypes.EventType.BOARD_SWEPT,
			Vector2i.ZERO,
			Vector2i.ZERO,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.NONE,
			CBLichTaunts.get_special("DUNGEON_ENTER")
		)
	]
	return evs


func debug_complete_beacons() -> Vector2i:
	if state.stage != CBTypes.Stage.ON_GAME:
		return Vector2i.ZERO
	if state.has_active_goal and state.grid.has(state.active_goal_pos) and state.get_tile(state.active_goal_pos) == int(CBTypes.TileType.FOREST_BEACON):
		state.set_tile(state.active_goal_pos, int(CBTypes.TileType.FLOOR))
	state.beacons_claimed = state.beacons_required
	return CBForestBuilder.place_portal_near_frontier(
		state,
		CBTypes.TileType.NEXT_ROUND_PORTAL
	)


func debug_skip_tutorial() -> Array[CBTypes.TurnEvent]:
	return apply_transition("SKIP_TUTORIAL")


func debug_jump_to_boss() -> Array[CBTypes.TurnEvent]:
	active_scenario = null
	pending_next_round_after_scenario = false
	pending_next_round_after_contract = false
	state.active_scenario_id = ""
	state.active_sequence_id = ""
	return CBBossChoreographer.enter_boss_sanctum(state, true)


func debug_start_castle_bridge() -> Array[CBTypes.TurnEvent]:
	ensure_vow_signed()
	state.round_index = pacing.rounds_per_biome
	state.biome = CBTypes.Biome.FOREST
	state.player_hp = state.player_max_hp
	var sc: CBTransitionScenario = CBTransitionScenario.create_castle_bridge()
	start_interactive_scenario(sc, CBTypes.Stage.ON_GAME)
	pending_next_round_after_scenario = true
	return [CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT)]


func debug_start_dungeon_collapse() -> Array[CBTypes.TurnEvent]:
	ensure_vow_signed()
	state.round_index = pacing.rounds_per_biome * 2
	state.biome = CBTypes.Biome.CASTLE
	state.player_hp = state.player_max_hp
	var sc: CBTransitionScenario = CBTransitionScenario.create_dungeon_collapse()
	start_interactive_scenario(sc, CBTypes.Stage.ON_GAME)
	pending_next_round_after_scenario = true
	return [CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT)]


func debug_advance_boss_phase() -> Array[CBTypes.TurnEvent]:
	var events: Array[CBTypes.TurnEvent] = []
	if state.stage != CBTypes.Stage.BOSS_FIGHT:
		return debug_jump_to_boss()
	var res_tr: String = CBBossChoreographer.on_avatar_struck(state, events)
	if res_tr == "BOSS_VICTORY":
		open_ending_table()
	return events


func debug_reset_current_stage() -> void:
	if state.stage == CBTypes.Stage.MAIN_MENU:
		return
	if state.stage == CBTypes.Stage.BOSS_FIGHT:
		CBBossChoreographer.respawn_at_checkpoint(state)
		return
	if state.stage == CBTypes.Stage.TUTORIAL:
		state.player_hp = state.player_max_hp
		tutorial.setup_tutorial(state)
	elif state.stage == CBTypes.Stage.ON_GAME:
		state.player_hp = state.player_max_hp
		CBForestBuilder.build_forest_round(state, pacing, _round_seed())
	elif state.stage == CBTypes.Stage.INTERMISSION_FIELD:
		CBForestBuilder.build_intermission_field(state)
	elif state.stage == CBTypes.Stage.SCRIPTED_SCENARIO and active_scenario != null:
		state.player_hp = state.player_max_hp
		active_scenario.setup_grid(state)


func get_current_biome_display_name() -> String:
	return CBBiomeProfile.for_biome(state.biome).display_name


func to_save_dict() -> Dictionary:
	var signed_ids: Array[String] = []
	for contract_def: CBContractDef in state.rules.signed_contracts:
		signed_ids.append(contract_def.id)
	var table_card_ids: Array[String] = []
	for card_def: CBContractDef in state.table_cards:
		table_card_ids.append(card_def.id)
	return {
		"schema_version": 1,
		"stage": int(state.stage),
		"biome": int(state.biome),
		"round_index": state.round_index,
		"beacons_per_round": pacing.beacons_per_round,
		"base_seed": base_seed,
		"player_hp": state.player_hp,
		"player_max_hp": state.player_max_hp,
		"biome_max_hp_bonus": state.biome_max_hp_bonus,
		"total_hp_sacrificed": state.total_hp_sacrificed,
		"signed_contract_ids": signed_ids,
		"pending_next_round_after_contract": pending_next_round_after_contract,
		"table_mode": state.table_mode,
		"table_return_stage": int(state.table_return_stage),
		"table_card_ids": table_card_ids,
		"boss_checkpoint_phase": state.boss_checkpoint_phase,
		"mind_snapshot": {
			"habit_trap_breaker": state.mind.habit_trap_breaker,
			"habit_edge_baiter": state.mind.habit_edge_baiter,
			"habit_rusher": state.mind.habit_rusher,
			"habit_dodger": state.mind.habit_dodger,
			"habit_pendulum": state.mind.habit_pendulum,
			"respect": state.mind.respect,
			"boldness": state.mind.boldness,
		},
	}


func from_save_dict(d: Dictionary) -> bool:
	if d == null:
		return false
	if int(d.get("schema_version", 0)) != 1:
		return false
	var target_stage: int = int(d.get("stage", -1))
	if (
		target_stage != int(CBTypes.Stage.ON_GAME)
		and target_stage != int(CBTypes.Stage.CONTRACT_TABLE)
		and target_stage != int(CBTypes.Stage.BOSS_FIGHT)
	):
		return false

	active_scenario = null
	pending_next_round_after_scenario = false
	pending_respect_bonus = 0.0
	CBBossChoreographer.reset_runtime()
	if target_stage != int(CBTypes.Stage.BOSS_FIGHT):
		state.reset_boss_state()
	state.active_scenario_id = ""
	state.active_sequence_id = ""
	state.selected_ending_id = ""

	base_seed = int(d.get("base_seed", base_seed))
	pacing.beacons_per_round = clampi(int(d.get("beacons_per_round", pacing.beacons_per_round)), 0, 2)
	state.rng.seed = base_seed
	state.biome = int(d.get("biome", int(state.biome)))
	state.round_index = maxi(1, int(d.get("round_index", 1)))
	state.biome_max_hp_bonus = int(d.get("biome_max_hp_bonus", 0))
	state.total_hp_sacrificed = int(d.get("total_hp_sacrificed", 0))
	pending_next_round_after_contract = bool(d.get("pending_next_round_after_contract", false))

	state.rules.signed_contracts.clear()
	state.rules.suspended_for_boss = false
	var signed_ids: Variant = d.get("signed_contract_ids", [])
	if signed_ids is Array:
		for id_value: Variant in (signed_ids as Array):
			var contract_def: CBContractDef = _find_contract_by_id(String(id_value))
			if contract_def != null:
				state.rules.signed_contracts.append(contract_def)
	state.rules.recompute(state)

	var snapshot_value: Variant = d.get("mind_snapshot", {})
	var snapshot: Dictionary = {}
	if snapshot_value is Dictionary:
		snapshot = snapshot_value as Dictionary

	var saved_stage: int = target_stage
	if saved_stage == int(CBTypes.Stage.ON_GAME):
		CBForestBuilder.build_forest_round(state, pacing, _round_seed())
		state.player_hp = clampi(int(d.get("player_hp", state.player_max_hp)), 1, state.player_max_hp)
	elif saved_stage == int(CBTypes.Stage.CONTRACT_TABLE):
		CBForestBuilder.build_forest_round(state, pacing, _round_seed())
		state.stage = CBTypes.Stage.CONTRACT_TABLE
		state.table_mode = String(d.get("table_mode", ""))
		state.table_return_stage = int(d.get("table_return_stage", int(CBTypes.Stage.ON_GAME)))
		state.table_cards.clear()
		var card_ids: Variant = d.get("table_card_ids", [])
		if card_ids is Array:
			for card_id_value: Variant in (card_ids as Array):
				var card_def: CBContractDef = _find_contract_by_id(String(card_id_value))
				if card_def != null:
					state.table_cards.append(card_def)
		state.player_hp = clampi(int(d.get("player_hp", state.player_max_hp)), 1, state.player_max_hp)
	else:
		CBBossChoreographer.enter_boss_sanctum(state, false)
		state.boss_checkpoint_phase = clampi(int(d.get("boss_checkpoint_phase", 1)), 1, 5)
		CBBossChoreographer.respawn_at_checkpoint(state)

	if not snapshot.is_empty():
		state.mind.habit_trap_breaker = clampf(float(snapshot.get("habit_trap_breaker", 0.0)), 0.0, 1.0)
		state.mind.habit_edge_baiter = clampf(float(snapshot.get("habit_edge_baiter", 0.0)), 0.0, 1.0)
		state.mind.habit_rusher = clampf(float(snapshot.get("habit_rusher", 0.0)), 0.0, 1.0)
		state.mind.habit_dodger = clampf(float(snapshot.get("habit_dodger", 0.0)), 0.0, 1.0)
		state.mind.habit_pendulum = clampf(float(snapshot.get("habit_pendulum", 0.0)), 0.0, 1.0)
		state.mind.respect = clampf(float(snapshot.get("respect", 0.0)), 0.0, 1.0)
		state.mind.boldness = clampf(float(snapshot.get("boldness", state.mind.boldness)), 0.0, 1.0)
	return true


func _find_contract_by_id(contract_id: String) -> CBContractDef:
	if contract_id.is_empty():
		return null
	if contract_id == "vow_origin":
		return CBContractCatalog.create_vow()
	for playable: CBContractDef in CBContractCatalog.get_all_playable():
		if playable.id == contract_id:
			return playable
	for ending_card: CBContractDef in CBEndingCatalog.create_ending_cards():
		if ending_card.id == contract_id:
			return ending_card
	return null


func _round_seed() -> int:
	return base_seed + state.round_index * 7919
