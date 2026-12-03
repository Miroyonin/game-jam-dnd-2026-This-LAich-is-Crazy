extends SceneTree

## Headless verification runner checking all v1.2 invariants (Move-Only, anti-cheese trapped, scalable sliding arena N, falling trees & enemies).

var _failures: Array[String] = []
var _sweep_instance: CBMasterController = null
var _sweep_started: bool = false
var _sweep_elapsed: float = 0.0
var _sweep_orphans_base: int = 0
var _finished: bool = false


func _initialize() -> void:
	_test_static_isolation_and_anti_bloat()
	_test_tutorial_move_only_flow()
	_test_skip_tutorial_portal()
	_test_anti_cheese_trapped_rules()
	_test_sliding_arena_scaling_beacons_and_intermission()
	_test_falling_tree_and_enemy_abyss_signal()
	_test_enemy_steps_into_push_tree()
	_test_telegraph_two_channel_semiotics()
	_test_castle_shift_row_and_edge_rules()
	_test_castle_spike_trap_counterplay_and_bait()
	_test_castle_charger_enemy_and_cliff_bait()
	_test_lunge_on_miss_combat_parity()
	_test_1000_turn_sliding_stress()
	_test_500_turn_castle_stress()
	_test_dungeon_tear_arena_and_pits()
	_test_dungeon_jagged_tear_bridges_and_compress()
	_test_dungeon_complex_blast_trap_and_chain()
	_test_enemy_obstacle_destruction_and_dungeon_archetypes()
	_test_500_turn_dungeon_stress()
	_test_shift_resilience_on_window_shift()
	_test_cunning_shift_variations_and_5_row_wave()
	_test_variable_width_tear_partial_compress_and_ability_api()
	_test_lich_mind_embedding_stress_and_no_spam()
	_test_act1_forest_wall_composite_and_act2_split_gambits()
	_test_act3_guard_room_and_abyss_cascade_restore()
	_test_window_crumble_after_lich_execution()
	_test_composite_partial_and_abort_cooldown()
	_test_input_gateway_guard()
	_test_sfx_player_assets()
	_test_scene_hud_lich_and_orphans()
	_begin_live_sweep_test()

	if _sweep_instance == null:
		_finish_and_quit()


func _process(delta: float) -> bool:
	if _finished or _sweep_instance == null:
		return true

	if not _sweep_started:
		_sweep_started = true
		_sweep_orphans_base = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_sweep_instance.sequencer.debug_skip_tutorial()
		_sweep_instance._rebuild_all(false)
		var arena_v: CBArenaView3D = _sweep_instance.get_node_or_null("ArenaView") as CBArenaView3D
		if arena_v != null:
			arena_v.play_sweep_animation(0.45)
		return false

	_sweep_elapsed += delta
	if _sweep_elapsed < 0.45:
		return false

	var arena_check: CBArenaView3D = _sweep_instance.get_node_or_null("ArenaView") as CBArenaView3D
	if arena_check != null:
		var tiles_root: Node3D = arena_check.get_node_or_null("TilesRoot") as Node3D
		var unfallen: int = 0
		var tile_count: int = 0
		if tiles_root != null:
			for ch: Node in tiles_root.get_children():
				if ch is Node3D:
					tile_count += 1
					var n3d: Node3D = ch as Node3D
					if n3d.position.y > -20.0 or n3d.scale.x > 0.10:
						unfallen += 1
		_assert(tile_count > 0 and unfallen == 0, "All near and far tiles (%d) in sweep must finish falling within 0.45s, stuck=%d" % [tile_count, unfallen])

	get_root().remove_child(_sweep_instance)
	_sweep_instance.free()
	_sweep_instance = null

	var orphans_after_sweep: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_sweep == _sweep_orphans_base, "Expected 0 leaked orphan nodes after sweep, delta=%d" % (orphans_after_sweep - _sweep_orphans_base))
	_finish_and_quit()
	return true


func _finish_and_quit() -> void:
	if _finished:
		return
	_finished = true
	if _failures.is_empty():
		print("=== CB VERIFICATION: 100% PASSED ===")
		quit(0)
	else:
		for msg: String in _failures:
			push_error("CB_VERIFY_FAIL: " + msg)
		print("=== CB VERIFICATION FAILED (%d issues) ===" % _failures.size())
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		print("FAIL: ", msg)


func _has_event(events: Array[CBTypes.TurnEvent], ev_type: CBTypes.EventType) -> bool:
	for ev: CBTypes.TurnEvent in events:
		if ev.type == ev_type:
			return true
	return false


func _collect_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return out
	da.list_dir_begin()
	var entry: String = da.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full: String = dir_path.path_join(entry)
			if da.current_is_dir():
				out.append_array(_collect_gd_files(full))
			elif entry.ends_with(".gd"):
				out.append(full)
		entry = da.get_next()
	da.list_dir_end()
	return out


func _test_static_isolation_and_anti_bloat() -> void:
	var files: Array[String] = _collect_gd_files("res://contract_branch")
	_assert(files.size() >= 19, "Expected at least 19 .gd files in contract_branch, got %d" % files.size())

	var forbidden: Array[String] = [
		"drag_" + "modifier",
		"stic" + "ky",
		"sli" + "ck",
		"drama_" + "budget",
		"LichRoom" + "3D",
		"Area" + "3D",
		"steps_" + "remaining",
		"steps_per_" + "round",
		"bumps_in_" + "row",
		"CharacterBody" + "3D",
		"RigidBody" + "3D",
		"StaticBody" + "3D",
		"change_scene_" + "to_file",
		"lich_board_" + "25d",
	]

	var node_regex := RegEx.new()
	node_regex.compile("\\b(Node|Node3D|Node2D|SceneTree|CanvasLayer|Control)\\b")

	for path: String in files:
		var fa: FileAccess = FileAccess.open(path, FileAccess.READ)
		_assert(fa != null, "Cannot read file: " + path)
		if fa == null:
			continue
		var txt: String = fa.get_as_text()
		for bad: String in forbidden:
			_assert(txt.find(bad) == -1, "Forbidden token '%s' found in %s" % [bad, path])

		if path.find("/scripts/core/") != -1:
			var m: RegExMatch = node_regex.search(txt)
			_assert(m == null, "Core script %s references UI/Scene class '%s'" % [path, m.get_string() if m != null else ""])


func _test_tutorial_move_only_flow() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 42)
	_assert(seq.state.stage == CBTypes.Stage.TUTORIAL, "Tutorial must start first in ON_GAME")
	_assert(seq.state.tutorial_etude == 1, "Tutorial must start at etude 1")

	# Wall bump must NOT tick turn_index
	var wall_res: Dictionary = seq.step_direction(Vector2i(0, -1))
	_assert(_has_event(wall_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.PLAYER_BUMPED_WALL), "Expected PLAYER_BUMPED_WALL")
	_assert(seq.state.turn_index == 0, "Wall bump must not increment turn_index")

	# Etude 1: 3 steps right to (3,0)
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))
	var e1_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(e1_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.BEACON_CLAIMED), "Etude 1 must claim beacon")
	_assert(seq.state.tutorial_etude == 2, "Should advance to etude 2")

	# Etude 2 (v1.2.1): bumping the highlighted SWAP_BLOCKS target tree executes SWAP_BLOCKS directly
	seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.pending_lich_move != null and seq.state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS, "Etude 2 must telegraph SWAP_BLOCKS")
	var turn_before_swap_bump: int = seq.state.turn_index
	var bump_res: Dictionary = seq.step_direction(Vector2i(0, -1))
	var bump_events: Array[CBTypes.TurnEvent] = bump_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(bump_events, CBTypes.EventType.PLAYER_BUMPED_TREE), "Expected PLAYER_BUMPED_TREE on swap target bump")
	_assert(_has_event(bump_events, CBTypes.EventType.SWAP_EXECUTED), "Bumping active SWAP_BLOCKS tree must tick & execute SWAP_BLOCKS")
	_assert(seq.state.turn_index == turn_before_swap_bump + 1, "Bumping active SWAP_BLOCKS target tree must increment turn_index")
	_assert(seq.state.get_tile(Vector2i(3, -2)) == int(CBTypes.TileType.FLOOR), "Tree at (3,-2) should be swapped away")

	seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.player_pos == Vector2i(3, -2), "Player must advance onto cleared (3,-2)")
	_assert(
		seq.state.pending_lich_move != null
		and seq.state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS
		and seq.state.pending_lich_move.target_b == Vector2i(3, -3),
		"Etude 2 must telegraph closing swap onto (3,-3) to teach spell cancel"
	)

	# Retreat instead of stepping onto (3,-3) triggers closing swap -> reopen loop
	var retreat_res: Dictionary = seq.step_direction(Vector2i(0, 1))
	_assert(_has_event(retreat_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.SWAP_EXECUTED), "Retreating must let closing SWAP_BLOCKS execute")
	_assert(seq.state.get_tile(Vector2i(3, -3)) == int(CBTypes.TileType.TREE), "Closing swap must place TREE at (3,-3)")
	seq.step_direction(Vector2i(0, -1))
	_assert(
		seq.state.pending_lich_move != null
		and seq.state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS
		and seq.state.pending_lich_move.target_a == Vector2i(3, -3)
		and seq.state.pending_lich_move.target_b == Vector2i(4, -2),
		"Returning to (3,-2) must re-telegraph SWAP_BLOCKS (3,-3)<->(4,-2)"
	)
	var reopen_res: Dictionary = seq.step_direction(Vector2i(0, -1))
	_assert(_has_event(reopen_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.SWAP_EXECUTED), "Bumping (3,-3) must reopen path")
	_assert(seq.state.get_tile(Vector2i(3, -3)) == int(CBTypes.TileType.FLOOR), "Reopened (3,-3) must be FLOOR")
	_assert(
		seq.state.pending_lich_move != null
		and seq.state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS
		and seq.state.pending_lich_move.target_b == Vector2i(3, -3),
		"Lich must re-telegraph closing swap onto (3,-3) until player steps onto it"
	)

	# Step onto (3,-3) cancels the swap spell and advances to Etude 3
	var cancel_res: Dictionary = seq.step_direction(Vector2i(0, -1))
	var cancel_events: Array[CBTypes.TurnEvent] = cancel_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(cancel_events, CBTypes.EventType.SWAP_BLOCKED), "Stepping onto swap circle (3,-3) must emit SWAP_BLOCKED")
	_assert(seq.state.get_tile(Vector2i(3, -3)) == int(CBTypes.TileType.FLOOR), "Blocked swap must leave (3,-3) open")
	_assert(seq.state.tutorial_etude == 3, "Should advance to etude 3 at (3,-3)")

	# Etude 3: step onto (3,-4), trigger PUSH_TREE, dodge left for CLOSE_CALL
	seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.pending_lich_move != null and seq.state.pending_lich_move.move == CBTypes.LichMove.PUSH_TREE, "Etude 3 must telegraph PUSH_TREE")
	var dodge_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var dodge_events: Array[CBTypes.TurnEvent] = dodge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(dodge_events, CBTypes.EventType.TREE_PUSHED), "Etude 3 must push tree")
	_assert(_has_event(dodge_events, CBTypes.EventType.CLOSE_CALL), "Etude 3 dodge must emit CLOSE_CALL")
	_assert(seq.state.tutorial_etude == 4, "Should advance to etude 4")

	# Etude 4: enter doorway (5,-5), summon at (8,-5), approach (7,-5) -> see ENEMY_TELEGRAPHED -> dodge Lunge-on-Miss -> kill with 0 dmg
	seq.step_direction(Vector2i(0, -1))
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))
	_assert(seq.state.player_pos == Vector2i(5, -5), "Player should be at (5,-5)")
	_assert(seq.state.pending_lich_move != null and seq.state.pending_lich_move.move == CBTypes.LichMove.SUMMON_RARE_ENEMY, "Etude 4 must place summon rune")
	_assert(seq.state.pending_lich_move.target_a == Vector2i(8, -5), "Etude 4 summon must target (8,-5)")

	var spawn_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(spawn_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_SUMMONED), "Enemy must summon at (8,-5)")
	_assert(seq.state.enemies.size() == 1 and seq.state.enemies[0].pos == Vector2i(8, -5) and not seq.state.enemies[0].just_spawned, "Summoned enemy at (8,-5) must be active next turn")

	var approach_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(approach_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_TELEGRAPHED), "Even-parity approach (7,-5) must trigger RED enemy attack telegraph")
	_assert(seq.state.enemies[0].has_telegraph and seq.state.enemies[0].telegraph_target == Vector2i(7, -5), "Enemy must telegraph (7,-5)")

	var etude4_dodge: Dictionary = seq.step_direction(Vector2i(0, -1))
	var e4_dodge_evs: Array[CBTypes.TurnEvent] = etude4_dodge["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(e4_dodge_evs, CBTypes.EventType.CLOSE_CALL), "Dodging Etude 4 telegraph must trigger Lunge-on-Miss CLOSE_CALL")
	_assert(seq.state.enemies[0].pos == Vector2i(7, -5), "Enemy must lunge into (7,-5)")

	var hit_res: Dictionary = seq.step_direction(Vector2i(0, 1))
	_assert(_has_event(hit_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_HIT), "Counter-strike 1 must hit enemy")
	var kill_res: Dictionary = seq.step_direction(Vector2i(0, 1))
	var kill_events: Array[CBTypes.TurnEvent] = kill_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(kill_events, CBTypes.EventType.ENEMY_KILLED), "Second hit must kill tutorial enemy")
	_assert(_has_event(kill_events, CBTypes.EventType.PORTAL_OPENED), "Killing enemy must open portal at (9,-5)")
	_assert(seq.state.player_hp == seq.state.player_max_hp, "Tutorial Etude 4 dodge + counter must take 0 damage")

	seq.step_direction(Vector2i(1, 0))
	var portal_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(String(portal_res["transition"]) == "NEXT_ROUND", "Stepping onto tutorial exit (9,-5) must trigger NEXT_ROUND")
	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 1, "Must enter Forest Round 1")


func _test_skip_tutorial_portal() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 77)
	var warn_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	_assert(_has_event(warn_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.LICH_TAUNT), "SKIP_WARNING must emit taunt")
	var skip_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	_assert(String(skip_res["transition"]) == "SKIP_TUTORIAL", "SKIP_PORTAL must trigger SKIP_TUTORIAL")
	seq.apply_transition("SKIP_TUTORIAL")
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 1, "Skip must start Round 1 Forest")
	_assert(seq.state.beacons_claimed == 0 and seq.state.has_active_goal, "Forest must start with distant Beacon 1")


