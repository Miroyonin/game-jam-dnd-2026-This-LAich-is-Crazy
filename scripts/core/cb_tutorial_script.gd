class_name CBTutorialScript
extends RefCounted

## Wall-less theatrical tutorial: the island grows out of the void across 4 etudes.
## Semantic Lich reactions are relayed through TurnEvent.extra["tutorial_outcome"].

const CRUMBLE_PREVIOUS_SECTIONS: bool = true

const TUTORIAL_OUTCOMES: Dictionary = {
	"STAGE1_BUMP_SWAPPED": {
		"text": "Мешает? Поправлю.",
		"text_en": "In the way? I'll fix it.",
		"emotion": "happy",
		"voice_tone": CBTypes.VoiceTone.MOCKING,
		"pose": "ACTION_GESTURE",
	},
	"STAGE1_SEAL_BROKEN": {
		"text": "Сорвал мою печать?! Хитёр.",
		"text_en": "Broke my seal?! Clever.",
		"emotion": "curious",
		"voice_tone": CBTypes.VoiceTone.ANNOYED,
		"pose": "APPLAUSE_SHRUG",
	},
	"STAGE1_CAUTIOUS_SWAP": {
		"text": "Осторожничаешь? Путь открыт.",
		"text_en": "Playing it safe? The path is open.",
		"emotion": "idle",
		"voice_tone": CBTypes.VoiceTone.MOCKING,
		"pose": "NONE",
	},
	"STAGE2_PUSH_TELEGRAPH": {
		"text": "Берегись линии!",
		"text_en": "Watch the line!",
		"emotion": "happy",
		"voice_tone": CBTypes.VoiceTone.DRAMATIC,
		"pose": "NONE",
	},
	"STAGE2_DODGED_CLEAN": {
		"text": "Шустрый. Проверим на деле.",
		"text_en": "Quick. Let's put it to the test.",
		"emotion": "happy",
		"voice_tone": CBTypes.VoiceTone.MOCKING,
		"pose": "APPLAUSE_SHRUG",
	},
	"STAGE2_HIT_BY_LOG": {
		"text": "Прямо лбом? В сторону шагай.",
		"text_en": "Headfirst? Step to the side.",
		"emotion": "happy",
		"voice_tone": CBTypes.VoiceTone.MOCKING,
		"pose": "NONE",
	},
	"STAGE3_SUMMON_TELEGRAPH": {
		"text": "А теперь проверь кулаки.",
		"text_en": "Now test your fists.",
		"emotion": "idle",
		"voice_tone": CBTypes.VoiceTone.DRAMATIC,
		"pose": "NONE",
	},
	"STAGE3_DODGED_ENEMY": {
		"text": "Чистый шаг. Добивай.",
		"text_en": "Clean step. Finish it.",
		"emotion": "happy",
		"voice_tone": CBTypes.VoiceTone.MOCKING,
		"pose": "NONE",
	},
	"STAGE3_PLAYER_HIT": {
		"text": "Бьёт в красное. Не зевай.",
		"text_en": "It strikes the red tile. Stay sharp.",
		"emotion": "idle",
		"voice_tone": CBTypes.VoiceTone.MOCKING,
		"pose": "NONE",
	},
	"STAGE3_ENEMY_KILLED": {
		"text": "Годится. Шагай в Лес.",
		"text_en": "Good enough. Step into the Forest.",
		"emotion": "happy",
		"voice_tone": CBTypes.VoiceTone.DRAMATIC,
		"pose": "SWEEP_CLEAN",
	},
	"STAGE3_SUMMON_BROKEN": {
		"text": "Даже призвать не дал? Ладно, иди.",
		"text_en": "Didn't even let me summon? Fine, go.",
		"emotion": "curious",
		"voice_tone": CBTypes.VoiceTone.ANNOYED,
		"pose": "APPLAUSE_SHRUG",
	},
	"TUTORIAL_RETRY": {
		"text": "Не торопись. Ещё раз.",
		"text_en": "Take your time. Again.",
		"emotion": "curious",
		"voice_tone": CBTypes.VoiceTone.MOCKING,
		"pose": "NONE",
	},
}

