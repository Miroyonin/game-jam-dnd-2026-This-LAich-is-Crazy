class_name CBTutorialScript
extends RefCounted

## Wordless 4-etude JSaB-style tutorial with physical 2-step SKIP_PORTAL.

var _warned_skip: bool = false
var _etude3_triggered: bool = false
var _etude4_triggered: bool = false


func setup_tutorial(state: CBWorldState) -> void:
	state.clear_for_new_board()
	state.stage = CBTypes.Stage.TUTORIAL
	state.tutorial_etude = 1
	state.player_hp = state.player_max_hp
	_warned_skip = false
	_etude3_triggered = false
	_etude4_triggered = false

	for y: int in range(-8, 2):
		for x: int in range(-3, 11):
			state.set_tile(Vector2i(x, y), int(CBTypes.TileType.WALL))

	state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.SKIP_PORTAL))
	state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.SKIP_WARNING))
	state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.FLOOR))
	state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.FLOOR))
	state.set_tile(Vector2i(3, 0), int(CBTypes.TileType.TUTORIAL_BEACON))

	state.player_pos = Vector2i(0, 0)
	state.prev_player_pos = Vector2i(0, 0)
	state.active_goal_pos = Vector2i(3, 0)
	state.has_active_goal = true
	state.recompute_bounds()


func on_beacon_claimed(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state.tutorial_etude != 1:
		return
	state.set_tile(Vector2i(3, 0), int(CBTypes.TileType.FLOOR))
	state.set_tile(Vector2i(3, -1), int(CBTypes.TileType.FLOOR))
	state.set_tile(Vector2i(3, -2), int(CBTypes.TileType.TREE))
	state.set_tile(Vector2i(4, -2), int(CBTypes.TileType.FLOOR))
	state.set_tile(Vector2i(3, -3), int(CBTypes.TileType.FLOOR))

	state.tutorial_etude = 2
	state.active_goal_pos = Vector2i(3, -3)
	state.has_active_goal = true
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.LICH_TAUNT,
		Vector2i(3, 0),
		Vector2i.ZERO,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_TUTORIAL,
		CBLichTaunts.get_special("TUTORIAL_ETUDE_1")
	))


func on_player_moved(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state.player_pos == Vector2i(-1, 0) and not _warned_skip:
		_warned_skip = true
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.LICH_TAUNT,
			state.player_pos,
			Vector2i.ZERO,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_TUTORIAL,
			CBLichTaunts.get_special("SKIP_WARNING")
		))

	if state.tutorial_etude == 2 and state.player_pos == Vector2i(3, -3):
		for y: int in range(-6, -3):
			for x: int in range(2, 5):
				state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
		state.set_tile(Vector2i(3, -7), int(CBTypes.TileType.TREE))
		state.tutorial_etude = 3
		state.active_goal_pos = Vector2i(5, -5)
		state.has_active_goal = true

	if state.tutorial_etude == 3 and state.player_pos == Vector2i(3, -4):
		if state.get_tile(Vector2i(3, -3)) != int(CBTypes.TileType.WALL):
			state.set_tile(Vector2i(3, -3), int(CBTypes.TileType.WALL))


func on_lich_move_executed(
	state: CBWorldState,
	executed: CBTypes.PendingLichMove,
	_events: Array[CBTypes.TurnEvent]
) -> void:
	if state.tutorial_etude == 3 and executed.move == CBTypes.LichMove.PUSH_TREE:
		state.set_tile(Vector2i(5, -5), int(CBTypes.TileType.FLOOR))
		for y: int in range(-6, -3):
			for x: int in range(6, 9):
				state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
		state.set_tile(Vector2i(9, -5), int(CBTypes.TileType.WALL))
		state.tutorial_etude = 4
		state.active_goal_pos = Vector2i(9, -5)
		state.has_active_goal = true


func on_enemy_killed(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state.tutorial_etude == 4 and state.enemies.is_empty():
		var portal_pos := Vector2i(9, -5)
		state.set_tile(portal_pos, int(CBTypes.TileType.NEXT_ROUND_PORTAL))
		state.active_goal_pos = portal_pos
		state.has_active_goal = true
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.PORTAL_OPENED,
			portal_pos,
			portal_pos,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_TUTORIAL,
			CBLichTaunts.get_special("TUTORIAL_PORTAL")
		))