func _test_anti_cheese_trapped_rules() -> void:
	var pacing := CBPacingProfile.create_on_game()

	# 1. U-shaped 3-tree pocket with open 1 exit toward goal must NOT be trapped
	var pocket := CBWorldState.new()
	pocket.stage = CBTypes.Stage.ON_GAME
	pocket.window_radius = 3
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			pocket.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	pocket.player_pos = Vector2i(0, 0)
	pocket.set_tile(Vector2i(0, -1), int(CBTypes.TileType.TREE))
	pocket.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.TREE))
	pocket.set_tile(Vector2i(0, 1), int(CBTypes.TileType.TREE))
	pocket.active_goal_pos = Vector2i(6, 0)
	pocket.has_active_goal = true
	pocket.lich_cooldown = 2

	var d_pocket: Dictionary = CBForestBuilder.bfs_distances(pocket.grid, pocket.player_pos)
	_assert(not CBLichCausality.is_strictly_trapped(pocket, pacing, d_pocket), "U-shaped 3-tree pocket must NOT count as trapped")
	_assert(CBLichCausality.evaluate(pocket, pacing) == null, "Lich must NOT rescue U-shaped pocket during cooldown")

	# 2. Bumping tree 5 times must NOT advance turn or summon rescue
	var seq := CBGameSequencer.new()
	seq.start_new_game(pacing, 303)
	seq.debug_skip_tutorial()
	seq.state.grid[Vector2i(1, 0)] = int(CBTypes.TileType.TREE)
	seq.state.player_pos = Vector2i(0, 0)
	var t0: int = seq.state.turn_index
	for _k: int in range(5):
		var br: Dictionary = seq.step_direction(Vector2i(1, 0))
		_assert(_has_event(br["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.PLAYER_BUMPED_TREE), "Bumping tree emits PLAYER_BUMPED_TREE")
	_assert(seq.state.turn_index == t0, "Repeated tree bumps must not advance turn_index")
	_assert(seq.state.pending_lich_move == null, "Tree bump cheese must never trigger rescue")

	# 3. Single exit blocked by telegraphing HP>=2 enemy DOES count as trapped outside cooldown
	var enemy_trap: CBTypes.EnemyState = pocket.add_enemy(Vector2i(1, 0), 2, false)
	enemy_trap.has_telegraph = true
	enemy_trap.telegraph_target = pocket.player_pos
	var mv_trap: CBTypes.PendingLichMove = CBLichCausality.evaluate(pocket, pacing)
	_assert(mv_trap != null and mv_trap.cause_id == CBTypes.CauseId.CAUSE_TRAPPED, "Enemy-locked 1-exit pocket must fire CAUSE_TRAPPED outside cooldown")

	# 4. Completely walled off from distant frontier also fires CAUSE_TRAPPED outside cooldown
	pocket.enemies.clear()
	pocket.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	var mv_wall_trap: CBTypes.PendingLichMove = CBLichCausality.evaluate(pocket, pacing)
	_assert(mv_wall_trap != null and mv_wall_trap.cause_id == CBTypes.CauseId.CAUSE_TRAPPED, "0-exit trap must fire CAUSE_TRAPPED outside cooldown")

	# 5. Bumping an UNRELATED tree while SWAP_BLOCKS targets another cell must still NOT tick world
	seq.state.set_tile(Vector2i(0, -1), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(0, 1), int(CBTypes.TileType.FLOOR))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL,
		Vector2i(-2, 0),
		Vector2i(-1, 0)
	)
	var t_unrelated: int = seq.state.turn_index
	seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.turn_index == t_unrelated, "Bumping unrelated tree outside active SWAP_BLOCKS target must NOT tick turn_index")

	# 6. Emergency 0-exit softlock: bumping tree DOES tick and triggers CAUSE_TRAPPED
	seq.state.pending_lich_move = null
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 2
	for d4: Vector2i in CBTypes.DIRS:
		seq.state.set_tile(seq.state.player_pos + d4, int(CBTypes.TileType.TREE))
	var t_box: int = seq.state.turn_index
	var box_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(box_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.PLAYER_BUMPED_TREE), "0-exit bump emits PLAYER_BUMPED_TREE")
	_assert(seq.state.turn_index == t_box + 1, "0-exit softlock bump must tick turn_index")
	_assert(seq.state.pending_lich_move != null and seq.state.pending_lich_move.cause_id == CBTypes.CauseId.CAUSE_TRAPPED, "0-exit softlock bump must plan CAUSE_TRAPPED")


func _test_sliding_arena_scaling_beacons_and_intermission() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 101)
	seq.debug_skip_tutorial()

	# Round 1: N = 3 organic spherical window (corners carved, < 49 tiles), zero WALL tiles, distant goal outside grid
	_assert(seq.state.window_radius == 3, "Round 1 must have window_radius == 3")
	var r1_size: int = seq.state.grid.size()
	_assert(r1_size >= 24 and r1_size < 49, "Round 1 organic window must be rounded (<49, >=24 tiles), got %d" % r1_size)
	for cx_sign: int in [-1, 1]:
		for cy_sign: int in [-1, 1]:
			_assert(not seq.state.grid.has(Vector2i(cx_sign * 3, cy_sign * 3)), "Round 1 square corner must be carved")
	for key: Variant in seq.state.grid.keys():
		_assert(int(seq.state.grid[key]) != int(CBTypes.TileType.WALL), "ON_GAME open arena must have 0 WALL tiles")
	_assert(seq.state.has_active_goal and not seq.state.grid.has(seq.state.active_goal_pos), "Initial Beacon 1 must spawn in void outside grid")

	# Deadzone = 1 check: stepping within +-1 keeps window_center at (0,0)
	var step1_dir := Vector2i(0, 0)
	for d: Vector2i in CBTypes.DIRS:
		if seq.state.is_walkable(seq.state.player_pos + d):
			step1_dir = d
			break
	if step1_dir != Vector2i.ZERO:
		seq.step_direction(step1_dir)
		_assert(seq.state.window_center == Vector2i.ZERO, "Moving within deadzone=1 must keep window_center stationary")

	# Complete 3-act sliding Forest (distant Beacon 1 -> distant Beacon 2 -> distant Portal -> Intermission)
	seq.debug_reset_current_stage()
	var saw_crumble: bool = false
	var saw_grow: bool = false
	var reached_intermission: bool = false
	var visit_counts: Dictionary = {}
	var last_goal: Vector2i = seq.state.active_goal_pos

	for _step_i: int in range(220):
		if seq.state.active_goal_pos != last_goal:
			visit_counts.clear()
			last_goal = seq.state.active_goal_pos
		visit_counts[seq.state.player_pos] = int(visit_counts.get(seq.state.player_pos, 0)) + 1

		var next_cell: Vector2i = _pick_smart_step(seq.state, visit_counts)
		var res: Dictionary = seq.step_direction(next_cell - seq.state.player_pos)
		var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
		if _has_event(evs, CBTypes.EventType.TILES_CRUMBLED):
			saw_crumble = true
		if _has_event(evs, CBTypes.EventType.TILES_GROWN):
			saw_grow = true
		_assert(seq.state.enemies_spawned_in_round <= 1, "Forest round must spawn at most 1 enemy")

		var tr: String = String(res["transition"])
		if tr == "NEXT_ROUND":
			seq.apply_transition("NEXT_ROUND")
			reached_intermission = true
			break
		elif tr == "RESPAWN_ROUND":
			seq.apply_transition("RESPAWN_ROUND")

	_assert(saw_crumble and saw_grow, "Crossing deadzone must emit TILES_CRUMBLED and TILES_GROWN")
	_assert(reached_intermission and seq.state.stage == CBTypes.Stage.INTERMISSION_FIELD, "Must reach INTERMISSION_FIELD after Portal")

	# Enter Round 2 -> window_radius scales to 4 (organic rounded < 81 tiles)
	var portal_path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(seq.state.grid, seq.state.player_pos, Vector2i(0, -2))
	for i: int in range(1, portal_path.size()):
		var rp: Dictionary = seq.step_direction(portal_path[i] - seq.state.player_pos)
		if String(rp["transition"]) == "NEXT_ROUND":
			seq.apply_transition("NEXT_ROUND")
			break
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 2, "Must enter Round 2")
	var r2_size: int = seq.state.grid.size()
	_assert(seq.state.window_radius == 4 and r2_size > r1_size and r2_size < 81, "Round 2 organic window (N=4) must grow beyond R1 and stay < 81, got %d" % r2_size)
	for cx2: int in [-1, 1]:
		for cy2: int in [-1, 1]:
			_assert(not seq.state.grid.has(Vector2i(cx2 * 4, cy2 * 4)), "Round 2 square corner must be carved")

	# Round 3 enters implemented Biome 2 CASTLE + radius 5 (organic rounded < 121 tiles)
	seq.advance_to_next_round()
	_assert(seq.state.round_index == 3 and seq.state.biome == CBTypes.Biome.CASTLE, "Round 3 must enter CASTLE biome")
	var r3_size: int = seq.state.grid.size()
	_assert(seq.state.window_radius == 5 and r3_size > r2_size and r3_size < 121, "Round 3 organic window (N=5) must grow beyond R2 and stay < 121, got %d" % r3_size)
	for cx3: int in [-1, 1]:
		for cy3: int in [-1, 1]:
			_assert(not seq.state.grid.has(Vector2i(cx3 * 5, cy3 * 5)), "Round 3 square corner must be carved")

	# Round 5 enters implemented Biome 3 DUNGEON
	seq.advance_to_next_round()
	seq.advance_to_next_round()
	_assert(seq.state.round_index == 5 and seq.state.biome == CBTypes.Biome.DUNGEON, "Round 5 must enter DUNGEON biome")


func _test_falling_tree_and_enemy_abyss_signal() -> void:
	# 1. TREE_FELL_ABYSS when Lich pushes a tree off the open edge
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 202)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.pending_lich_move = null
	# Clear a path along y=0 and put a tree on the West edge (-3, 0) pushed West (-1, 0)
	for x: int in range(-3, 4):
		seq.state.set_tile(Vector2i(x, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	var trees_before: int = 0
	for k: Variant in seq.state.grid.keys():
		if int(seq.state.grid[k]) == int(CBTypes.TileType.TREE):
			trees_before += 1
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(-2, 0),
		Vector2i(-3, 0),
		Vector2i(-1, 0),
		[Vector2i(-3, 0)],
		true
	)
	var push_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var push_evs: Array[CBTypes.TurnEvent] = push_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(push_evs, CBTypes.EventType.TREE_FELL_ABYSS), "Pushing tree off open edge must emit TREE_FELL_ABYSS")
	_assert(seq.state.get_tile(Vector2i(-2, 0)) == int(CBTypes.TileType.FLOOR), "Origin of fallen tree must become FLOOR")
	var trees_after: int = 0
	for k2: Variant in seq.state.grid.keys():
		if int(seq.state.grid[k2]) == int(CBTypes.TileType.TREE):
			trees_after += 1
	_assert(trees_after == trees_before - 1, "Fallen tree must be removed from board (-1 tree)")

	# 2. ENEMY_FELL_ABYSS event & CBMasterController.enemy_fell_abyss signal (no Lich taunt)
	var packed: PackedScene = ResourceLoader.load("res://contract_branch/contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for enemy_fell_abyss signal test")
	if packed != null:
		var ctrl: CBMasterController = packed.instantiate() as CBMasterController
		get_root().add_child(ctrl)
		ctrl._ready()
		ctrl.sequencer.debug_skip_tutorial()
		ctrl.sequencer.state.lich_cooldown = 2
		ctrl.sequencer.state.pending_lich_move = null
		ctrl.sequencer.state.player_pos = Vector2i(1, 0)
		ctrl.sequencer.state.window_center = Vector2i.ZERO
		ctrl.sequencer.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
		ctrl.sequencer.state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.FLOOR))
		ctrl.sequencer.state.set_tile(Vector2i(-3, 0), int(CBTypes.TileType.FLOOR))
		ctrl.sequencer.state.enemies.clear()
		var tail_enemy: CBTypes.EnemyState = ctrl.sequencer.state.add_enemy(Vector2i(-3, 0), 2, true)
		var captured: Array[int] = []
		ctrl.enemy_fell_abyss.connect(func(eid: int, _gpos: Vector2i) -> void:
			captured.append(eid)
		)
		var lich_before_speech: String = ctrl.get_node("LichPresence").current_speech
		ctrl._on_move_requested(Vector2i(1, 0)) # x=2 > deadzone=1 -> window shifts +2, (-3,0) crumbles!
		_assert(captured.size() == 1 and captured[0] == tail_enemy.id, "CBMasterController must emit enemy_fell_abyss signal when enemy crumbles")
		_assert(ctrl.sequencer.state.enemies.is_empty(), "Crumbled enemy must be removed from enemies array")
		_assert(ctrl.get_node("LichPresence").current_speech == lich_before_speech, "Lich must NOT speak a reaction on enemy falling")
		get_root().remove_child(ctrl)
		ctrl.free()


func _test_enemy_steps_into_push_tree() -> void:
	# Subtest A: enemy steps into vacated PUSH_TREE lane -> takes 1 dmg (TREE_HIT_ENEMY) and stops tree
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 404)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.pending_lich_move = null
	seq.state.lich_cooldown = 10
	for y: int in range(-2, 2):
		seq.state.set_tile(Vector2i(0, y), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(0, -2), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.prev_player_pos = Vector2i(0, 0)
	var en_step: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(1, 0), 2, false)
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(0, -2),
		Vector2i(0, 1),
		Vector2i(0, 1),
		[Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1)]
	)
	var step_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var step_evs: Array[CBTypes.TurnEvent] = step_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(step_evs, CBTypes.EventType.TREE_HIT_ENEMY), "Enemy stepping into PUSH_TREE lane must emit TREE_HIT_ENEMY")
	_assert(en_step.hp == 1 and en_step.pos == Vector2i(0, 0), "Enemy must be at (0,0) with 1 HP remaining")
	_assert(seq.state.get_tile(Vector2i(0, -1)) == int(CBTypes.TileType.TREE), "Pushed tree must stop at (0,-1) before enemy")
	_assert(seq.state.get_tile(Vector2i(0, 1)) != int(CBTypes.TileType.TREE), "Pushed tree must NOT pass through enemy to (0,1)")

	# Subtest B: 1-HP enemy lunges into vacated PUSH_TREE lane -> TREE_HIT_ENEMY + ENEMY_KILLED, tree stops at (0,-1)
	var seq_lunge := CBGameSequencer.new()
	seq_lunge.start_new_game(CBPacingProfile.create_on_game(), 505)
	seq_lunge.debug_skip_tutorial()
	seq_lunge.state.enemies.clear()
	seq_lunge.state.pending_lich_move = null
	seq_lunge.state.lich_cooldown = 10
	for y2: int in range(-2, 2):
		seq_lunge.state.set_tile(Vector2i(0, y2), int(CBTypes.TileType.FLOOR))
	seq_lunge.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq_lunge.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	seq_lunge.state.set_tile(Vector2i(0, -2), int(CBTypes.TileType.TREE))
	seq_lunge.state.player_pos = Vector2i(0, 0)
	seq_lunge.state.prev_player_pos = Vector2i(0, 0)
	var en_lunge: CBTypes.EnemyState = seq_lunge.state.add_enemy(Vector2i(1, 0), 1, false)
	en_lunge.has_telegraph = true
	en_lunge.telegraph_target = Vector2i(0, 0)
	seq_lunge.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(0, -2),
		Vector2i(0, 1),
		Vector2i(0, 1),
		[Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1)]
	)
	var lunge_res: Dictionary = seq_lunge.step_direction(Vector2i(-1, 0))
	var lunge_evs: Array[CBTypes.TurnEvent] = lunge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(lunge_evs, CBTypes.EventType.TREE_HIT_ENEMY), "Lunging enemy into PUSH_TREE lane must emit TREE_HIT_ENEMY")
	_assert(_has_event(lunge_evs, CBTypes.EventType.ENEMY_KILLED), "1-HP lunging enemy hit by tree must emit ENEMY_KILLED")
	_assert(seq_lunge.state.enemies.is_empty(), "Killed enemy must be removed")
	_assert(seq_lunge.state.get_tile(Vector2i(0, -1)) == int(CBTypes.TileType.TREE), "Pushed tree must stop at (0,-1) before lunging enemy")
	_assert(seq_lunge.state.player_hp == seq_lunge.state.player_max_hp, "Player dodging away must take 0 damage")