var _stage1_bumped_tree: bool = false
var _stage1_opened_turn: int = -1
var _stage1_crumbled: bool = false
var _stage2_push_queued: bool = false
var _stage2_push_executed: bool = false
var _stage2_crumbled: bool = false
var _stage3_summon_queued: bool = false
var _stage3_dodged_emitted: bool = false
var _stage3_hit_emitted: bool = false
var _portal_opened: bool = false


func setup_tutorial(state: CBWorldState) -> void:
	state.clear_for_new_board()
	state.stage = CBTypes.Stage.TUTORIAL
	state.tutorial_etude = 0
	state.player_hp = state.player_max_hp
	state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.FLOOR))
	state.player_pos = Vector2i(0, 0)
	state.prev_player_pos = Vector2i(0, 0)
	state.has_active_goal = false
	state.pending_lich_move = null
	state.enemies.clear()
	state.recompute_bounds()

	_stage1_bumped_tree = false
	_stage1_opened_turn = -1
	_stage1_crumbled = false
	_stage2_push_queued = false
	_stage2_push_executed = false
	_stage2_crumbled = false
	_stage3_summon_queued = false
	_stage3_dodged_emitted = false
	_stage3_hit_emitted = false
	_portal_opened = false


func reveal_stage_1(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state.tutorial_etude != 0:
		return

	# Narrow passage: Layer 1 (1 wide, TREE) -> Layer 2 (2 wide) -> Layer 3 (1 wide)
	state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.FLOOR))
	state.set_tile(Vector2i(2, -1), int(CBTypes.TileType.FLOOR))
	state.set_tile(Vector2i(3, 0), int(CBTypes.TileType.FLOOR))
	state.recompute_bounds()

	var grown_cells: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(2, 0),
		Vector2i(2, -1),
		Vector2i(3, 0),
	]
	_emit_tiles_grown(events, Vector2i(0, 0), grown_cells)

	var preview: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, -1)]
	var swap_move := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_TUTORIAL,
		Vector2i(1, 0),
		Vector2i(2, -1),
		Vector2i.ZERO,
		preview
	)
	swap_move.countdown = 1
	state.pending_lich_move = swap_move

	state.tutorial_etude = 1
	state.active_goal_pos = Vector2i(3, 0)
	state.has_active_goal = true


func on_lich_move_executed(
	state: CBWorldState,
	executed: CBTypes.PendingLichMove,
	_events: Array[CBTypes.TurnEvent]
) -> void:
	if (
		state.tutorial_etude == 2
		and executed != null
		and executed.move == CBTypes.LichMove.PUSH_TREE
	):
		_stage2_push_executed = true