func evaluate_lich(state: CBWorldState) -> CBTypes.PendingLichMove:
	if state.pending_lich_move != null:
		return null

	if state.tutorial_etude == 2:
		if (
			state.player_pos == Vector2i(3, -1)
			and state.get_tile(Vector2i(3, -2)) == int(CBTypes.TileType.TREE)
			and state.get_tile(Vector2i(4, -2)) == int(CBTypes.TileType.FLOOR)
		):
			var preview: Array[Vector2i] = [Vector2i(3, -2), Vector2i(4, -2)]
			return CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.CauseId.CAUSE_TUTORIAL,
				Vector2i(3, -2),
				Vector2i(4, -2),
				Vector2i.ZERO,
				preview
			)
		if (
			state.player_pos == Vector2i(3, -2)
			and state.get_tile(Vector2i(4, -2)) == int(CBTypes.TileType.TREE)
			and state.get_tile(Vector2i(3, -3)) == int(CBTypes.TileType.FLOOR)
		):
			var preview_close: Array[Vector2i] = [Vector2i(4, -2), Vector2i(3, -3)]
			return CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.CauseId.CAUSE_TUTORIAL,
				Vector2i(4, -2),
				Vector2i(3, -3),
				Vector2i.ZERO,
				preview_close
			)
		if (
			state.player_pos == Vector2i(3, -2)
			and state.get_tile(Vector2i(3, -3)) == int(CBTypes.TileType.TREE)
			and state.get_tile(Vector2i(4, -2)) == int(CBTypes.TileType.FLOOR)
		):
			var preview_reopen: Array[Vector2i] = [Vector2i(3, -3), Vector2i(4, -2)]
			return CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.CauseId.CAUSE_TUTORIAL,
				Vector2i(3, -3),
				Vector2i(4, -2),
				Vector2i.ZERO,
				preview_reopen
			)

	if state.tutorial_etude == 3 and not _etude3_triggered:
		if state.player_pos.y <= -4 and state.player_pos.x == 3 and state.get_tile(Vector2i(3, -7)) == int(CBTypes.TileType.TREE):
			_etude3_triggered = true
			var preview: Array[Vector2i] = [Vector2i(3, -6), Vector2i(3, -5), Vector2i(3, -4)]
			return CBTypes.PendingLichMove.new(
				CBTypes.LichMove.PUSH_TREE,
				CBTypes.CauseId.CAUSE_TUTORIAL,
				Vector2i(3, -7),
				Vector2i(3, -4),
				Vector2i(0, 1),
				preview
			)

	if state.tutorial_etude == 4 and not _etude4_triggered:
		if state.player_pos.x >= 5 and state.enemies.is_empty() and state.enemies_spawned_in_round == 0:
			var spawn_pos := Vector2i(8, -5)
			if state.player_pos == spawn_pos:
				spawn_pos = Vector2i(7, -5)
			_etude4_triggered = true
			var preview: Array[Vector2i] = [spawn_pos]
			return CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SUMMON_RARE_ENEMY,
				CBTypes.CauseId.CAUSE_TUTORIAL,
				spawn_pos,
				spawn_pos,
				Vector2i.ZERO,
				preview
			)

	return null


func get_taunt_for_telegraph(state: CBWorldState, move: CBTypes.PendingLichMove) -> String:
	if move.move == CBTypes.LichMove.SWAP_BLOCKS and state.tutorial_etude == 2:
		if move.target_b == Vector2i(3, -3):
			return CBLichTaunts.get_special("TUTORIAL_ETUDE_2_CLOSE")
		return CBLichTaunts.get_special("TUTORIAL_ETUDE_2")
	if move.move == CBTypes.LichMove.PUSH_TREE:
		return CBLichTaunts.get_special("TUTORIAL_ETUDE_3")
	if move.move == CBTypes.LichMove.SUMMON_RARE_ENEMY:
		return CBLichTaunts.get_special("TUTORIAL_ETUDE_4")
	return ""


func reset_current_etude_on_death(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	state.player_hp = state.player_max_hp
	state.pending_lich_move = null
	state.enemies.clear()
	if state.tutorial_etude == 3:
		for y: int in range(-6, -3):
			for x: int in range(2, 5):
				state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
		state.set_tile(Vector2i(3, -7), int(CBTypes.TileType.TREE))
		state.player_pos = Vector2i(3, -4)
		state.prev_player_pos = Vector2i(3, -4)
		_etude3_triggered = false
	elif state.tutorial_etude == 4:
		state.player_pos = Vector2i(4, -5)
		state.prev_player_pos = Vector2i(4, -5)
		state.enemies_spawned_in_round = 0
		_etude4_triggered = false

	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.LICH_TAUNT,
		state.player_pos,
		Vector2i.ZERO,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_TUTORIAL,
		CBLichTaunts.get_special("TUTORIAL_RETRY")
	))