func _test_telegraph_two_channel_semiotics() -> void:
	var m_enemy: Node3D = CBMeshFactory.create_telegraph_marker("ENEMY")
	var m_push: Node3D = CBMeshFactory.create_telegraph_marker("PUSH", Vector2i(0, 1))
	var m_swap: Node3D = CBMeshFactory.create_telegraph_marker("SWAP")
	var m_summon: Node3D = CBMeshFactory.create_telegraph_marker("SUMMON")
	var m_trap: Node3D = CBMeshFactory.create_telegraph_marker("TRAP")
	var m_shift_safe: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_SAFE", Vector2i(1, 0))
	var m_shift_edge: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_EDGE", Vector2i(1, 0))
	var m_charge: Node3D = CBMeshFactory.create_telegraph_marker("CHARGE", Vector2i(0, 1))
	var m_tear: Node3D = CBMeshFactory.create_telegraph_marker("TEAR")
	var m_blast_place: Node3D = CBMeshFactory.create_telegraph_marker("BLAST_PLACE")
	var m_blast_warn: Node3D = CBMeshFactory.create_telegraph_marker("BLAST_WARN")
	var m_blast_danger: Node3D = CBMeshFactory.create_telegraph_marker("BLAST_DANGER")
	var m_leap: Node3D = CBMeshFactory.create_telegraph_marker("LEAP")
	var m_cleave: Node3D = CBMeshFactory.create_telegraph_marker("CLEAVE", Vector2i(1, 0))
	var m_crush: Node3D = CBMeshFactory.create_telegraph_marker("COMPRESS_CRUSH", Vector2i(1, 0))
	_assert(String(m_enemy.get_meta("telegraph_channel", "")) == "DANGER", "ENEMY marker must belong to DANGER channel")
	_assert(String(m_push.get_meta("telegraph_channel", "")) == "DANGER", "PUSH marker must belong to DANGER channel")
	_assert(String(m_shift_edge.get_meta("telegraph_channel", "")) == "DANGER", "SHIFT_EDGE marker must belong to DANGER channel")
	_assert(String(m_charge.get_meta("telegraph_channel", "")) == "DANGER", "CHARGE marker must belong to DANGER channel")
	_assert(String(m_tear.get_meta("telegraph_channel", "")) == "DANGER", "TEAR marker must belong to DANGER channel")
	_assert(String(m_blast_danger.get_meta("telegraph_channel", "")) == "DANGER", "BLAST_DANGER marker must belong to DANGER channel")
	_assert(String(m_leap.get_meta("telegraph_channel", "")) == "DANGER", "LEAP marker must belong to DANGER channel")
	_assert(String(m_cleave.get_meta("telegraph_channel", "")) == "DANGER", "CLEAVE marker must belong to DANGER channel")
	_assert(String(m_crush.get_meta("telegraph_channel", "")) == "DANGER", "COMPRESS_CRUSH marker must belong to DANGER channel")
	_assert(String(m_swap.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "SWAP marker must belong to LICH_MAGIC channel")
	_assert(String(m_summon.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "SUMMON marker must belong to LICH_MAGIC channel")
	_assert(String(m_trap.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "TRAP marker must belong to LICH_MAGIC channel")
	_assert(String(m_shift_safe.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "SHIFT_SAFE marker must belong to LICH_MAGIC channel")
	_assert(String(m_blast_place.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "BLAST_PLACE marker must belong to LICH_MAGIC channel")
	_assert(String(m_blast_warn.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "BLAST_WARN marker must belong to LICH_MAGIC channel")
	for node_m: Node3D in [m_enemy, m_push, m_swap, m_summon, m_trap, m_shift_safe, m_shift_edge, m_charge, m_tear, m_blast_place, m_blast_warn, m_blast_danger, m_leap, m_cleave, m_crush]:
		node_m.free()


func _test_castle_shift_row_and_edge_rules() -> void:
	# 1. Interior ride carries player +dir with 0 damage and shifts pillars
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 701)
	seq.debug_jump_to_castle()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.has_active_goal = false
	for x: int in range(-2, 3):
		for y: int in range(-1, 2):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(-1, 0)
	seq.state.prev_player_pos = Vector2i(-1, 0)
	seq.state.lich_cooldown = 10
	var seg: Array[Vector2i] = [Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		seg[0],
		seg[4],
		Vector2i(1, 0),
		seg
	)
	var ride_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var ride_evs: Array[CBTypes.TurnEvent] = ride_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(ride_evs, CBTypes.EventType.ROW_SHIFTED), "SHIFT_ROW must emit ROW_SHIFTED")
	_assert(seq.state.player_pos == Vector2i(1, 0), "Interior SHIFT_ROW ride must carry player from (0,0) to (1,0)")
	_assert(seq.state.player_hp == seq.state.player_max_hp, "Interior SHIFT_ROW ride must deal 0 damage")
	_assert(seq.state.get_tile(Vector2i(-1, 0)) == int(CBTypes.TileType.TREE), "Pillar must shift from (-2,0) to (-1,0)")
	_assert(seq.state.get_tile(Vector2i(-2, 0)) == int(CBTypes.TileType.FLOOR), "Trailing cell (-2,0) must become FLOOR")

	# 2. Leading edge clamps player with -1 HP (no instant death, no pillar stomp)
	seq.state.grid.clear()
	for x2: int in range(-1, 3):
		for y2: int in range(-1, 2):
			seq.state.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i(1, 0)
	seq.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(2, 1)
	seq.state.lich_cooldown = 10
	var seg2: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		seg2[0],
		seg2[3],
		Vector2i(1, 0),
		seg2
	)
	var edge_res: Dictionary = seq.step_direction(Vector2i(0, -1))
	var edge_evs: Array[CBTypes.TurnEvent] = edge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(edge_evs, CBTypes.EventType.PLAYER_DAMAGED), "Standing on leading SHIFT_EDGE must deal 1 damage")
	_assert(seq.state.player_pos == Vector2i(2, 0) and seq.state.get_tile(Vector2i(2, 0)) == int(CBTypes.TileType.FLOOR), "Clamped edge player must remain on (2,0) FLOOR")
	_assert(seq.state.player_hp == seq.state.player_max_hp - 1, "Leading SHIFT_EDGE must deal exactly 1 HP clamp damage")

	# 3. Leading edge drops pillar (TREE_FELL_ABYSS) and enemy (ENEMY_FELL_ABYSS)
	seq.state.grid.clear()
	for x3: int in range(-2, 3):
		for y3: int in range(-1, 2):
			seq.state.set_tile(Vector2i(x3, y3), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(0, 1)
	seq.state.enemies.clear()
	seq.state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		seg[0],
		seg[4],
		Vector2i(1, 0),
		seg
	)
	var drop_tree_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	_assert(_has_event(drop_tree_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.TREE_FELL_ABYSS), "Pillar on leading SHIFT_EDGE must emit TREE_FELL_ABYSS")

	seq.state.player_pos = Vector2i(0, 1)
	var edge_enemy: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(2, 0), 2, true, CBTypes.EnemyArchetype.CHARGER)
	edge_enemy.just_spawned = true
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		seg[0],
		seg[4],
		Vector2i(1, 0),
		seg
	)
	var drop_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var drop_evs: Array[CBTypes.TurnEvent] = drop_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(drop_evs, CBTypes.EventType.ENEMY_FELL_ABYSS), "Enemy on leading SHIFT_EDGE must emit ENEMY_FELL_ABYSS")
	_assert(seq.state.enemies.is_empty(), "Dropped edge enemy must be removed")

	# 4. Bug regression: CHARGER vs counter-direction SHIFT_ROW must NOT allow stationary dodge
	seq.state.grid.clear()
	seq.state.enemies.clear()
	for x4: int in range(-2, 3):
		for y4: int in range(-2, 2):
			seq.state.set_tile(Vector2i(x4, y4), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.prev_player_pos = Vector2i(0, 0)
	seq.state.player_hp = seq.state.player_max_hp
	seq.state.lich_cooldown = 10
	var ch_bug: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(-2, 0), 2, false, CBTypes.EnemyArchetype.CHARGER)
	ch_bug.has_telegraph = true
	ch_bug.telegraph_dir = Vector2i(1, 0)
	ch_bug.telegraph_cells = [Vector2i(-1, 0), Vector2i(0, 0)]
	ch_bug.telegraph_target = Vector2i(-1, 0)
	var col_seg: Array[Vector2i] = [Vector2i(0, -2), Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1)]
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		col_seg[0],
		col_seg[3],
		Vector2i(0, 1),
		col_seg
	)
	var exploit_res: Dictionary = seq.step_direction(Vector2i(0, -1))
	var exploit_evs: Array[CBTypes.TurnEvent] = exploit_res["events"] as Array[CBTypes.TurnEvent]
	_assert(seq.state.player_pos == Vector2i(0, 0), "Counter-step North into South SHIFT_ROW must carry player back to (0,0)")
	_assert(_has_event(exploit_evs, CBTypes.EventType.PLAYER_DAMAGED), "Returning player on (0,0) must be hit by CHARGER in Phase 2")
	_assert(seq.state.player_hp == seq.state.player_max_hp - 1, "Stationary conveyor dodge against CHARGER must deal 1 damage")

	# Fair dodge perpendicular off the shifting column still succeeds with CLOSE_CALL and 0 damage
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.prev_player_pos = Vector2i(0, 0)
	var hp_before_fair: int = seq.state.player_hp
	ch_bug.pos = Vector2i(-2, 0)
	ch_bug.has_telegraph = true
	ch_bug.telegraph_dir = Vector2i(1, 0)
	ch_bug.telegraph_cells = [Vector2i(-1, 0), Vector2i(0, 0)]
	ch_bug.telegraph_target = Vector2i(-1, 0)
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		col_seg[0],
		col_seg[3],
		Vector2i(0, 1),
		col_seg
	)
	var fair_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(fair_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.CLOSE_CALL), "Sidestepping OFF shifting column must cleanly dodge CHARGER")
	_assert(seq.state.player_hp == hp_before_fair, "Clean sidestep must take 0 damage")

	# 5. Multi-row 3-band SHIFT_ROW shifts 3 parallel lanes simultaneously
	seq.state.grid.clear()
	seq.state.enemies.clear()
	for x5: int in range(-2, 3):
		for y5: int in range(-2, 3):
			seq.state.set_tile(Vector2i(x5, y5), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.set_tile(Vector2i(-2, -1), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(0, 1), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(-1, -1)
	seq.state.prev_player_pos = Vector2i(-1, -1)
	var hp_band: int = seq.state.player_hp
	var band_cells: Array[Vector2i] = []
	for by: int in [-1, 0, 1]:
		for bx: int in range(-2, 3):
			band_cells.append(Vector2i(bx, by))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		band_cells[0],
		band_cells[band_cells.size() - 1],
		Vector2i(1, 0),
		band_cells
	)
	var band_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var band_evs: Array[CBTypes.TurnEvent] = band_res["events"] as Array[CBTypes.TurnEvent]
	var saw_lane3: bool = false
	for bev: CBTypes.TurnEvent in band_evs:
		if bev.type == CBTypes.EventType.ROW_SHIFTED and int(bev.extra.get("lane_count", 0)) == 3:
			saw_lane3 = true
	_assert(saw_lane3, "Multi-row SHIFT_ROW must emit ROW_SHIFTED with lane_count == 3")
	_assert(_has_event(band_evs, CBTypes.EventType.TREE_FELL_ABYSS), "Middle lane leading pillar must fall into abyss")
	_assert(seq.state.player_pos == Vector2i(1, -1) and seq.state.player_hp == hp_band, "Player riding top lane of 3-row shift must carry to (1,-1) with 0 dmg")
	_assert(seq.state.get_tile(Vector2i(-1, -1)) == int(CBTypes.TileType.TREE), "Top lane pillar must shift to (-1,-1)")
	_assert(seq.state.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.TREE), "Bottom lane pillar must shift to (1,1)")


func _test_castle_spike_trap_counterplay_and_bait() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 702)
	seq.debug_jump_to_castle()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.has_active_goal = false
	for x: int in range(-3, 4):
		for y: int in range(-2, 3):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.lich_cooldown = 10

	# 1. Counterplay: stepping onto purple-gold PLACE_TRAP marker cancels via TRAP_BLOCKED
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PLACE_TRAP,
		CBTypes.CauseId.CAUSE_TRAP_PATH,
		Vector2i(1, 0),
		Vector2i(1, 0),
		Vector2i.ZERO,
		[Vector2i(1, 0)]
	)
	var block_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(block_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.TRAP_BLOCKED), "Stepping on PLACE_TRAP must emit TRAP_BLOCKED")
	_assert(seq.state.get_tile(Vector2i(1, 0)) == int(CBTypes.TileType.FLOOR), "Cancelled trap must leave tile FLOOR")

	# 2. Bait enemy onto armed SPIKE_TRAP -> TRAP_TRIGGERED, -1 HP, disarms trap
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.SPIKE_TRAP))
	seq.state.player_pos = Vector2i(-1, 0)
	var en_trap: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(1, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	seq.state.pending_lich_move = null
	var bait_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var bait_evs: Array[CBTypes.TurnEvent] = bait_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(bait_evs, CBTypes.EventType.TRAP_TRIGGERED), "Enemy stepping onto SPIKE_TRAP must emit TRAP_TRIGGERED")
	_assert(en_trap.hp == 1 and en_trap.pos == Vector2i(0, 0), "Enemy must take 1 damage from SPIKE_TRAP")
	_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.FLOOR), "SPIKE_TRAP must disarm to FLOOR after triggering")

	# 3. Pushed pillar smashes SPIKE_TRAP cleanly without stopping
	seq.state.enemies.clear()
	seq.state.player_pos = Vector2i(-2, 2)
	seq.state.set_tile(Vector2i(0, -2), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.SPIKE_TRAP))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(0, -2),
		Vector2i(0, 2),
		Vector2i(0, 1),
		[Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)]
	)
	var smash_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var smash_evs: Array[CBTypes.TurnEvent] = smash_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(smash_evs, CBTypes.EventType.TRAP_TRIGGERED), "PUSH_TREE sliding across SPIKE_TRAP must smash it")
	_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.FLOOR), "Smashed SPIKE_TRAP must become FLOOR")
	_assert(seq.state.get_tile(Vector2i(0, 2)) == int(CBTypes.TileType.TREE), "Pillar must continue past smashed trap to (0,2)")


func _test_castle_charger_enemy_and_cliff_bait() -> void:
	# 1. Aligned at d=2 -> CHARGER telegraphs 2-cell line -> sidestep CLOSE_CALL + 2-hit kill
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 703)
	seq.debug_jump_to_castle()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.has_active_goal = false
	for x: int in range(-2, 4):
		for y: int in range(-2, 4):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.player_pos = Vector2i(-1, 2)
	seq.state.lich_cooldown = 10
	var ch: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.CHARGER)

	var align_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(align_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_TELEGRAPHED), "CHARGER aligned at d=2 must telegraph immediately")
	_assert(ch.has_telegraph and ch.telegraph_cells == [Vector2i(0, 1), Vector2i(0, 2)], "CHARGER must lock 2-cell straight telegraph")

	var dodge_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var dodge_evs: Array[CBTypes.TurnEvent] = dodge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(dodge_evs, CBTypes.EventType.CLOSE_CALL), "Dodging 2-tile CHARGER lunge must emit CLOSE_CALL")
	_assert(ch.pos == Vector2i(0, 2) and not ch.has_telegraph, "CHARGER must finish 2-tile charge on (0,2)")
	seq.step_direction(Vector2i(-1, 0))
	var kill_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	_assert(_has_event(kill_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_KILLED), "Counter-hits must kill CHARGER cleanly")
	_assert(seq.state.player_hp == seq.state.player_max_hp, "CHARGER dodge + counter must take 0 damage")

	# 2. Cliff-edge bait: CHARGER plunges off open edge on overshoot
	var seq_cliff := CBGameSequencer.new()
	seq_cliff.start_new_game(CBPacingProfile.create_on_game(), 704)
	seq_cliff.debug_jump_to_castle()
	seq_cliff.state.grid.clear()
	seq_cliff.state.enemies.clear()
	seq_cliff.state.has_active_goal = false
	for x2: int in range(-2, 3):
		for y2: int in range(-1, 2):
			seq_cliff.state.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	seq_cliff.state.player_pos = Vector2i(-1, 1)
	seq_cliff.state.lich_cooldown = 10
	var ch_cliff: CBTypes.EnemyState = seq_cliff.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.CHARGER)
	seq_cliff.step_direction(Vector2i(1, 0))
	_assert(ch_cliff.has_telegraph and ch_cliff.telegraph_cells == [Vector2i(0, 1), Vector2i(0, 2)], "CHARGER telegraph must extend over cliff edge (0,2)")
	var plunge_res: Dictionary = seq_cliff.step_direction(Vector2i(-1, 0))
	var plunge_evs: Array[CBTypes.TurnEvent] = plunge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(plunge_evs, CBTypes.EventType.ENEMY_FELL_ABYSS), "Overshooting CHARGER must plunge off open edge into abyss")
	_assert(seq_cliff.state.enemies.is_empty(), "Plunged CHARGER must be removed")