func on_turn_events(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state.tutorial_etude == 0:
		reveal_stage_1(state, events)
		return

	if state.tutorial_etude == 1:
		_handle_stage_1_turn(state, events)
	elif state.tutorial_etude == 2:
		_handle_stage_2_turn(state, events)
	elif state.tutorial_etude == 3:
		_handle_stage_3_turn(state, events)


func evaluate_lich(state: CBWorldState) -> CBTypes.PendingLichMove:
	if state.pending_lich_move != null:
		return null

	if (
		(state.tutorial_etude == 1 or state.tutorial_etude == 2)
		and not _stage1_crumbled
		and state.player_pos.x < 4
	):
		# Wait 1 turn after opening Layer 1 before placing the plug telegraph on Layer 3 (3,0)
		if _stage1_opened_turn >= 0 and state.turn_index <= _stage1_opened_turn:
			return null
		var layer3_tile: int = state.get_tile(Vector2i(3, 0))
		var side_tile: int = state.get_tile(Vector2i(2, -1))
		if layer3_tile == int(CBTypes.TileType.FLOOR) and side_tile == int(CBTypes.TileType.TREE):
			var plug_preview: Array[Vector2i] = [Vector2i(2, -1), Vector2i(3, 0)]
			var plug_move := CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.CauseId.CAUSE_TUTORIAL,
				Vector2i(2, -1),
				Vector2i(3, 0),
				Vector2i.ZERO,
				plug_preview
			)
			plug_move.countdown = 2
			return plug_move
		elif layer3_tile == int(CBTypes.TileType.TREE) and side_tile == int(CBTypes.TileType.FLOOR):
			var open_preview: Array[Vector2i] = [Vector2i(3, 0), Vector2i(2, -1)]
			var open_move := CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.CauseId.CAUSE_TUTORIAL,
				Vector2i(3, 0),
				Vector2i(2, -1),
				Vector2i.ZERO,
				open_preview
			)
			open_move.countdown = 1
			return open_move

	if state.tutorial_etude == 2 and state.player_pos.x == 5 and not _stage2_push_queued:
		_stage2_push_queued = true
		var preview: Array[Vector2i] = [Vector2i(5, -1), Vector2i(5, 0), Vector2i(5, 1)]
		var push_move := CBTypes.PendingLichMove.new(
			CBTypes.LichMove.PUSH_TREE,
			CBTypes.CauseId.CAUSE_TUTORIAL,
			Vector2i(5, -2),
			Vector2i(5, 1),
			Vector2i(0, 1),
			preview,
			true
		)
		push_move.countdown = 1
		push_move.params = {"max_slide": 4}
		return push_move

	if state.tutorial_etude == 3 and state.player_pos.x >= 6 and not _stage3_summon_queued:
		_stage3_summon_queued = true
		var spawn_pos := Vector2i(9, 0)
		if state.player_pos.x >= 8:
			spawn_pos = Vector2i(10, 0)
		var summon_preview: Array[Vector2i] = [spawn_pos]
		var summon_move := CBTypes.PendingLichMove.new(
			CBTypes.LichMove.SUMMON_RARE_ENEMY,
			CBTypes.CauseId.CAUSE_TUTORIAL,
			spawn_pos,
			spawn_pos,
			Vector2i.ZERO,
			summon_preview
		)
		summon_move.countdown = 1
		return summon_move

	return null


func get_taunt_for_telegraph(state: CBWorldState, move: CBTypes.PendingLichMove) -> String:
	if move.move == CBTypes.LichMove.PUSH_TREE and state.tutorial_etude == 2:
		return _outcome_text("STAGE2_PUSH_TELEGRAPH")
	if move.move == CBTypes.LichMove.SUMMON_RARE_ENEMY and state.tutorial_etude == 3:
		return _outcome_text("STAGE3_SUMMON_TELEGRAPH")
	return ""


func get_telegraph_outcome_extra(state: CBWorldState, move: CBTypes.PendingLichMove) -> Dictionary:
	if move.move == CBTypes.LichMove.PUSH_TREE and state.tutorial_etude == 2:
		return _outcome_extra("STAGE2_PUSH_TELEGRAPH")
	if move.move == CBTypes.LichMove.SUMMON_RARE_ENEMY and state.tutorial_etude == 3:
		return _outcome_extra("STAGE3_SUMMON_TELEGRAPH")
	return {}


func reset_current_etude_on_death(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent]
) -> void:
	state.player_hp = state.player_max_hp
	state.pending_lich_move = null
	state.enemies.clear()

	if state.tutorial_etude == 2:
		state.set_tile(Vector2i(5, -2), int(CBTypes.TileType.TREE))
		state.player_pos = Vector2i(4, 0)
		state.prev_player_pos = Vector2i(4, 0)
		_stage2_push_queued = false
		_stage2_push_executed = false
	elif state.tutorial_etude == 3:
		state.player_pos = Vector2i(7, 0)
		state.prev_player_pos = Vector2i(7, 0)
		_stage3_summon_queued = false

	_emit_outcome(events, "TUTORIAL_RETRY", state.player_pos)


