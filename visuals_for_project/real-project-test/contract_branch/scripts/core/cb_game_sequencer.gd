class_name CBGameSequencer
extends RefCounted

## Single owner of macro game stages, pacing profile, biome ladder, and clean round resets.

var state: CBWorldState = CBWorldState.new()
var pacing: CBPacingProfile = CBPacingProfile.create_on_game()
var tutorial: CBTutorialScript = CBTutorialScript.new()
var base_seed: int = 104729


func start_new_game(p_pacing: CBPacingProfile = null, p_seed: int = 104729) -> void:
	pacing = p_pacing if p_pacing != null else CBPacingProfile.create_on_game()
	base_seed = p_seed
	state.reset_mind_for_new_run()
	state.biome = CBTypes.Biome.FOREST
	state.round_index = 1
	state.player_hp = state.player_max_hp

	if pacing.run_tutorial_on_start:
		tutorial.setup_tutorial(state)
	else:
		CBForestBuilder.build_forest_round(state, pacing, _round_seed())


func step_direction(dir: Vector2i) -> Dictionary:
	return CBTurnResolver.resolve_move(state, dir, pacing, tutorial)


func apply_transition(transition_id: String) -> Array[CBTypes.TurnEvent]:
	var events: Array[CBTypes.TurnEvent] = []
	match transition_id:
		"SKIP_TUTORIAL":
			state.biome = CBTypes.Biome.FOREST
			state.round_index = 1
			state.player_hp = state.player_max_hp
			CBForestBuilder.build_forest_round(state, pacing, _round_seed())
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT))
		"NEXT_ROUND":
			if state.stage == CBTypes.Stage.TUTORIAL:
				state.biome = CBTypes.Biome.FOREST
				state.round_index = 1
				state.player_hp = state.player_max_hp
				CBForestBuilder.build_forest_round(state, pacing, _round_seed())
				events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT))
			elif state.stage == CBTypes.Stage.ON_GAME:
				CBForestBuilder.build_intermission_field(state)
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.BOARD_SWEPT,
					Vector2i.ZERO,
					Vector2i.ZERO,
					Vector2i.ZERO,
					-1,
					CBTypes.CauseId.NONE,
					CBLichTaunts.get_special("INTERMISSION_ENTER")
				))
			elif state.stage == CBTypes.Stage.INTERMISSION_FIELD:
				var prev_biome: CBTypes.Biome = state.biome
				advance_to_next_round()
				var taunt_text: String = ""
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
		"JUMP_CASTLE":
			events = debug_jump_to_castle()
		"JUMP_DUNGEON":
			events = debug_jump_to_dungeon()
		"RESPAWN_ROUND":
			state.player_hp = state.player_max_hp
			CBForestBuilder.build_forest_round(state, pacing, _round_seed())
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOARD_SWEPT))
	return events


func advance_to_next_round() -> void:
	state.round_index += 1
	if state.round_index <= pacing.rounds_per_biome:
		state.biome = CBTypes.Biome.FOREST
	elif state.round_index <= pacing.rounds_per_biome * 2:
		state.biome = CBTypes.Biome.CASTLE
	else:
		state.biome = CBTypes.Biome.DUNGEON
	CBForestBuilder.build_forest_round(state, pacing, _round_seed())


func debug_jump_to_castle() -> Array[CBTypes.TurnEvent]:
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


func debug_reset_current_stage() -> void:
	if state.stage == CBTypes.Stage.TUTORIAL:
		state.player_hp = state.player_max_hp
		tutorial.setup_tutorial(state)
	elif state.stage == CBTypes.Stage.ON_GAME:
		state.player_hp = state.player_max_hp
		CBForestBuilder.build_forest_round(state, pacing, _round_seed())
	elif state.stage == CBTypes.Stage.INTERMISSION_FIELD:
		CBForestBuilder.build_intermission_field(state)


func get_current_biome_display_name() -> String:
	return CBBiomeProfile.for_biome(state.biome).display_name


func _round_seed() -> int:
	return base_seed + state.round_index * 7919