func _test_lunge_on_miss_combat_parity() -> void:
	var seq_odd := CBGameSequencer.new()
	seq_odd.start_new_game(CBPacingProfile.create_on_game(), 1)
	CBForestBuilder.build_intermission_field(seq_odd.state)
	seq_odd.state.player_pos = Vector2i(0, 0)
	seq_odd.state.prev_player_pos = Vector2i(0, 0)
	seq_odd.state.add_enemy(Vector2i(1, 0), 2, false)
	seq_odd.step_direction(Vector2i(1, 0))
	var kill_odd: Dictionary = seq_odd.step_direction(Vector2i(1, 0))
	_assert(_has_event(kill_odd["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_KILLED), "Odd duel must kill enemy in 2 hits")
	_assert(seq_odd.state.player_hp == seq_odd.state.player_max_hp, "Odd duel must take 0 damage")

	var seq_even := CBGameSequencer.new()
	seq_even.start_new_game(CBPacingProfile.create_on_game(), 2)
	CBForestBuilder.build_intermission_field(seq_even.state)
	seq_even.state.player_pos = Vector2i(-1, 0)
	seq_even.state.prev_player_pos = Vector2i(-1, 0)
	var en: CBTypes.EnemyState = seq_even.state.add_enemy(Vector2i(1, 0), 2, false)
	seq_even.step_direction(Vector2i(1, 0))
	_assert(en.has_telegraph and en.telegraph_target == Vector2i(0, 0), "Enemy must telegraph (0,0)")

	var dodge_res: Dictionary = seq_even.step_direction(Vector2i(0, -1))
	_assert(_has_event(dodge_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.CLOSE_CALL), "Dodge from lunge must emit CLOSE_CALL")
	_assert(en.pos == Vector2i(0, 0) and not en.has_telegraph, "Enemy must lunge into (0,0) and clear telegraph")
	seq_even.step_direction(Vector2i(0, 1))
	var kill_even: Dictionary = seq_even.step_direction(Vector2i(0, 1))
	_assert(_has_event(kill_even["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_KILLED), "Even duel must finish enemy in 2 counter-hits")
	_assert(seq_even.state.player_hp == seq_even.state.player_max_hp, "Even duel must take 0 damage via Lunge-on-Miss")


func _test_1000_turn_sliding_stress() -> void:
	var total_turns: int = 0
	var total_lich_telegraphs: int = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261126

	for seed_idx: int in range(5):
		var seq := CBGameSequencer.new()
		seq.start_new_game(CBPacingProfile.create_on_game(), 1000 + seed_idx * 97)
		seq.debug_skip_tutorial()
		var visits: Dictionary = {}
		var last_g: Vector2i = seq.state.active_goal_pos

		for _step_i: int in range(200):
			total_turns += 1
			if seq.state.stage == CBTypes.Stage.INTERMISSION_FIELD:
				var p_int: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(seq.state.grid, seq.state.player_pos, Vector2i(0, -2))
				_assert(p_int.size() >= 2, "Intermission portal must be reachable")
				var ir: Dictionary = seq.step_direction(p_int[1] - seq.state.player_pos)
				if String(ir["transition"]) == "NEXT_ROUND":
					seq.apply_transition("NEXT_ROUND")
					visits.clear()
				continue

			if seq.state.active_goal_pos != last_g:
				visits.clear()
				last_g = seq.state.active_goal_pos
			visits[seq.state.player_pos] = int(visits.get(seq.state.player_pos, 0)) + 1

			var total_passable: int = CBForestBuilder.count_passable_cells(seq.state.grid)
			var dists: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
			_assert(dists.size() >= 4 and dists.size() == total_passable, "Sliding arena must remain 1 connected component")
			var player_exits: int = 0
			for d: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d):
					player_exits += 1
			_assert(player_exits >= 1, "Move-Only invariant: player must always have >= 1 walkable exit")

			var move_dir: Vector2i = Vector2i.ZERO
			if rng.randf() < 0.80:
				move_dir = _pick_smart_step(seq.state, visits) - seq.state.player_pos
			else:
				var valid_dirs: Array[Vector2i] = []
				for d2: Vector2i in CBTypes.DIRS:
					if seq.state.is_walkable(seq.state.player_pos + d2):
						valid_dirs.append(d2)
				if not valid_dirs.is_empty():
					move_dir = valid_dirs[rng.randi_range(0, valid_dirs.size() - 1)]

			var res: Dictionary = seq.step_direction(move_dir)
			var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
			for ev: CBTypes.TurnEvent in evs:
				if ev.type == CBTypes.EventType.LICH_TELEGRAPHED:
					total_lich_telegraphs += 1
					_assert(ev.cause_id != CBTypes.CauseId.NONE, "Lich telegraph must always carry non-empty CauseId")
			var tr: String = String(res["transition"])
			if tr != "":
				seq.apply_transition(tr)

	_assert(total_turns == 1000, "Stress test must execute exactly 1000 turns")
	_assert(total_lich_telegraphs > 10, "Stress test must trigger causal Lich telegraphs")


func _test_500_turn_castle_stress() -> void:
	var total_turns: int = 0
	var row_shift_count: int = 0
	var multi_row_shift_count: int = 0
	var saw_trap: bool = false
	var saw_charger: bool = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261127

	for seed_idx: int in range(3):
		var seq := CBGameSequencer.new()
		seq.start_new_game(CBPacingProfile.create_on_game(), 3000 + seed_idx * 131)
		seq.debug_jump_to_castle()
		var visits: Dictionary = {}
		var last_g: Vector2i = seq.state.active_goal_pos

		for _step_i: int in range(180):
			total_turns += 1
			if total_turns > 540:
				break
			if seq.state.stage == CBTypes.Stage.INTERMISSION_FIELD:
				var p_int: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(seq.state.grid, seq.state.player_pos, Vector2i(0, -2))
				_assert(p_int.size() >= 2, "Castle Intermission portal must be reachable")
				var ir: Dictionary = seq.step_direction(p_int[1] - seq.state.player_pos)
				if String(ir["transition"]) == "NEXT_ROUND":
					seq.apply_transition("NEXT_ROUND")
					visits.clear()
				continue

			if seq.state.active_goal_pos != last_g:
				visits.clear()
				last_g = seq.state.active_goal_pos
			visits[seq.state.player_pos] = int(visits.get(seq.state.player_pos, 0)) + 1

			var total_passable: int = CBForestBuilder.count_passable_cells(seq.state.grid)
			var dists: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
			_assert(dists.size() >= 4 and dists.size() == total_passable, "Castle sliding arena must remain 1 connected component")
			var player_exits: int = 0
			for d: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d):
					player_exits += 1
			_assert(player_exits >= 1, "Castle Move-Only invariant: player must always have >= 1 walkable exit")

			for en: CBTypes.EnemyState in seq.state.enemies:
				if en.archetype == CBTypes.EnemyArchetype.CHARGER:
					saw_charger = true

			var move_dir: Vector2i = Vector2i.ZERO
			if rng.randf() < 0.85:
				move_dir = _pick_smart_step(seq.state, visits) - seq.state.player_pos
			else:
				var valid_dirs: Array[Vector2i] = []
				for d2: Vector2i in CBTypes.DIRS:
					if seq.state.is_walkable(seq.state.player_pos + d2):
						valid_dirs.append(d2)
				if not valid_dirs.is_empty():
					move_dir = valid_dirs[rng.randi_range(0, valid_dirs.size() - 1)]

			var res: Dictionary = seq.step_direction(move_dir)
			var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
			for ev: CBTypes.TurnEvent in evs:
				if ev.type == CBTypes.EventType.LICH_TELEGRAPHED:
					_assert(ev.cause_id != CBTypes.CauseId.NONE, "Castle Lich telegraph must carry non-empty CauseId")
				elif ev.type == CBTypes.EventType.ROW_SHIFTED:
					row_shift_count += 1
					if int(ev.extra.get("lane_count", 1)) >= 2:
						multi_row_shift_count += 1
				elif ev.type == CBTypes.EventType.TRAP_PLACED or ev.type == CBTypes.EventType.TRAP_BLOCKED:
					saw_trap = true
				elif ev.type == CBTypes.EventType.ENEMY_SUMMONED:
					for en2: CBTypes.EnemyState in seq.state.enemies:
						if en2.id == ev.enemy_id and en2.archetype == CBTypes.EnemyArchetype.CHARGER:
							saw_charger = true
			var tr: String = String(res["transition"])
			if tr != "":
				seq.apply_transition(tr)

	_assert(total_turns >= 500, "Castle stress test must run >= 500 turns")
	_assert(row_shift_count >= 5, "Castle stress test must trigger SHIFT_ROW frequently (>= 5), got %d" % row_shift_count)
	_assert(multi_row_shift_count >= 3, "Castle stress test must trigger multi-row SHIFT_ROW (>= 3), got %d" % multi_row_shift_count)
	_assert(saw_trap, "Castle stress test must trigger PLACE_TRAP (TRAP_PLACED or TRAP_BLOCKED)")
	_assert(saw_charger, "Castle stress test must summon CHARGER archetype naturally")


func _test_dungeon_tear_arena_and_pits() -> void:
	# 1. TEAR_ARENA creates persistent internal pit, drops enemy & pillar, keeps 1-component BFS
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 801)
	seq.debug_jump_to_dungeon()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.has_active_goal = false
	for x: int in range(-3, 4):
		for y: int in range(-3, 4):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(-2, 0)
	seq.state.prev_player_pos = Vector2i(-2, 0)
	seq.state.lich_cooldown = 10
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.TREE))
	var pit_enemy: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(1, 0), 2, true, CBTypes.EnemyArchetype.SENTINEL)
	var tear_cluster: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]
	var mv_tear := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.TEAR_ARENA,
		CBTypes.CauseId.CAUSE_DUNGEON_TEAR,
		tear_cluster[0],
		tear_cluster[2],
		Vector2i.ZERO,
		tear_cluster
	)
	_assert(CBLichCausality.is_move_connectivity_safe(seq.state, mv_tear), "TEAR_ARENA cluster keeping 1-component BFS must pass safety check")
	seq.state.pending_lich_move = mv_tear
	var t_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var t_evs: Array[CBTypes.TurnEvent] = t_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(t_evs, CBTypes.EventType.ARENA_TORN), "TEAR_ARENA must emit ARENA_TORN")
	_assert(_has_event(t_evs, CBTypes.EventType.TREE_FELL_ABYSS), "Pillar on torn tile must emit TREE_FELL_ABYSS")
	_assert(_has_event(t_evs, CBTypes.EventType.ENEMY_FELL_ABYSS), "Enemy on torn tile must emit ENEMY_FELL_ABYSS")
	_assert(not seq.state.grid.has(Vector2i(0, 0)) and seq.state.torn_cells.has(Vector2i(0, 0)), "Torn cell (0,0) must be erased from grid and tracked in torn_cells")
	_assert(seq.state.get_enemy_at(Vector2i(1, 0)) == null and seq.state.enemies.is_empty(), "Torn enemy %d must be removed" % pit_enemy.id)

	# 2. Staying on collapsing TEAR_ARENA cell deals -1 HP and displaces player safely (no instant death)
	seq.state.pending_lich_move = null
	seq.state.player_pos = Vector2i(0, 2)
	var hp_pre_tear: int = seq.state.player_hp
	var mv_under := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.TEAR_ARENA,
		CBTypes.CauseId.CAUSE_DUNGEON_TEAR,
		Vector2i(1, 2),
		Vector2i(2, 2),
		Vector2i.ZERO,
		[Vector2i(1, 2), Vector2i(2, 2)]
	)
	seq.state.pending_lich_move = mv_under
	var under_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var under_evs: Array[CBTypes.TurnEvent] = under_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(under_evs, CBTypes.EventType.PLAYER_DAMAGED), "Remaining on collapsing TEAR_ARENA tile must deal 1 damage")
	_assert(seq.state.player_hp == hp_pre_tear - 1, "Collapsing under player must deal exactly 1 HP damage")
	_assert(seq.state.grid.has(seq.state.player_pos) and seq.state.is_walkable(seq.state.player_pos), "Player must be displaced onto a surviving walkable tile")

	# 3. PUSH_TREE dumps pillar into an internal TEAR_ARENA pit (0,0)
	seq.state.enemies.clear()
	seq.state.pending_lich_move = null
	seq.state.window_center = Vector2i(-2, 0)
	seq.state.player_pos = Vector2i(-2, -1)
	seq.state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(-2, 0),
		Vector2i(-1, 0),
		Vector2i(1, 0),
		[Vector2i(-1, 0)],
		true
	)
	var pit_push: Dictionary = seq.step_direction(Vector2i(-1, 0))
	_assert(_has_event(pit_push["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.TREE_FELL_ABYSS), "PUSH_TREE over internal TEAR_ARENA pit must emit TREE_FELL_ABYSS")


func _test_dungeon_complex_blast_trap_and_chain() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 802)
	seq.debug_jump_to_dungeon()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.torn_cells.clear()
	seq.state.primed_blasts.clear()
	seq.state.has_active_goal = false
	for x: int in range(-3, 4):
		for y: int in range(-2, 3):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.lich_cooldown = 10

	# 1. Counterplay: stepping onto purple-gold COMPLEX_TRAP marker cancels placement
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.COMPLEX_TRAP,
		CBTypes.CauseId.CAUSE_COMPLEX_TRAP,
		Vector2i(1, 0),
		Vector2i(1, 0),
		Vector2i.ZERO,
		[Vector2i(1, 0)]
	)
	var blk: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(blk["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.TRAP_BLOCKED), "Stepping onto COMPLEX_TRAP marker must emit TRAP_BLOCKED")
	_assert(seq.state.get_tile(Vector2i(1, 0)) == int(CBTypes.TileType.FLOOR), "Blocked COMPLEX_TRAP must remain FLOOR")

	# 2. Player steps on BLAST_TRAP -> fuse=2 -> 2-step Move-Only escape (0 dmg) while enemy takes hit, pillar shatters, and neighbor BLAST_TRAP chains!
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.primed_blasts.clear()
	for x2: int in range(-3, 4):
		for y2: int in range(-2, 3):
			seq.state.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	seq.state.player_pos = Vector2i(-1, 0)
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.BLAST_TRAP))
	seq.state.set_tile(Vector2i(0, -1), int(CBTypes.TileType.BLAST_TRAP)) # neighbor for chain detonation!
	seq.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE)) # pillar in + cross!
	var chaser: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(0, 1), 2, false, CBTypes.EnemyArchetype.STALKER)
	chaser.just_spawned = true

	var step1: Dictionary = seq.step_direction(Vector2i(1, 0)) # lands on (0,0) BLAST_TRAP -> fuse=2
	_assert(_has_event(step1["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.BLAST_TRAP_PRIMED), "Stepping onto BLAST_TRAP must prime it")
	_assert(int(seq.state.primed_blasts.get(Vector2i(0, 0), 0)) == 2, "Player triggering BLAST_TRAP must arm 2-turn fuse")

	chaser.just_spawned = true
	var step2: Dictionary = seq.step_direction(Vector2i(-1, 0)) # player moves to (-1,0) (d=1), fuse 2->1 RED DANGER!
	_assert(bool(step2["new_dangerous_telegraph"]), "Fuse countdown to 1 must trigger Telegraph Input Guard")
	_assert(int(seq.state.primed_blasts.get(Vector2i(0, 0), 0)) == 1, "Blast fuse must tick to 1")

	chaser.just_spawned = true
	var step3: Dictionary = seq.step_direction(Vector2i(-1, 0)) # player escapes to (-2,0) (d=2), fuse 1->0 DETONATES!
	var s3_evs: Array[CBTypes.TurnEvent] = step3["events"] as Array[CBTypes.TurnEvent]
	var detonated_count: int = 0
	for ev: CBTypes.TurnEvent in s3_evs:
		if ev.type == CBTypes.EventType.BLAST_DETONATED:
			detonated_count += 1
	_assert(detonated_count == 2, "Adjacent BLAST_TRAP at (0,-1) must chain-detonate (expected 2 detonations, got %d)" % detonated_count)
	_assert(_has_event(s3_evs, CBTypes.EventType.OBSTACLE_DESTROYED), "Blast detonation must shatter pillar in + cross")
	_assert(_has_event(s3_evs, CBTypes.EventType.CLOSE_CALL), "Escaping blast cross on final turn must emit CLOSE_CALL")
	_assert(seq.state.get_tile(Vector2i(1, 0)) == int(CBTypes.TileType.FLOOR), "Shattered pillar at (1,0) must become FLOOR")
	_assert(chaser.hp == 1, "Enemy standing inside + blast cross must take 1 damage")
	_assert(seq.state.player_hp == seq.state.player_max_hp, "Player escaping 2-turn + blast must take 0 damage")


func _test_enemy_obstacle_destruction_and_dungeon_archetypes() -> void:
	# 1. CHARGER smashes pillar at c2 on charge
	var seq_ch := CBGameSequencer.new()
	seq_ch.start_new_game(CBPacingProfile.create_on_game(), 803)
	seq_ch.debug_jump_to_dungeon()
	seq_ch.state.grid.clear()
	seq_ch.state.enemies.clear()
	seq_ch.state.has_active_goal = false
	for x: int in range(-2, 4):
		for y: int in range(-2, 4):
			seq_ch.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq_ch.state.window_center = Vector2i.ZERO
	seq_ch.state.set_tile(Vector2i(0, 2), int(CBTypes.TileType.TREE))
	seq_ch.state.player_pos = Vector2i(-1, 1)
	seq_ch.state.lich_cooldown = 10
	var ch: CBTypes.EnemyState = seq_ch.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.CHARGER)
	seq_ch.step_direction(Vector2i(1, 0)) # step to (0,1) -> Charger locks [ (0,1), (0,2) ]
	_assert(ch.has_telegraph and ch.telegraph_cells == [Vector2i(0, 1), Vector2i(0, 2)], "CHARGER telegraph must include obstacle cell c2")
	var ch_res: Dictionary = seq_ch.step_direction(Vector2i(1, 0)) # dodge to (1,1)
	var ch_evs: Array[CBTypes.TurnEvent] = ch_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(ch_evs, CBTypes.EventType.OBSTACLE_DESTROYED), "CHARGER slamming into pillar at (0,2) must emit OBSTACLE_DESTROYED")
	_assert(seq_ch.state.get_tile(Vector2i(0, 2)) == int(CBTypes.TileType.FLOOR), "Pillar hit by CHARGER must become FLOOR")
	_assert(ch.pos == Vector2i(0, 1) and seq_ch.state.player_hp == seq_ch.state.player_max_hp, "CHARGER must stop on (0,1) with 0 damage to dodger")

	# 2. SENTINEL 4-way + cleave smashes ALL surrounding pillars and preserves 2-hit counterkill parity
	var seq_se := CBGameSequencer.new()
	seq_se.start_new_game(CBPacingProfile.create_on_game(), 804)
	seq_se.debug_jump_to_dungeon()
	seq_se.state.grid.clear()
	seq_se.state.enemies.clear()
	seq_se.state.has_active_goal = false
	for x2: int in range(-2, 4):
		for y2: int in range(-2, 4):
			seq_se.state.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	seq_se.state.window_center = Vector2i.ZERO
	seq_se.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.TREE))
	seq_se.state.set_tile(Vector2i(0, -1), int(CBTypes.TileType.TREE))
	seq_se.state.player_pos = Vector2i(2, 0)
	seq_se.state.lich_cooldown = 10
	var se: CBTypes.EnemyState = seq_se.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.SENTINEL)
	seq_se.step_direction(Vector2i(-1, 0)) # (1,0) adjacent -> SENTINEL locks 4-way + cleave
	_assert(se.has_telegraph and se.telegraph_cells.size() == 4, "SENTINEL must telegraph all 4 orthogonal arms")
	var se_dodge: Dictionary = seq_se.step_direction(Vector2i(0, 1)) # dodge to (1,1)
	var se_evs: Array[CBTypes.TurnEvent] = se_dodge["events"] as Array[CBTypes.TurnEvent]
	var smashed_cnt: int = 0
	for ev_s: CBTypes.TurnEvent in se_evs:
		if ev_s.type == CBTypes.EventType.OBSTACLE_DESTROYED:
			smashed_cnt += 1
	_assert(smashed_cnt == 2, "SENTINEL + cleave must smash both adjacent pillars (got %d)" % smashed_cnt)
	_assert(seq_se.state.get_tile(Vector2i(-1, 0)) == int(CBTypes.TileType.FLOOR) and seq_se.state.get_tile(Vector2i(0, -1)) == int(CBTypes.TileType.FLOOR), "Shattered SENTINEL pillars must become FLOOR")
	_assert(_has_event(se_evs, CBTypes.EventType.CLOSE_CALL) and se.pos == Vector2i(1, 0), "SENTINEL must lunge into (1,0) on miss with CLOSE_CALL")
	seq_se.step_direction(Vector2i(0, -1))
	var se_kill: Dictionary = seq_se.step_direction(Vector2i(0, -1))
	_assert(_has_event(se_kill["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_KILLED), "Player must kill SENTINEL in 2 counter-hits with 0 dmg")
	_assert(seq_se.state.player_hp == seq_se.state.player_max_hp, "Dodging SENTINEL cleave + countering must take 0 damage")

	# 3. LEAPER jumps over internal TEAR_ARENA pit & smashes landing obstacle & plunges if landing tile torn
	var seq_lp := CBGameSequencer.new()
	seq_lp.start_new_game(CBPacingProfile.create_on_game(), 805)
	seq_lp.debug_jump_to_dungeon()
	seq_lp.state.grid.clear()
	seq_lp.state.enemies.clear()
	seq_lp.state.has_active_goal = false
	for x3: int in range(-2, 5):
		for y3: int in range(-2, 3):
			seq_lp.state.set_tile(Vector2i(x3, y3), int(CBTypes.TileType.FLOOR))
	seq_lp.state.grid.erase(Vector2i(1, 0)) # internal pit between (0,0) and (2,0)
	seq_lp.state.torn_cells[Vector2i(1, 0)] = true
	seq_lp.state.window_center = Vector2i(1, 0)
	seq_lp.state.player_pos = Vector2i(3, 0)
	seq_lp.state.lich_cooldown = 10
	var lp: CBTypes.EnemyState = seq_lp.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.LEAPER)
	seq_lp.step_direction(Vector2i(-1, 0)) # player moves to (2,0), d=2 across pit -> LEAPER telegraphs (2,0)
	_assert(lp.has_telegraph and lp.telegraph_target == Vector2i(2, 0), "LEAPER must telegraph d=2 jump straight across internal pit")
	var lp_dodge: Dictionary = seq_lp.step_direction(Vector2i(0, 1)) # dodge to (2,1)
	_assert(_has_event(lp_dodge["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.CLOSE_CALL), "Dodging LEAPER jump must emit CLOSE_CALL")
	_assert(lp.pos == Vector2i(2, 0), "LEAPER must leap over (1,0) pit cleanly onto (2,0)")

	# Subcase: pillar moved onto LEAPER landing cell is smashed on landing
	lp.pos = Vector2i(0, 0)
	lp.has_telegraph = true
	lp.telegraph_target = Vector2i(2, 0)
	lp.telegraph_dir = Vector2i(1, 0)
	seq_lp.state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq_lp.state.player_pos = Vector2i(2, 1)
	var smash_jump: Dictionary = seq_lp.step_direction(Vector2i(0, 1))
	_assert(_has_event(smash_jump["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.OBSTACLE_DESTROYED), "LEAPER landing on pillar must shatter it")
	_assert(seq_lp.state.get_tile(Vector2i(2, 0)) == int(CBTypes.TileType.FLOOR) and lp.pos == Vector2i(2, 0), "LEAPER must crush pillar and occupy (2,0)")

	# Subcase: landing cell torn away -> LEAPER plunges into abyss
	lp.has_telegraph = true
	lp.telegraph_target = Vector2i(1, 0)
	lp.telegraph_dir = Vector2i(-1, 0)
	seq_lp.state.player_pos = Vector2i(3, 1)
	var fall_jump: Dictionary = seq_lp.step_direction(Vector2i(1, 0))
	_assert(_has_event(fall_jump["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_FELL_ABYSS), "LEAPER landing on torn pit must fall into abyss")
	_assert(seq_lp.state.enemies.is_empty(), "Fallen LEAPER must be removed")


func _test_500_turn_dungeon_stress() -> void:
	var total_turns: int = 0
	var tear_count: int = 0
	var compress_count: int = 0
	var blast_count: int = 0
	var saw_leaper: bool = false
	var saw_sentinel: bool = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128

	for seed_idx: int in range(3):
		var seq := CBGameSequencer.new()
		seq.start_new_game(CBPacingProfile.create_on_game(), 4000 + seed_idx * 137)
		seq.debug_jump_to_dungeon()
		var visits: Dictionary = {}
		var last_g: Vector2i = seq.state.active_goal_pos

		for _step_i: int in range(180):
			total_turns += 1
			if total_turns > 540:
				break
			if seq.state.stage == CBTypes.Stage.INTERMISSION_FIELD:
				var p_int: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(seq.state.grid, seq.state.player_pos, Vector2i(0, -2))
				_assert(p_int.size() >= 2, "Dungeon Intermission portal must be reachable")
				var ir: Dictionary = seq.step_direction(p_int[1] - seq.state.player_pos)
				if String(ir["transition"]) == "NEXT_ROUND":
					seq.apply_transition("NEXT_ROUND")
					visits.clear()
				continue

			if seq.state.active_goal_pos != last_g:
				visits.clear()
				last_g = seq.state.active_goal_pos
			visits[seq.state.player_pos] = int(visits.get(seq.state.player_pos, 0)) + 1

			var total_passable: int = CBForestBuilder.count_passable_cells(seq.state.grid)
			var dists: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
			_assert(dists.size() >= 4 and dists.size() == total_passable, "Dungeon sliding arena must remain 1 connected component")
			var player_exits: int = 0
			for d: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d):
					player_exits += 1
			_assert(player_exits >= 1, "Dungeon Move-Only invariant: player must always have >= 1 walkable exit")

			for en: CBTypes.EnemyState in seq.state.enemies:
				if en.archetype == CBTypes.EnemyArchetype.LEAPER:
					saw_leaper = true
				elif en.archetype == CBTypes.EnemyArchetype.SENTINEL:
					saw_sentinel = true

			var move_dir: Vector2i = Vector2i.ZERO
			if rng.randf() < 0.85:
				move_dir = _pick_smart_step(seq.state, visits) - seq.state.player_pos
			else:
				var valid_dirs: Array[Vector2i] = []
				for d2: Vector2i in CBTypes.DIRS:
					if seq.state.is_walkable(seq.state.player_pos + d2):
						valid_dirs.append(d2)
				if not valid_dirs.is_empty():
					move_dir = valid_dirs[rng.randi_range(0, valid_dirs.size() - 1)]

			var res: Dictionary = seq.step_direction(move_dir)
			var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
			for ev: CBTypes.TurnEvent in evs:
				if ev.type == CBTypes.EventType.LICH_TELEGRAPHED:
					_assert(ev.cause_id != CBTypes.CauseId.NONE, "Dungeon Lich telegraph must carry non-empty CauseId")
				elif ev.type == CBTypes.EventType.ARENA_TORN:
					tear_count += 1
				elif ev.type == CBTypes.EventType.ARENA_COMPRESSED:
					compress_count += 1
				elif ev.type == CBTypes.EventType.BLAST_TRAP_PLACED or ev.type == CBTypes.EventType.TRAP_BLOCKED:
					blast_count += 1
				elif ev.type == CBTypes.EventType.ENEMY_SUMMONED:
					for en2: CBTypes.EnemyState in seq.state.enemies:
						if en2.id == ev.enemy_id:
							if en2.archetype == CBTypes.EnemyArchetype.LEAPER:
								saw_leaper = true
							elif en2.archetype == CBTypes.EnemyArchetype.SENTINEL:
								saw_sentinel = true
			var tr: String = String(res["transition"])
			if tr != "":
				seq.apply_transition(tr)

	print("[DUNGEON_STRESS] turns=%d tears=%d compresses=%d blasts=%d leaper=%s sentinel=%s" % [total_turns, tear_count, compress_count, blast_count, str(saw_leaper), str(saw_sentinel)])
	_assert(total_turns >= 500, "Dungeon stress test must run >= 500 turns")
	_assert(tear_count >= 5, "Dungeon stress test must trigger TEAR_ARENA (>= 5), got %d" % tear_count)
	_assert(compress_count >= 3, "Dungeon stress test must trigger COMPRESS_ARENA (>= 3), got %d" % compress_count)
	_assert(blast_count >= 3, "Dungeon stress test must trigger COMPLEX_TRAP / blast bridges (>= 3), got %d" % blast_count)
	_assert(saw_leaper, "Dungeon stress test must summon LEAPER archetype naturally")
	_assert(saw_sentinel, "Dungeon stress test must summon SENTINEL archetype naturally")


func _test_dungeon_jagged_tear_bridges_and_compress() -> void:
	# 1. Real Round 5 Dungeon board generates jagged cross-arena TEAR_ARENA with 1-2 trap bridges
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 806)
	seq.debug_jump_to_dungeon()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20

	var mv_tear: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_tear_arena(seq.state)
	_assert(mv_tear != null, "Round 5 Dungeon must generate jagged cross-arena TEAR_ARENA")
	if mv_tear == null:
		return
	_assert(mv_tear.preview_cells.size() >= 3, "Cross-arena TEAR_ARENA must tear >= 3 seam tiles, got %d" % mv_tear.preview_cells.size())
	_assert(mv_tear.bridge_cells.size() >= 1, "Cross-arena TEAR_ARENA must leave 1-2 trap bridges")
	var unique_seam_vals: Dictionary = {}
	for sk: Variant in mv_tear.seam_map.keys():
		unique_seam_vals[int(mv_tear.seam_map[sk])] = true
	_assert(unique_seam_vals.size() >= 2, "Jagged seam_map must bend across >= 2 main coords, got %d" % unique_seam_vals.size())

	var bridge0: Vector2i = mv_tear.bridge_cells[0]
	var blast_bridge: Vector2i = bridge0
	var btrap_test_map: Dictionary = mv_tear.params.get("bridge_trap_map", {})
	for b_cand: Vector2i in mv_tear.bridge_cells:
		if String(btrap_test_map.get(b_cand, "")) == "BLAST":
			blast_bridge = b_cand
			break
	seq.state.pending_lich_move = mv_tear
	var step_dir := Vector2i.ZERO
	for d: Vector2i in CBTypes.DIRS:
		var cand: Vector2i = seq.state.player_pos + d
		if seq.state.is_walkable(cand) and not mv_tear.preview_cells.has(cand) and not mv_tear.bridge_cells.has(cand):
			step_dir = d
			break
	_assert(step_dir != Vector2i.ZERO, "Must find safe step before TEAR_ARENA")
	var tear_res: Dictionary = seq.step_direction(step_dir)
	var tear_evs: Array[CBTypes.TurnEvent] = tear_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(tear_evs, CBTypes.EventType.ARENA_TORN), "Jagged TEAR_ARENA must emit ARENA_TORN")
	_assert(_has_event(tear_evs, CBTypes.EventType.BLAST_TRAP_PLACED), "Main bridge must materialize BLAST_TRAP")
	_assert(seq.state.get_tile(blast_bridge) == int(CBTypes.TileType.BLAST_TRAP), "Main bridge tile must become BLAST_TRAP")
	_assert(seq.state.chasm_active, "Jagged tear must activate state.chasm_active")
	var d_after_tear: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_after_tear.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Chasm with trap bridges must keep 1-component BFS")

	# 2. Full COMPRESS_ARENA snaps chasm shut and crushes 2-HP enemy standing on blast_bridge (2 dmg kill)
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	var crush_en: CBTypes.EnemyState = seq.state.add_enemy(blast_bridge, 2, true, CBTypes.EnemyArchetype.SENTINEL)
	var mv_comp: CBTypes.PendingLichMove = CBLichAbilities.build_compress(seq.state, {"steps": 0})
	_assert(mv_comp != null and not mv_comp.pull_cells.is_empty(), "Active chasm must allow COMPRESS_ARENA")
	if mv_comp == null:
		return
	seq.state.pending_lich_move = mv_comp
	var comp_step := Vector2i.ZERO
	for d2: Vector2i in CBTypes.DIRS:
		var c2: Vector2i = seq.state.player_pos + d2
		if (
			seq.state.is_walkable(c2)
			and not mv_comp.preview_cells.has(c2)
			and not mv_tear.bridge_cells.has(c2)
			and absi(c2.x - seq.state.window_center.x) <= 1
			and absi(c2.y - seq.state.window_center.y) <= 1
		):
			comp_step = d2
			break
	if comp_step == Vector2i.ZERO:
		for d2b: Vector2i in CBTypes.DIRS:
			var c2b: Vector2i = seq.state.player_pos + d2b
			if seq.state.is_walkable(c2b) and not mv_comp.preview_cells.has(c2b) and not mv_tear.bridge_cells.has(c2b):
				comp_step = d2b
				break
	var comp_res: Dictionary = seq.step_direction(comp_step)
	var comp_evs: Array[CBTypes.TurnEvent] = comp_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(comp_evs, CBTypes.EventType.ARENA_COMPRESSED), "COMPRESS_ARENA must emit ARENA_COMPRESSED")
	_assert(_has_event(comp_evs, CBTypes.EventType.ENEMY_KILLED), "2-HP enemy caught on compressed bridge %d must die from 2 crush dmg" % crush_en.id)
	_assert(seq.state.enemies.is_empty(), "Crushed enemy must be removed")
	_assert(not seq.state.chasm_active, "COMPRESS_ARENA must clear state.chasm_active")
	var d_after_comp: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_after_comp.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Compressed arena must keep 1-component BFS")

	# 3. Player remaining on crush bridge during COMPRESS_ARENA takes -1 HP & displaces safely; stepping off gives CLOSE_CALL
	var seq2 := CBGameSequencer.new()
	seq2.start_new_game(CBPacingProfile.create_on_game(), 807)
	seq2.debug_jump_to_dungeon()
	seq2.state.enemies.clear()
	seq2.state.lich_cooldown = 20
	var t2: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_tear_arena(seq2.state)
	_assert(t2 != null, "Second seed must generate jagged TEAR_ARENA")
	if t2 != null:
		seq2.state.pending_lich_move = t2
		var pre_s := Vector2i.ZERO
		for d3: Vector2i in CBTypes.DIRS:
			var cand3: Vector2i = seq2.state.player_pos + d3
			if seq2.state.is_walkable(cand3) and not t2.preview_cells.has(cand3):
				pre_s = d3
				break
		if pre_s == Vector2i.ZERO:
			for d3b: Vector2i in CBTypes.DIRS:
				if seq2.state.is_walkable(seq2.state.player_pos + d3b):
					pre_s = d3b
					break
		seq2.step_direction(pre_s)
		if seq2.state.chasm_active and not seq2.state.chasm_bridge_cells.is_empty():
			var b_test: Vector2i = seq2.state.chasm_bridge_cells[0]
			seq2.state.player_pos = b_test - Vector2i(1, 0)
			if not seq2.state.is_walkable(seq2.state.player_pos):
				for d_b: Vector2i in CBTypes.DIRS:
					if seq2.state.is_walkable(b_test + d_b):
						seq2.state.player_pos = b_test + d_b
						break
			var comp2: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_compress_arena(seq2.state)
			if comp2 != null:
				seq2.state.pending_lich_move = comp2
				var hp_pre_c: int = seq2.state.player_hp
				var c_hit_res: Dictionary = seq2.step_direction(b_test - seq2.state.player_pos)
				var c_hit_evs: Array[CBTypes.TurnEvent] = c_hit_res["events"] as Array[CBTypes.TurnEvent]
				_assert(_has_event(c_hit_evs, CBTypes.EventType.ARENA_COMPRESSED), "Must compress onto player on bridge")
				_assert(_has_event(c_hit_evs, CBTypes.EventType.PLAYER_DAMAGED), "Player staying on crushed bridge must take 1 damage")
				_assert(seq2.state.player_hp == hp_pre_c - 1, "Crush on bridge must deal exactly 1 HP damage to player")
				_assert(seq2.state.is_walkable(seq2.state.player_pos), "Crushed player must remain on valid walkable tile")

	# 3b. Stepping OFF crush bridge in time emits CLOSE_CALL with 0 damage
	var seq3 := CBGameSequencer.new()
	seq3.start_new_game(CBPacingProfile.create_on_game(), 808)
	seq3.debug_jump_to_dungeon()
	seq3.state.enemies.clear()
	seq3.state.lich_cooldown = 20
	var t3: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_tear_arena(seq3.state)
	if t3 != null:
		seq3.state.pending_lich_move = t3
		for d4: Vector2i in CBTypes.DIRS:
			if seq3.state.is_walkable(seq3.state.player_pos + d4) and not t3.preview_cells.has(seq3.state.player_pos + d4):
				seq3.step_direction(d4)
				break
		if seq3.state.chasm_active and not seq3.state.chasm_bridge_cells.is_empty():
			var b3: Vector2i = seq3.state.chasm_bridge_cells[0]
			seq3.state.player_pos = b3
			seq3.state.window_center = b3
			var comp3: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_compress_arena(seq3.state)
			if comp3 != null:
				seq3.state.pending_lich_move = comp3
				var escape_dir := Vector2i.ZERO
				for de: Vector2i in CBTypes.DIRS:
					var ce: Vector2i = b3 + de
					if seq3.state.is_walkable(ce) and not comp3.preview_cells.has(ce) and seq3.state.get_tile(ce) == int(CBTypes.TileType.FLOOR):
						escape_dir = de
						break
				if escape_dir != Vector2i.ZERO:
					var hp_pre_e: int = seq3.state.player_hp
					var esc_res: Dictionary = seq3.step_direction(escape_dir)
					var esc_evs: Array[CBTypes.TurnEvent] = esc_res["events"] as Array[CBTypes.TurnEvent]
					_assert(_has_event(esc_evs, CBTypes.EventType.ARENA_COMPRESSED), "Escape step must still execute COMPRESS_ARENA")
					_assert(_has_event(esc_evs, CBTypes.EventType.CLOSE_CALL), "Stepping off crush bridge in time must emit CLOSE_CALL")
					_assert(seq3.state.player_hp == hp_pre_e, "Stepping off crush bridge in time must deal 0 damage")


func _pick_smart_step(state: CBWorldState, visit_counts: Dictionary) -> Vector2i:
	var target: Vector2i = state.active_goal_pos if state.grid.has(state.active_goal_pos) else CBForestBuilder.find_frontier_cell(state)
	var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, state.player_pos, target)
	var danger_cells: Array[Vector2i] = []
	if state.pending_lich_move != null:
		if (
			state.pending_lich_move.move == CBTypes.LichMove.PUSH_TREE
			or state.pending_lich_move.move == CBTypes.LichMove.TEAR_ARENA
			or state.pending_lich_move.move == CBTypes.LichMove.COMPRESS_ARENA
			or state.pending_lich_move.move == CBTypes.LichMove.SPLIT_TEAR
		):
			danger_cells.append_array(state.pending_lich_move.preview_cells)
		elif state.pending_lich_move.move == CBTypes.LichMove.SHIFT_ROW or state.pending_lich_move.move == CBTypes.LichMove.COMPOSITE_ACT:
			var p_danger: Array = state.pending_lich_move.params.get("danger_cells", [])
			for pd_v: Variant in p_danger:
				danger_cells.append(pd_v as Vector2i)
			if state.pending_lich_move.move == CBTypes.LichMove.SHIFT_ROW and bool(state.pending_lich_move.params.get("carry_actors", true)):
				var horiz_b: bool = (state.pending_lich_move.dir.x != 0)
				for pc: Vector2i in state.pending_lich_move.preview_cells:
					var perp_b: int = pc.y if horiz_b else pc.x
					var ldir_b: Vector2i = CBLichAbilities.get_lane_dir(state.pending_lich_move, perp_b)
					if not state.grid.has(pc + ldir_b) and not danger_cells.has(pc):
						danger_cells.append(pc)
	for key: Variant in state.grid.keys():
		if int(state.grid[key]) == int(CBTypes.TileType.SPIKE_TRAP):
			danger_cells.append(key as Vector2i)
	for b_key: Variant in state.primed_blasts.keys():
		var bc: Vector2i = b_key as Vector2i
		if int(state.primed_blasts[b_key]) <= 1:
			danger_cells.append(bc)
			for bd: Vector2i in CBTypes.DIRS:
				danger_cells.append(bc + bd)
	for en_d: CBTypes.EnemyState in state.enemies:
		if en_d.has_telegraph:
			if en_d.archetype == CBTypes.EnemyArchetype.CHARGER or en_d.archetype == CBTypes.EnemyArchetype.SENTINEL:
				danger_cells.append_array(en_d.telegraph_cells)
			else:
				danger_cells.append(en_d.telegraph_target)

	if not danger_cells.is_empty():
		var safe_grid: Dictionary = state.clone_grid()
		for dc: Vector2i in danger_cells:
			if dc != state.player_pos and dc != target:
				safe_grid[dc] = int(CBTypes.TileType.WALL)
		var safe_path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(safe_grid, state.player_pos, target)
		if safe_path.size() >= 2 and int(visit_counts.get(safe_path[1], 0)) < 3:
			return safe_path[1]

	if path.size() >= 2:
		if not danger_cells.has(path[1]) or int(visit_counts.get(path[1], 0)) >= 3:
			return path[1]

	var best_cell: Vector2i = state.player_pos
	var best_score: int = 999999
	for d: Vector2i in CBTypes.DIRS:
		var alt: Vector2i = state.player_pos + d
		if not state.is_walkable(alt):
			continue
		var danger_pen: int = 50 if danger_cells.has(alt) else 0
		var score: int = CBTypes.manhattan(alt, target) + int(visit_counts.get(alt, 0)) * 5 + danger_pen
		if score < best_score:
			best_score = score
			best_cell = alt
	return best_cell


func _test_shift_resilience_on_window_shift() -> void:
	# Pending SHIFT_ROW must NOT cancel when player steps and scrolls the sliding window (1+ outer tiles crumble/grow)
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 901)
	seq.debug_jump_to_castle()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20

	# Ensure clear floor around player so stepping +Y outside deadzone scrolls the window
	seq.state.player_pos = Vector2i(0, 2)
	seq.state.window_center = Vector2i(0, 0)
	seq.state.active_goal_pos = Vector2i(0, -10)
	seq.state.set_tile(Vector2i(0, 2), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(0, 3), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(0, 1), int(CBTypes.TileType.TREE))

	var shift_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(
		seq.state,
		{
			"dir": Vector2i(1, 0),
			"lane_lines": [1, 2],
			"distance": 1,
			"carry_actors": true,
			"require_interesting": false,
		}
	)
	_assert(shift_mv != null, "Castle shift setup must produce pending SHIFT_ROW")
	if shift_mv == null:
		return
	seq.state.pending_lich_move = shift_mv
	var prev_center: Vector2i = seq.state.window_center

	# Verify resync_pending_move_for_grid on horizontal SHIFT_ROW while X window scrolls
	var seq2 := CBGameSequencer.new()
	seq2.start_new_game(CBPacingProfile.create_on_game(), 902)
	seq2.debug_jump_to_castle()
	seq2.state.enemies.clear()
	seq2.state.lich_cooldown = 20
	seq2.state.player_pos = Vector2i(0, 0)
	seq2.state.window_center = Vector2i(0, 0)
	seq2.state.has_active_goal = false
	for k_clear: Variant in seq2.state.grid.keys():
		var p_cl: Vector2i = k_clear as Vector2i
		if CBLichAbilities.is_goal_tile(seq2.state.get_tile(p_cl)) or p_cl.y == 0 or p_cl.y == 1:
			seq2.state.set_tile(p_cl, int(CBTypes.TileType.FLOOR))
	seq2.state.set_tile(Vector2i(-2, 1), int(CBTypes.TileType.TREE))

	var horiz_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(
		seq2.state,
		{
			"dir": Vector2i(1, 0),
			"lane_lines": [0, 1],
			"distance": 1,
			"carry_actors": true,
			"require_interesting": false,
		}
	)
	_assert(horiz_mv != null, "Horizontal multi-row SHIFT_ROW must build on Castle grid")
	if horiz_mv == null:
		return
	seq2.state.player_pos = Vector2i(2, 0)
	seq2.state.window_center = Vector2i(2, 0)
	seq2.state.pending_lich_move = horiz_mv
	var sync_res: Dictionary = CBForestBuilder.sync_window_around_center(seq2.state, seq2.pacing, 902)
	var crumbled: Array[Vector2i] = sync_res["crumbled"] as Array[Vector2i]
	_assert(not crumbled.is_empty(), "Window scroll past deadzone must crumble outer blocks")
	_assert(seq2.state.pending_lich_move != null and seq2.state.pending_lich_move.move == CBTypes.LichMove.SHIFT_ROW, "Pending SHIFT_ROW must survive window crumble via live resync")
	if seq2.state.pending_lich_move != null:
		for c_r: Vector2i in seq2.state.pending_lich_move.preview_cells:
			_assert(seq2.state.grid.has(c_r), "Resynced SHIFT_ROW preview cells must all exist on live grid")
			_assert(not crumbled.has(c_r), "Resynced SHIFT_ROW must not include crumbled blocks")

	# Also verify full turn execution after stepping beyond deadzone
	var step_ev: Dictionary = seq.step_direction(Vector2i(0, 1))
	var evs: Array[CBTypes.TurnEvent] = step_ev["events"] as Array[CBTypes.TurnEvent]
	_assert(seq.state.window_center != prev_center, "Window center must advance on outer step")
	_assert(_has_event(evs, CBTypes.EventType.ROW_SHIFTED), "Pending SHIFT_ROW must execute after window scroll instead of cancelling")
	var d_bfs: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_bfs.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Resynced shifted arena must keep 1-component BFS")


func _test_cunning_shift_variations_and_5_row_wave() -> void:
	# 1. Rug-Pull (carry_actors=false, distance=2): tree 2 tiles behind stationary player sweeps through & hits player without moving player
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 903)
	seq.debug_jump_to_castle()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	seq.state.player_pos = Vector2i(0, 1)
	seq.state.window_center = Vector2i(0, 1)
	seq.state.active_goal_pos = Vector2i(0, -10)
	for x: int in range(-3, 4):
		seq.state.set_tile(Vector2i(x, 0), int(CBTypes.TileType.FLOOR))
		seq.state.set_tile(Vector2i(x, 1), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(1, 1), int(CBTypes.TileType.FLOOR))

	var rug_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(
		seq.state,
		{
			"dir": Vector2i(1, 0),
			"lane_lines": [0],
			"distance": 2,
			"carry_actors": false,
			"require_threat": true,
		}
	)
	_assert(rug_mv != null, "Rug-Pull dist=2 across TREE must build cleanly")
	if rug_mv != null:
		var dc_arr: Array = rug_mv.params.get("danger_cells", [])
		_assert(dc_arr.has(Vector2i(0, 0)), "Rug-Pull danger_cells must mark Vector2i(0,0) swept by (-2,0) TREE at distance=2")
		seq.state.pending_lich_move = rug_mv
		var hp_pre: int = seq.state.player_hp
		var rug_res: Dictionary = seq.step_direction(Vector2i(0, -1))
		var rug_evs: Array[CBTypes.TurnEvent] = rug_res["events"] as Array[CBTypes.TurnEvent]
		_assert(_has_event(rug_evs, CBTypes.EventType.ROW_SHIFTED), "Rug-Pull must emit ROW_SHIFTED")
		_assert(seq.state.player_pos == Vector2i(0, 0), "Rug-Pull must keep player stationary at (0,0) instead of carrying right")
		_assert(seq.state.player_hp == hp_pre - 1, "Sweeping TREE in Rug-Pull must deal 1 HP damage to stationary player")
		_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.FLOOR), "Colliding Rug-Pull TREE must shatter to FLOOR")

	# 2. Bidirectional SHEAR pattern
	var seq_sh := CBGameSequencer.new()
	seq_sh.start_new_game(CBPacingProfile.create_on_game(), 904)
	seq_sh.debug_jump_to_castle()
	seq_sh.state.enemies.clear()
	seq_sh.state.lich_cooldown = 20
	seq_sh.state.player_pos = Vector2i(0, 1)
	seq_sh.state.window_center = Vector2i(0, 1)
	seq_sh.state.active_goal_pos = Vector2i(0, -10)
	for y_s: int in range(-1, 3):
		for x_s: int in range(-2, 3):
			seq_sh.state.set_tile(Vector2i(x_s, y_s), int(CBTypes.TileType.FLOOR))
	var shear_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(
		seq_sh.state,
		{
			"dir": Vector2i(1, 0),
			"lane_lines": [0, 1],
			"pattern": "SHEAR",
			"distance": 1,
			"carry_actors": true,
			"require_interesting": false,
		}
	)
	_assert(shear_mv != null, "SHEAR pattern must build cleanly")
	if shear_mv != null:
		var ldirs: Dictionary = shear_mv.params.get("lane_dirs", {})
		_assert(ldirs[0] == Vector2i(1, 0) and ldirs[1] == Vector2i(-1, 0), "SHEAR must alternate +dir and -dir across lanes")
		seq_sh.state.pending_lich_move = shear_mv
		seq_sh.step_direction(Vector2i(0, 1))
		_assert(seq_sh.state.player_pos == Vector2i(0, 2), "Player on y=2 outside shear rows remains intact; shear executes cleanly")
		var d_sh: Dictionary = CBForestBuilder.bfs_distances(seq_sh.state.grid, seq_sh.state.player_pos)
		_assert(d_sh.size() == CBForestBuilder.count_passable_cells(seq_sh.state.grid), "SHEAR execution must preserve 1-component BFS")

	# 3. 5-Row EXPAND_5 Wave ([0] -> [-1,+1] -> [-2,+2]) via build_shift_wave & queued_lich_moves
	var seq_w := CBGameSequencer.new()
	seq_w.start_new_game(CBPacingProfile.create_on_game(), 905)
	seq_w.debug_jump_to_castle()
	seq_w.state.enemies.clear()
	seq_w.state.lich_cooldown = 20
	seq_w.state.active_goal_pos = Vector2i(12, 0)
	for wy: int in range(-4, 5):
		for wx: int in range(-3, 4):
			seq_w.state.set_tile(Vector2i(wx, wy), int(CBTypes.TileType.FLOOR))
	seq_w.state.player_pos = Vector2i(0, 0)
	seq_w.state.window_center = Vector2i(0, 0)
	var wave: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_shift_wave(
		seq_w.state,
		{"preset": "EXPAND_5", "dir": Vector2i(1, 0), "center_line": 0, "distance": 1}
	)
	_assert(wave.size() == 3, "EXPAND_5 wave must produce 3 progressive shift stages")
	if wave.size() == 3:
		_assert((wave[0].params.get("lane_lines", []) as Array).size() == 1, "Wave step 0 owns center row (1 line)")
		_assert((wave[1].params.get("lane_lines", []) as Array).size() == 2, "Wave step 1 owns [-1, +1] flank rows (2 lines)")
		_assert((wave[2].params.get("lane_lines", []) as Array).size() == 2, "Wave step 2 owns [-2, +2] outer rows (2 lines)")
		seq_w.state.pending_lich_move = wave[0]
		seq_w.state.queued_lich_moves = [wave[1], wave[2]]
		var w_shifts: int = 0
		for _wt: int in range(4):
			var wres: Dictionary = seq_w.step_direction(Vector2i(0, 1) if (_wt % 2 == 0) else Vector2i(0, -1))
			if _has_event(wres["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ROW_SHIFTED):
				w_shifts += 1
		_assert(w_shifts == 3, "Queued EXPAND_5 wave must execute all 3 stages sequentially, got %d" % w_shifts)


func _test_variable_width_tear_partial_compress_and_ability_api() -> void:
	# 1. Variable width (gap_width=3) TEAR_ARENA + progressive (steps=1 -> remaining) COMPRESS_ARENA
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 906)
	seq.debug_jump_to_dungeon()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20

	var mv_w3: CBTypes.PendingLichMove = CBLichAbilities.build_tear(
		seq.state,
		{"gap_width": 3, "bridge_count": 2, "bridge_traps": true, "jagged": true}
	)
	_assert(mv_w3 != null, "Wide Dungeon arena must support gap_width=3 TEAR_ARENA")
	if mv_w3 != null:
		_assert(int(mv_w3.params.get("gap_width", 1)) == 3, "TEAR_ARENA params must record gap_width=3")
		_assert(mv_w3.bridge_cells.size() >= 3, "Width-3 bridge strip must contain at least 3 bridge cells")
		seq.state.pending_lich_move = mv_w3
		var safe_d := Vector2i.ZERO
		for d: Vector2i in CBTypes.DIRS:
			var cand: Vector2i = seq.state.player_pos + d
			if seq.state.is_walkable(cand) and not mv_w3.preview_cells.has(cand) and not mv_w3.bridge_cells.has(cand):
				safe_d = d
				break
		if safe_d == Vector2i.ZERO:
			for d_fb: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d_fb):
					safe_d = d_fb
					break
		seq.step_direction(safe_d)
		_assert(seq.state.chasm_active and seq.state.chasm_gap_width == 3, "Executed gap_width=3 tear must set state.chasm_gap_width == 3")
		var d_w3: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
		_assert(d_w3.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Width-3 tear must remain 1-component BFS across bridges")

		# Progressive 1-step squeeze (3 -> 2)
		var comp_1: CBTypes.PendingLichMove = CBLichAbilities.build_compress(seq.state, {"steps": 1})
		_assert(comp_1 != null and int(comp_1.params.get("steps", 0)) == 1, "Width-3 chasm must support steps=1 partial COMPRESS_ARENA")
		if comp_1 != null:
			seq.state.pending_lich_move = comp_1
			for d2: Vector2i in CBTypes.DIRS:
				var c2: Vector2i = seq.state.player_pos + d2
				if seq.state.is_walkable(c2) and not comp_1.preview_cells.has(c2):
					seq.step_direction(d2)
					break
			_assert(seq.state.chasm_active and seq.state.chasm_gap_width == 2, "Partial steps=1 compress must narrow chasm_gap_width from 3 to 2 while keeping chasm active")

			# Full close of remaining 2 tiles
			var comp_full: CBTypes.PendingLichMove = CBLichAbilities.build_compress(seq.state, {"steps": 0})
			_assert(comp_full != null, "Remaining width-2 chasm must allow full COMPRESS_ARENA")
			if comp_full != null:
				seq.state.pending_lich_move = comp_full
				for d3: Vector2i in CBTypes.DIRS:
					var c3: Vector2i = seq.state.player_pos + d3
					if seq.state.is_walkable(c3) and not comp_full.preview_cells.has(c3):
						seq.step_direction(d3)
						break
				_assert(not seq.state.chasm_active, "Final COMPRESS_ARENA must close chasm completely")

	# 2. Parameterized builder API sanity (push, trap, summon with archetype, swap)
	var seq_api := CBGameSequencer.new()
	seq_api.start_new_game(CBPacingProfile.create_on_game(), 907)
	seq_api.debug_skip_tutorial()
	seq_api.state.enemies.clear()
	seq_api.state.set_tile(seq_api.state.player_pos + Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq_api.state.set_tile(seq_api.state.player_pos + Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	seq_api.state.set_tile(seq_api.state.player_pos + Vector2i(0, 2), int(CBTypes.TileType.FLOOR))

	var p_mv: CBTypes.PendingLichMove = CBLichAbilities.build_push_tree(
		seq_api.state,
		{"tree_pos": seq_api.state.player_pos + Vector2i(2, 0), "slide_dir": Vector2i(-1, 0), "max_slide": 2}
	)
	_assert(p_mv != null and p_mv.move == CBTypes.LichMove.PUSH_TREE, "build_push_tree must build parameterized PUSH_TREE")

	var t_mv: CBTypes.PendingLichMove = CBLichAbilities.build_trap(
		seq_api.state,
		{"kind": "BLAST", "cell": seq_api.state.player_pos + Vector2i(0, 2), "fuse": 3}
	)
	_assert(t_mv != null and t_mv.move == CBTypes.LichMove.COMPLEX_TRAP and int(t_mv.params.get("fuse", 0)) == 3, "build_trap('BLAST') must build COMPLEX_TRAP with fuse param")

	var s_mv: CBTypes.PendingLichMove = CBLichAbilities.build_summon(
		seq_api.state,
		{"cell": seq_api.state.player_pos + Vector2i(1, 0), "archetype": int(CBTypes.EnemyArchetype.LEAPER)}
	)
	_assert(s_mv != null and int(s_mv.params.get("archetype", -1)) == int(CBTypes.EnemyArchetype.LEAPER), "build_summon must preserve explicit archetype")


func _test_lich_mind_embedding_stress_and_no_spam() -> void:
	# 1. Boldness scales across biomes; high stress / low HP pushes OBSERVE (prevents spamming)
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 910)
	seq.debug_skip_tutorial()
	var forest_bold: float = seq.state.mind.boldness
	seq.debug_jump_to_castle()
	var castle_bold: float = seq.state.mind.boldness
	seq.debug_jump_to_dungeon()
	var dungeon_bold: float = seq.state.mind.boldness
	_assert(forest_bold < castle_bold and castle_bold < dungeon_bold, "Lich boldness must grow Forest < Castle < Dungeon")

	# Simulate 4 rush steps toward goal -> intent should detect RUSH and predict path probability > 0.2
	seq.start_new_game(CBPacingProfile.create_on_game(), 911)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	for _s: int in range(4):
		var target: Vector2i = seq.state.active_goal_pos if seq.state.grid.has(seq.state.active_goal_pos) else CBForestBuilder.find_frontier_cell(seq.state)
		var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(seq.state.grid, seq.state.player_pos, target)
		if path.size() >= 2:
			seq.step_direction(path[1] - seq.state.player_pos)
	var probs: Dictionary = seq.state.mind.predict_player_next_probs(seq.state)
	_assert(not probs.is_empty(), "predict_player_next_probs must score walkable neighbor steps")
	_assert(seq.state.mind.format_debug_summary(seq.state).find("Mood=") != -1, "format_debug_summary must render structured telemetry")

	# Low HP + recent damage + active enemies -> Mind suppresses spam and chooses OBSERVE or non-lethal MERCY_TEST
	seq.state.player_hp = 1
	seq.state.lich_cooldown = 0
	seq.state.mind.recent_damage_turns = 3
	seq.state.mind.stress = 0.92
	seq.state.mind.boredom = 0.0
	seq.state.mind._update_mood(seq.state)
	_assert(seq.state.mind.mood == CBLichMind.Mood.MERCY_TEST, "1 HP + high recent damage must trigger MERCY_TEST")
	var tv_mercy: Array[float] = seq.state.mind.compute_target_vector(seq.state)
	_assert(tv_mercy[5] > tv_mercy[0], "MERCY_TEST + high stress must favor give_space over direct_threat")

	# High stress with normal HP -> OBSERVE wins so Lich does not spam
	seq.state.player_hp = 4
	seq.state.mind.stress = 0.95
	seq.state.mind.boredom = 0.0
	seq.state.turns_since_lich = 0
	seq.state.last_lich_move = CBTypes.LichMove.PUSH_TREE
	seq.state.turns_since_progress = 0
	seq.state.mind._update_mood(seq.state)
	var pause_mv: CBTypes.PendingLichMove = seq.state.mind.decide_next_move(seq.state, seq.pacing)
	_assert(seq.state.mind.last_chosen_label == "OBSERVE" and pause_mv == null, "Extreme stress on normal HP must make OBSERVE win to avoid spam")

	# Event trigger (BEACON_CLAIMED) in Dungeon with low stress -> CATASTROPHE mood boosts spectacle
	seq.debug_jump_to_dungeon()
	seq.state.enemies.clear()
	seq.state.mind.stress = 0.1
	seq.state.mind.observe_turn(seq.state, [CBTypes.TurnEvent.new(CBTypes.EventType.BEACON_CLAIMED)])
	_assert(seq.state.mind.mood == CBLichMind.Mood.CATASTROPHE, "BEACON_CLAIMED event trigger in Dungeon must enter CATASTROPHE")


func _test_act1_forest_wall_composite_and_act2_split_gambits() -> void:
	# 1. Act 1 FOREST_WALL simultaneous multi-swap composite gambit
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 912)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	seq.state.player_pos = Vector2i(-2, 0)
	seq.state.window_center = Vector2i(-1, 0)
	seq.state.active_goal_pos = Vector2i(4, 0)
	seq.state.has_active_goal = true
	for y_f: int in range(-2, 3):
		for x_f: int in range(-3, 4):
			seq.state.set_tile(Vector2i(x_f, y_f), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-3, -2), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(-3, 2), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(2, -2), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(4, 0), int(CBTypes.TileType.FOREST_BEACON))

	var fw_mv: CBTypes.PendingLichMove = CBLichAbilities.build_forest_wall_prank(seq.state)
	_assert(fw_mv != null and fw_mv.move == CBTypes.LichMove.COMPOSITE_ACT, "Act 1 must build FOREST_WALL COMPOSITE_ACT gambit")
	if fw_mv != null:
		seq.state.pending_lich_move = fw_mv
		var fw_res: Dictionary = seq.step_direction(Vector2i(0, 1))
		var fw_evs: Array[CBTypes.TurnEvent] = fw_res["events"] as Array[CBTypes.TurnEvent]
		var swap_hits: int = 0
		for ev: CBTypes.TurnEvent in fw_evs:
			if ev.type == CBTypes.EventType.SWAP_EXECUTED:
				swap_hits += 1
		_assert(swap_hits >= 2, "FOREST_WALL composite must execute >= 2 simultaneous SWAP_EXECUTED events, got %d" % swap_hits)
		var d_fw: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
		_assert(d_fw.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "FOREST_WALL must keep 1-component BFS")

	# 2. Act 2 SPLIT_TEAR: pulling two halves apart from center creates 2-tile chasm + bridges
	var seq_sp := CBGameSequencer.new()
	seq_sp.start_new_game(CBPacingProfile.create_on_game(), 913)
	seq_sp.debug_jump_to_castle()
	seq_sp.state.enemies.clear()
	seq_sp.state.lich_cooldown = 20
	seq_sp.state.has_active_goal = false
	for k_g: Variant in seq_sp.state.grid.keys():
		var pg: Vector2i = k_g as Vector2i
		if CBLichAbilities.is_goal_tile(seq_sp.state.get_tile(pg)):
			seq_sp.state.set_tile(pg, int(CBTypes.TileType.FLOOR))

	var sp_mv: CBTypes.PendingLichMove = CBLichAbilities.build_split_tear(seq_sp.state, {"axis": 0, "bridge_count": 2})
	_assert(sp_mv != null and sp_mv.move == CBTypes.LichMove.SPLIT_TEAR, "Act 2 must build SPLIT_TEAR moving two halves apart")
	if sp_mv != null:
		seq_sp.state.pending_lich_move = sp_mv
		var safe_sd := Vector2i.ZERO
		for d: Vector2i in CBTypes.DIRS:
			if seq_sp.state.is_walkable(seq_sp.state.player_pos + d):
				safe_sd = d
				break
		var sp_res: Dictionary = seq_sp.step_direction(safe_sd)
		var sp_evs: Array[CBTypes.TurnEvent] = sp_res["events"] as Array[CBTypes.TurnEvent]
		_assert(_has_event(sp_evs, CBTypes.EventType.ARENA_SPLIT), "SPLIT_TEAR must emit ARENA_SPLIT")
		_assert(seq_sp.state.chasm_active and seq_sp.state.chasm_gap_width == 2, "SPLIT_TEAR must open 2-tile chasm")
		var d_sp: Dictionary = CBForestBuilder.bfs_distances(seq_sp.state.grid, seq_sp.state.player_pos)
		_assert(d_sp.size() == CBForestBuilder.count_passable_cells(seq_sp.state.grid), "SPLIT_TEAR arena must preserve 1-component BFS")

	# 3. Act 2 CROSS_SPLIT gambit (vertical SPLIT dist=2 followed by horizontal SPLIT dist=2)
	var seq_cs := CBGameSequencer.new()
	seq_cs.start_new_game(CBPacingProfile.create_on_game(), 914)
	seq_cs.debug_jump_to_castle()
	seq_cs.state.enemies.clear()
	seq_cs.state.lich_cooldown = 20
	seq_cs.state.has_active_goal = false
	for k_c: Variant in seq_cs.state.grid.keys():
		var pc: Vector2i = k_c as Vector2i
		seq_cs.state.set_tile(pc, int(CBTypes.TileType.FLOOR))
	var cross_w: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_castle_cross_split_gambit(seq_cs.state, {"distance": 2})
	_assert(cross_w.size() == 2, "CROSS_SPLIT gambit must return 2 sequential half-split stages")
	if cross_w.size() == 2:
		seq_cs.state.pending_lich_move = cross_w[0]
		seq_cs.state.queued_lich_moves = [cross_w[1]]
		var cross_shifts: int = 0
		for _t_cs: int in range(3):
			var cs_r: Dictionary = seq_cs.step_direction(Vector2i(1, 0) if (_t_cs % 2 == 0) else Vector2i(-1, 0))
			if _has_event(cs_r["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ROW_SHIFTED):
				cross_shifts += 1
		_assert(cross_shifts == 2, "CROSS_SPLIT gambit must execute both vertical & horizontal half-splits, got %d" % cross_shifts)


func _test_act3_guard_room_and_abyss_cascade_restore() -> void:
	# 1. Act 3 GUARD_ROOM: pillars placed around path + SENTINEL summoned inside
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 915)
	seq.debug_jump_to_dungeon()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	seq.state.player_pos = Vector2i(-3, 0)
	seq.state.window_center = Vector2i(-2, 0)
	seq.state.active_goal_pos = Vector2i(3, 0)
	seq.state.has_active_goal = true
	for y_d: int in range(-3, 4):
		for x_d: int in range(-4, 5):
			seq.state.set_tile(Vector2i(x_d, y_d), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(3, 0), int(CBTypes.TileType.FOREST_BEACON))
	seq.state.set_tile(Vector2i(-3, -3), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(-3, 3), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(3, -3), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(3, 3), int(CBTypes.TileType.TREE))

	var room_mv: CBTypes.PendingLichMove = CBLichAbilities.build_dungeon_guard_room(seq.state)
	_assert(room_mv != null and room_mv.move == CBTypes.LichMove.COMPOSITE_ACT, "Act 3 must build GUARD_ROOM COMPOSITE_ACT")
	if room_mv != null:
		seq.state.pending_lich_move = room_mv
		var r_res: Dictionary = seq.step_direction(Vector2i(0, 1))
		var r_evs: Array[CBTypes.TurnEvent] = r_res["events"] as Array[CBTypes.TurnEvent]
		_assert(_has_event(r_evs, CBTypes.EventType.SWAP_EXECUTED) and _has_event(r_evs, CBTypes.EventType.ENEMY_SUMMONED), "GUARD_ROOM must create walls (SWAP) and summon SENTINEL")
		_assert(not seq.state.enemies.is_empty() and seq.state.enemies[0].archetype == CBTypes.EnemyArchetype.SENTINEL, "GUARD_ROOM must summon SENTINEL inside walled chamber")
		var d_gr: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
		_assert(d_gr.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "GUARD_ROOM must preserve 1-component BFS")

	# 2. Act 3 ABYSS_CASCADE: tear (w=1) -> expand (1->3) -> (3->5 if wide) -> compress & restore window size
	var seq_ab := CBGameSequencer.new()
	seq_ab.start_new_game(CBPacingProfile.create_on_game(), 916)
	seq_ab.debug_jump_to_dungeon()
	seq_ab.state.enemies.clear()
	seq_ab.state.lich_cooldown = 20
	seq_ab.state.has_active_goal = false
	for k_a: Variant in seq_ab.state.grid.keys():
		var pa: Vector2i = k_a as Vector2i
		seq_ab.state.set_tile(pa, int(CBTypes.TileType.FLOOR))

	var base_tiles: int = seq_ab.state.grid.size()
	var casc: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_dungeon_abyss_cascade(seq_ab.state)
	_assert(casc.size() == 4, "ABYSS_CASCADE must queue 4 stages (tear -> expand -> expand -> compress_restore)")
	if casc.size() == 4:
		seq_ab.state.pending_lich_move = casc[0]
		seq_ab.state.queued_lich_moves = [casc[1], casc[2], casc[3]]
		var max_w_seen: int = 0
		var min_grid_size: int = base_tiles
		var saw_compress: bool = false
		for _step_ab: int in range(6):
			var ab_step_dir := Vector2i.ZERO
			for da: Vector2i in CBTypes.DIRS:
				var ca: Vector2i = seq_ab.state.player_pos + da
				if (
					seq_ab.state.is_walkable(ca)
					and (seq_ab.state.pending_lich_move == null or not seq_ab.state.pending_lich_move.preview_cells.has(ca))
				):
					ab_step_dir = da
					break
			if ab_step_dir == Vector2i.ZERO:
				break
			min_grid_size = mini(min_grid_size, seq_ab.state.grid.size())
			var ab_res: Dictionary = seq_ab.step_direction(ab_step_dir)
			var ab_evs: Array[CBTypes.TurnEvent] = ab_res["events"] as Array[CBTypes.TurnEvent]
			if seq_ab.state.chasm_active:
				max_w_seen = maxi(max_w_seen, seq_ab.state.chasm_gap_width)
			if _has_event(ab_evs, CBTypes.EventType.ARENA_COMPRESSED):
				saw_compress = true
				break
		_assert(max_w_seen >= 3, "ABYSS_CASCADE must widen chasm progressively to >= 3, got %d" % max_w_seen)
		_assert(saw_compress, "ABYSS_CASCADE must finish with COMPRESS_ARENA")
		_assert(not seq_ab.state.chasm_active, "Final cascade compress must clear chasm_active")
		_assert(seq_ab.state.grid.size() > min_grid_size and seq_ab.state.grid.size() >= int(float(base_tiles) * 0.85), "COMPRESS_AND_RESTORE must regrow arena window size (%d vs min %d, base %d)" % [seq_ab.state.grid.size(), min_grid_size, base_tiles])


func _test_window_crumble_after_lich_execution() -> void:
	# Stepping past deadzone must NOT crumble distant blocks BEFORE the Lich executes its pending move;
	# Lich executes first (Phase 3), then distant blocks crumble (Phase 3.5).
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 917)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(1, 0)
	for x: int in range(-3, 4):
		seq.state.set_tile(Vector2i(x, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-3, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.FLOOR))

	# Pending SWAP_BLOCKS targets (-3, 0) which will crumble once window_center shifts to (2, 0)
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL,
		Vector2i(-3, 0),
		Vector2i(0, 0),
		Vector2i.ZERO,
		[Vector2i(-3, 0), Vector2i(0, 0)]
	)
	var res: Dictionary = seq.step_direction(Vector2i(1, 0)) # x=2 > deadzone=1 -> window shifts +2 AFTER Lich acts
	var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(evs, CBTypes.EventType.SWAP_EXECUTED), "Pending SWAP_BLOCKS targeting distant edge must execute BEFORE distant blocks crumble")
	_assert(_has_event(evs, CBTypes.EventType.TILES_CRUMBLED), "Distant blocks must still crumble in Phase 3.5 after Lich action")
	_assert(seq.state.window_center == Vector2i(2, 0), "Window center must advance to (2, 0) in Phase 3.5")
	_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.TREE), "Swapped TREE must remain at (0, 0) after distant (-3, 0) crumbles")
	var d_bfs: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_bfs.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Post-Phase-3.5 arena must preserve 1-component BFS")