func _handle_stage_1_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	var swap_executed: bool = false
	var swap_blocked: bool = false
	for ev: CBTypes.TurnEvent in events:
		if ev.type == CBTypes.EventType.PLAYER_BUMPED_TREE:
			_stage1_bumped_tree = true
		elif ev.type == CBTypes.EventType.SWAP_EXECUTED:
			swap_executed = true
		elif ev.type == CBTypes.EventType.SWAP_BLOCKED:
			swap_blocked = true

	if swap_executed:
		_stage1_opened_turn = state.turn_index
		var outcome: String = (
			"STAGE1_BUMP_SWAPPED" if _stage1_bumped_tree else "STAGE1_CAUTIOUS_SWAP"
		)
		_emit_outcome(events, outcome, state.player_pos)
		_reveal_stage_2(state, events)
	elif swap_blocked:
		_emit_outcome(events, "STAGE1_SEAL_BROKEN", state.player_pos)


func _handle_stage_2_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if (
		state.player_pos.x >= 4
		and not _stage1_crumbled
	):
		if CRUMBLE_PREVIOUS_SECTIONS:
			_crumble_cells(state, events, 3)
		_stage1_crumbled = true
		if (
			state.pending_lich_move != null
			and state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS
		):
			state.pending_lich_move = null

	if _stage2_push_executed and state.player_hp > 0:
		var took_damage: bool = false
		for ev: CBTypes.TurnEvent in events:
			if ev.type == CBTypes.EventType.PLAYER_DAMAGED:
				took_damage = true
				break
		var outcome: String = "STAGE2_HIT_BY_LOG" if took_damage else "STAGE2_DODGED_CLEAN"
		_emit_outcome(events, outcome, state.player_pos)
		_reveal_stage_3(state, events)
		_stage2_push_executed = false


func _handle_stage_3_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if (
		state.player_pos.x >= 7
		and not _stage2_crumbled
		and CRUMBLE_PREVIOUS_SECTIONS
	):
		_crumble_cells(state, events, 6)
		_stage2_crumbled = true

	var took_damage: bool = false
	var made_close_call: bool = false
	var enemy_resolved: bool = false
	var summon_blocked: bool = false
	for ev: CBTypes.TurnEvent in events:
		match ev.type:
			CBTypes.EventType.PLAYER_DAMAGED:
				took_damage = true
			CBTypes.EventType.CLOSE_CALL:
				made_close_call = true
			CBTypes.EventType.ENEMY_KILLED, CBTypes.EventType.ENEMY_FELL_ABYSS:
				enemy_resolved = true
			CBTypes.EventType.SUMMON_BLOCKED:
				summon_blocked = true

	if took_damage and not _stage3_hit_emitted:
		_stage3_hit_emitted = true
		_emit_outcome(events, "STAGE3_PLAYER_HIT", state.player_pos)

	if made_close_call and not _stage3_dodged_emitted:
		_stage3_dodged_emitted = true
		_emit_outcome(events, "STAGE3_DODGED_ENEMY", state.player_pos)

	if _portal_opened:
		return

	if summon_blocked:
		_open_portal(state, events, "STAGE3_SUMMON_BROKEN")
	elif enemy_resolved and state.enemies.is_empty():
		_open_portal(state, events, "STAGE3_ENEMY_KILLED")