func _test_composite_partial_and_abort_cooldown() -> void:
	# 1. Vacated-line safety check: PUSH_TREE inside COMPOSITE_ACT must not seal an adjacent coffin when player vacates push line
	var seq_vac := CBGameSequencer.new()
	seq_vac.start_new_game(CBPacingProfile.create_on_game(), 918)
	seq_vac.debug_skip_tutorial()
	seq_vac.state.enemies.clear()
	seq_vac.state.has_active_goal = false
	seq_vac.state.grid.clear()
	for y_v: int in range(-2, 3):
		for x_v: int in range(-2, 4):
			seq_vac.state.set_tile(Vector2i(x_v, y_v), int(CBTypes.TileType.FLOOR))
	seq_vac.state.player_pos = Vector2i(0, 1)
	seq_vac.state.window_center = Vector2i(0, 0)
	for tree_v: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-2, 1), Vector2i(3, -1)]:
		seq_vac.state.set_tile(tree_v, int(CBTypes.TileType.TREE))

	var vac_swap := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		Vector2i(3, -1),
		Vector2i(1, 0),
		Vector2i.ZERO,
		[Vector2i(3, -1), Vector2i(1, 0)]
	)
	var vac_push := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		Vector2i(-2, 1),
		Vector2i(-1, 1),
		Vector2i(1, 0),
		[Vector2i(-1, 1)],
		false
	)
	vac_push.params = {"max_slide": 4}
	var vac_comp := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.COMPOSITE_ACT,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		vac_swap.target_a,
		vac_push.target_b,
		vac_push.dir,
		[Vector2i(3, -1), Vector2i(1, 0), Vector2i(-1, 1)]
	)
	vac_comp.params = {"sub_moves": [vac_swap, vac_push], "label": "FOREST_WALL_PUSH"}
	_assert(not CBLichCausality.is_move_connectivity_safe(seq_vac.state, vac_comp), "COMPOSITE_ACT must reject PUSH_TREE that seals (0, 0) coffin if player vacates (0, 1)")

	# 2. Partial execution fallback: safe sub-move executes, unsafe sealing sub-move is skipped cleanly
	var seq_part := CBGameSequencer.new()
	seq_part.start_new_game(CBPacingProfile.create_on_game(), 919)
	seq_part.debug_skip_tutorial()
	seq_part.state.enemies.clear()
	seq_part.state.has_active_goal = false
	seq_part.state.grid.clear()
	for y_p: int in range(-2, 3):
		for x_p: int in range(-2, 4):
			seq_part.state.set_tile(Vector2i(x_p, y_p), int(CBTypes.TileType.FLOOR))
	seq_part.state.player_pos = Vector2i(0, 0)
	seq_part.state.window_center = Vector2i(0, 0)
	for tree_p: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(3, 0), Vector2i(3, 1)]:
		seq_part.state.set_tile(tree_p, int(CBTypes.TileType.TREE))

	var safe_sub := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		Vector2i(3, 0),
		Vector2i(2, 1),
		Vector2i.ZERO,
		[Vector2i(3, 0), Vector2i(2, 1)]
	)
	var unsafe_sub := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		Vector2i(3, 1),
		Vector2i(1, 0),
		Vector2i.ZERO,
		[Vector2i(3, 1), Vector2i(1, 0)]
	)
	var partial_comp := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.COMPOSITE_ACT,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		safe_sub.target_a,
		unsafe_sub.target_b,
		Vector2i.ZERO,
		[Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 1), Vector2i(1, 0)]
	)
	partial_comp.params = {"sub_moves": [safe_sub, unsafe_sub], "label": "FOREST_WALL"}
	var part_events: Array[CBTypes.TurnEvent] = []
	var shifted_dummy: Dictionary = {}
	var blasts_dummy: Dictionary = {}
	CBTurnResolver._execute_composite_act(seq_part.state, partial_comp, seq_part.pacing, part_events, null, shifted_dummy, blasts_dummy)
	var part_swaps: int = 0
	for ev_p: CBTypes.TurnEvent in part_events:
		if ev_p.type == CBTypes.EventType.SWAP_EXECUTED:
			part_swaps += 1
	_assert(part_swaps == 1, "Partial COMPOSITE_ACT must execute safe sub-move (1 swap) and skip unsafe sealing sub-move, got %d" % part_swaps)
	_assert(seq_part.state.get_tile(Vector2i(2, 1)) == int(CBTypes.TileType.TREE), "Safe SWAP_BLOCKS sub-move must place TREE at (2, 1)")
	_assert(seq_part.state.get_tile(Vector2i(1, 0)) == int(CBTypes.TileType.FLOOR), "Unsafe sealing SWAP_BLOCKS sub-move must leave (1, 0) open")
	var d_part: Dictionary = CBForestBuilder.bfs_distances(seq_part.state.grid, seq_part.state.player_pos)
	_assert(d_part.size() == CBForestBuilder.count_passable_cells(seq_part.state.grid), "Partial composite must preserve 1-component BFS")

	# 3. Aborted-action memory & cooldown in CBLichMind
	var seq_ab := CBGameSequencer.new()
	seq_ab.start_new_game(CBPacingProfile.create_on_game(), 920)
	seq_ab.debug_skip_tutorial()
	seq_ab.state.turns_since_lich = 0
	seq_ab.state.mind.last_chosen_label = "FOREST_WALL_GAMBIT"
	var empty_events: Array[CBTypes.TurnEvent] = []
	seq_ab.state.mind.observe_turn(seq_ab.state, empty_events)
	_assert(seq_ab.state.mind.aborted_label == "FOREST_WALL_GAMBIT", "Silent abort must record aborted_label")
	_assert(seq_ab.state.mind.aborted_cooldown == 3, "Silent abort must set aborted_cooldown=3, got %d" % seq_ab.state.mind.aborted_cooldown)
	var tvec: Array[float] = seq_ab.state.mind.compute_target_vector(seq_ab.state)
	var ab_cand: Dictionary = {
		"label": "FOREST_WALL_GAMBIT",
		"move": null,
		"vec": [0.35, 0.92, 0.75, 0.45, 0.55, 0.0],
		"reason": "multi_block_wall",
	}
	var scored_ab: Dictionary = seq_ab.state.mind._score_candidate(seq_ab.state, ab_cand, tvec, {}, 5)
	_assert(String(scored_ab["reason"]).contains("+aborted_cd"), "Aborted candidate scoring must apply +aborted_cd penalty")


func _test_input_gateway_guard() -> void:
	var gw := CBInputGateway.new()
	_assert(gw.push_dir(Vector2i(1, 0)), "Should accept first direction")
	_assert(gw.push_dir(Vector2i(0, 1)), "Buffer=1 replaces slot")
	_assert(gw.get_buffer_size() == 1, "Buffer size must never exceed 1")

	gw.flush_and_lock(0.14)
	_assert(gw.get_buffer_size() == 0, "flush_and_lock must clear buffer")
	_assert(gw.is_locked(), "flush_and_lock must lock input")
	_assert(not gw.push_dir(Vector2i(1, 0)), "Input must be ignored while guard locked")

	gw.tick(0.10)
	_assert(gw.is_locked(), "Guard must stay locked before 0.14s")
	gw.tick(0.05)
	_assert(not gw.is_locked(), "Guard must unlock after 0.14s")
	_assert(gw.push_dir(Vector2i(1, 0)), "Input must work again after unlock")
	gw.free()


func _test_sfx_player_assets() -> void:
	var sfx := CBSfxPlayer.new()
	_assert(sfx.verify_all_streams_loaded(), "All 14 WAV assets from AUDIO_MANIFEST.md must load")
	sfx.free()


func _test_scene_hud_lich_and_orphans() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_branch/contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load cleanly")
	if packed == null:
		return

	var instance: Node = packed.instantiate()
	get_root().add_child(instance)

	var hud: CBMinimalHud = instance.get_node_or_null("MinimalHud") as CBMinimalHud
	var lich: CBLichPresence3D = instance.get_node_or_null("LichPresence") as CBLichPresence3D
	var cam: Camera3D = instance.get_node_or_null("ArenaCamera") as Camera3D
	_assert(hud != null and not hud.has_bottom_toast(), "CBMinimalHud must have zero bottom toast")
	if hud != null:
		_assert(hud.toggle_mind_overlay() == true, "First F5 toggle must show mind overlay")
		_assert(hud.toggle_mind_overlay() == false, "Second F5 toggle must keep mind overlay hidden by default")
	_assert(lich != null, "CBLichPresence3D must exist in contract_main.tscn")
	_assert(cam != null and cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "ArenaCamera must use PROJECTION_ORTHOGONAL (Variant B)")

	var ctrl: CBMasterController = instance as CBMasterController
	if ctrl != null:
		ctrl._ready()
		ctrl.sequencer.debug_skip_tutorial()
		ctrl._rebuild_all(false)
		ctrl.sequencer.state.enemies.clear()
		ctrl.sequencer.state.pending_lich_move = null
		ctrl.sequencer.state.lich_cooldown = 10
		ctrl.sequencer.state.window_center = Vector2i.ZERO
		ctrl.sequencer.state.player_pos = Vector2i.ZERO
		for fx: int in range(0, 6):
			ctrl.sequencer.state.set_tile(Vector2i(fx, 0), int(CBTypes.TileType.FLOOR))
		var anchor0: Vector2 = ctrl.get_camera_anchor()
		ctrl._on_move_requested(Vector2i(1, 0))
		ctrl._on_move_requested(Vector2i(1, 0))
		_assert(ctrl.sequencer.state.window_center == Vector2i(2, 0), "Window must shift at x=2 (deadzone=1)")
		_assert(ctrl.get_camera_anchor() == anchor0, "Camera Variant B anchor must stay 100% static inside +-3.0 deadzone")
		for fx2: int in range(2, 6):
			ctrl.sequencer.state.set_tile(Vector2i(fx2, 0), int(CBTypes.TileType.FLOOR))
		ctrl.sequencer.state.pending_lich_move = null
		ctrl.sequencer.state.lich_cooldown = 10
		ctrl._on_move_requested(Vector2i(1, 0))
		ctrl._on_move_requested(Vector2i(1, 0))
		_assert(ctrl.get_camera_anchor() != anchor0, "Camera Variant B must pan after player exceeds +-3.0 deadzone")

		# Enemy & primed blast telegraphs must render even when pending_lich_move is null
		ctrl.sequencer.state.pending_lich_move = null
		var tel_en := CBTypes.EnemyState.new(991, ctrl.sequencer.state.player_pos + Vector2i(1, 0), 1, 1, CBTypes.EnemyArchetype.STALKER)
		tel_en.has_telegraph = true
		tel_en.telegraph_target = ctrl.sequencer.state.player_pos
		ctrl.sequencer.state.enemies.append(tel_en)
		ctrl.sequencer.state.primed_blasts[ctrl.sequencer.state.player_pos] = 1
		ctrl._arena_view.sync_telegraphs(ctrl.sequencer.state)
		var t_root: Node3D = ctrl._arena_view.get_node_or_null("TelegraphsRoot") as Node3D
		_assert(t_root != null and t_root.get_child_count() >= 2, "Enemy & primed blast telegraphs must render even when pending_lich_move == null")
		ctrl.sequencer.state.enemies.clear()
		ctrl.sequencer.state.primed_blasts.clear()
		ctrl._arena_view.sync_telegraphs(ctrl.sequencer.state)

	if lich != null:
		lich.sync_hands(true, Vector3(1.0, 0.2, 1.0))
		_assert(lich.current_pose == CBLichPresence3D.HandPose.POINT_TELEGRAPH, "Lich should point at active telegraph")
		lich.sync_hands(false, Vector3.ZERO)
		_assert(lich.current_pose == CBLichPresence3D.HandPose.IDLE_FLOAT, "Lich hands must reset cleanly to IDLE_FLOAT")
		lich.show_speech("Тестовая реплика")
		_assert(lich.current_speech == "Тестовая реплика", "MiSide speech must update cleanly")

	get_root().remove_child(instance)
	instance.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Expected 0 leaked orphan nodes from scene, delta=%d" % (orphans_after - orphans_before))


func _begin_live_sweep_test() -> void:
	var packed: PackedScene = ResourceLoader.load("res://contract_branch/contract_main.tscn") as PackedScene
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	if ctrl == null:
		return
	get_root().add_child(ctrl)
	_sweep_instance = ctrl
	_sweep_started = false
	_sweep_elapsed = 0.0