func _reveal_stage_2(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state.tutorial_etude >= 2:
		return

	var floor_cells: Array[Vector2i] = []
	for x: int in range(4, 7):
		for y: int in range(-1, 2):
			floor_cells.append(Vector2i(x, y))

	var grown_cells: Array[Vector2i] = []
	for c: Vector2i in floor_cells:
		if not state.grid.has(c):
			grown_cells.append(c)
		state.set_tile(c, int(CBTypes.TileType.FLOOR))

	var tree_cell := Vector2i(5, -2)
	if not state.grid.has(tree_cell):
		grown_cells.append(tree_cell)
	state.set_tile(tree_cell, int(CBTypes.TileType.TREE))

	state.recompute_bounds()
	_emit_tiles_grown(events, Vector2i(3, 0), grown_cells)

	state.tutorial_etude = 2
	state.active_goal_pos = Vector2i(6, 0)
	state.has_active_goal = true
	_stage2_push_queued = false
	_stage2_push_executed = false
	_stage2_crumbled = false


func _reveal_stage_3(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if state.tutorial_etude >= 3:
		return

	var floor_cells: Array[Vector2i] = [Vector2i(7, 0)]
	for x: int in range(8, 11):
		for y: int in range(-1, 2):
			floor_cells.append(Vector2i(x, y))

	var grown_cells: Array[Vector2i] = []
	for c: Vector2i in floor_cells:
		if not state.grid.has(c):
			grown_cells.append(c)
		state.set_tile(c, int(CBTypes.TileType.FLOOR))

	state.recompute_bounds()
	_emit_tiles_grown(events, Vector2i(6, 0), grown_cells)

	state.tutorial_etude = 3
	state.active_goal_pos = Vector2i(9, 0)
	state.has_active_goal = true
	_stage2_crumbled = false
	_stage3_summon_queued = false
	_stage3_dodged_emitted = false
	_stage3_hit_emitted = false
	_portal_opened = false


func _open_portal(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent],
	outcome: String
) -> void:
	if _portal_opened:
		return
	_portal_opened = true

	var portal_pos := Vector2i(11, 0)
	state.set_tile(portal_pos, int(CBTypes.TileType.NEXT_ROUND_PORTAL))
	state.recompute_bounds()

	var grown_cells: Array[Vector2i] = [portal_pos]
	_emit_tiles_grown(events, portal_pos, grown_cells)

	var extra: Dictionary = _outcome_extra(outcome)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.PORTAL_OPENED,
		portal_pos,
		portal_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_TUTORIAL,
		_outcome_text(outcome),
		extra
	))

	state.active_goal_pos = portal_pos
	state.active_goal_tile_type = CBTypes.TileType.NEXT_ROUND_PORTAL
	state.has_active_goal = true


func _crumble_cells(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent],
	max_x: int
) -> void:
	var cells: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var p: Vector2i = key as Vector2i
		if p.x <= max_x:
			cells.append(p)
	if cells.is_empty():
		return

	for p: Vector2i in cells:
		state.grid.erase(p)
	state.recompute_bounds()

	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.TILES_CRUMBLED,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_TUTORIAL,
		"",
		{"cells": cells}
	))


func _emit_tiles_grown(
	events: Array[CBTypes.TurnEvent],
	pos: Vector2i,
	cells: Array[Vector2i]
) -> void:
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.TILES_GROWN,
		pos,
		pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_TUTORIAL,
		"",
		{"cells": cells, "theatrical": true}
	))


func _emit_outcome(
	events: Array[CBTypes.TurnEvent],
	outcome: String,
	pos: Vector2i
) -> void:
	var extra: Dictionary = _outcome_extra(outcome)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.LICH_TAUNT,
		pos,
		Vector2i.ZERO,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_TUTORIAL,
		_outcome_text(outcome),
		extra
	))


static func _outcome_text(outcome: String) -> String:
	var data: Dictionary = TUTORIAL_OUTCOMES.get(outcome, {})
	if CBLocale.is_en():
		var en_txt: String = String(data.get("text_en", ""))
		if not en_txt.is_empty():
			return en_txt
	return String(data.get("text", ""))


func _outcome_extra(outcome: String) -> Dictionary:
	var data: Dictionary = TUTORIAL_OUTCOMES.get(outcome, {})
	return {
		"tutorial_outcome": outcome,
		"emotion": String(data.get("emotion", "idle")),
		"voice_tone": int(data.get("voice_tone", int(CBTypes.VoiceTone.MOCKING))),
		"pose": String(data.get("pose", "NONE")),
	}
