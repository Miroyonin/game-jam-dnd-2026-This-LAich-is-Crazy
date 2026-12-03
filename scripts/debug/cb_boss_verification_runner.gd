extends SceneTree

## Isolated headless verification runner specifically for BOSS_SANCTUM (v1.9.0).
## Normal tests in cb_verification_runner.gd never enter the boss location.

var _failures: Array[String] = []


func _initialize() -> void:
	_test_boss_core_isolation_and_biome()
	_test_boss_arena_morpher_all_masks_bfs()
	_test_boss_countdown_and_overlapping_telegraphs()
	_test_boss_five_phases_contract_tear_order()
	_test_boss_checkpoints_phase_3_and_4()
	_test_boss_scene_orbit_tear_ending_and_return_no_orphans()
	_test_encounter_preset_json_player_and_studio_no_orphans()
	_test_camera_rotation_all_four_sides()
	_test_custom_tear_line_draw_and_terrain_arena_morph()
	_test_camera_mode_and_morph_recenter()

	if _failures.is_empty():
		print("=== CB BOSS VERIFICATION: 100% PASSED ===")
		quit(0)
	else:
		for msg: String in _failures:
			push_error("BOSS VERIFY FAIL: " + msg)
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)


func _test_boss_core_isolation_and_biome() -> void:
	var bp: CBBiomeProfile = CBBiomeProfile.for_biome(CBTypes.Biome.BOSS_SANCTUM)
	_assert(bp.implemented and bp.display_name == "ЧЕРТОГ ЛИЧА", "BOSS_SANCTUM profile must be implemented as ЧЕРТОГ ЛИЧА")
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 950, true)
	seq.debug_jump_to_boss()
	_assert(seq.state.stage == CBTypes.Stage.BOSS_FIGHT and seq.state.biome == CBTypes.Biome.BOSS_SANCTUM, "debug_jump_to_boss must enter isolated BOSS_SANCTUM")
	_assert(seq.state.rules.suspended_for_boss and seq.state.rules.signed_contracts.size() == 4, "Boss fight must suspend 4 contracts on entry")


func _test_boss_arena_morpher_all_masks_bfs() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	st.player_pos = Vector2i(0, 0)
	for mask_name: String in ["WALLED_9X9", "SHRUNK_5X5", "CROSS_4", "CORRIDOR", "OPEN_9X9"]:
		var res: Dictionary = CBBossArenaMorpher.apply_mask(st, mask_name, true)
		_assert(st.boss_arena_mask == mask_name, "Morpher must set mask %s" % mask_name)
		_assert(st.is_walkable(st.player_pos), "Player must stand on walkable cell after morph %s" % mask_name)
		var dists: Dictionary = CBForestBuilder.bfs_distances(st.grid, st.player_pos)
		_assert(dists.size() == CBForestBuilder.count_passable_cells(st.grid), "Mask %s must preserve 1-component BFS connectivity" % mask_name)
		_assert(res.has("crumbled") and res.has("grown"), "Morpher must return crumbled/grown deltas for %s" % mask_name)


func _test_boss_countdown_and_overlapping_telegraphs() -> void:
	var st := CBWorldState.new()
	var pacing := CBPacingProfile.create_on_game()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(0, 0)
	st.player_hp = 5

	var slam_a := CBTypes.PendingLichMove.new(CBTypes.LichMove.HAND_SLAM, CBTypes.CauseId.CAUSE_BOSS_PHASE, Vector2i(0, 0), Vector2i(0, 0), Vector2i.ZERO, [Vector2i(0, 0)])
	slam_a.countdown = 2
	var slam_b := CBTypes.PendingLichMove.new(CBTypes.LichMove.HAND_SLAM, CBTypes.CauseId.CAUSE_BOSS_PHASE, Vector2i(1, 0), Vector2i(1, 0), Vector2i.ZERO, [Vector2i(1, 0)])
	slam_b.countdown = 1
	st.boss_active_telegraphs = [slam_a, slam_b]

	# Step onto (1, 0): slam_b (cd=1) hits for -1 HP; slam_a ticks cd 2 -> 1 without hitting yet
	var r1: Dictionary = CBTurnResolver.resolve_move(st, Vector2i(1, 0), pacing, null)
	_assert(st.player_hp == 4, "slam_b with countdown=1 must deal 1 damage")
	_assert(bool(r1["new_dangerous_telegraph"]), "Ticking slam_a to countdown=1 must trigger Telegraph Input Guard")
	_assert(slam_a.countdown == 1, "slam_a must tick down from 2 to 1")


func _test_boss_five_phases_contract_tear_order() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 951, true)
	seq.debug_jump_to_boss()
	_assert(seq.state.rules.signed_contracts.size() == 4, "Boss must start with 4 contracts")
	var expected_titles: Array[String] = [
		seq.state.rules.signed_contracts[3].title,
		seq.state.rules.signed_contracts[2].title,
		seq.state.rules.signed_contracts[1].title,
		seq.state.rules.signed_contracts[0].title,
	]

	for p: int in range(1, 5):
		_assert(seq.state.boss_phase == p, "Expected boss phase %d" % p)
		var evs: Array[CBTypes.TurnEvent] = seq.debug_advance_boss_phase()
		var saw_tear: bool = false
		for ev: CBTypes.TurnEvent in evs:
			if ev.type == CBTypes.EventType.BOSS_CONTRACT_TORN:
				saw_tear = true
				_assert(String(ev.extra.get("title", "")) == expected_titles[p - 1], "Phase %d must tear contracts newest-to-oldest" % p)
		_assert(saw_tear, "Phase %d completion must emit BOSS_CONTRACT_TORN" % p)

	_assert(seq.state.boss_phase == 5 and seq.state.rules.signed_contracts.is_empty(), "Phase 5 must start with 0 contracts remaining")
	seq.debug_advance_boss_phase()
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE and seq.state.table_mode == "ENDING", "Completing Phase 5 must open ENDING table")


func _test_boss_checkpoints_phase_3_and_4() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 952, true)
	seq.debug_jump_to_boss()
	seq.debug_advance_boss_phase() # -> 2 (3 contracts)
	seq.debug_advance_boss_phase() # -> 3 (2 contracts, checkpoint 3)
	_assert(seq.state.boss_checkpoint_phase == 3 and seq.state.rules.signed_contracts.size() == 2, "Phase 3 must lock checkpoint 3 with 2 contracts")

	seq.state.player_hp = 0
	seq.apply_transition("BOSS_CHECKPOINT_RESPAWN")
	_assert(seq.state.boss_phase == 3 and seq.state.player_hp == seq.state.player_max_hp and seq.state.rules.signed_contracts.size() == 2, "Respawn at checkpoint 3 must restore Phase 3, full HP, and 2 contracts")

	seq.debug_advance_boss_phase() # -> 4 (1 contract, checkpoint 4)
	_assert(seq.state.boss_checkpoint_phase == 4 and seq.state.rules.signed_contracts.size() == 1, "Phase 4 must lock checkpoint 4 with 1 contract")
	seq.state.player_hp = 0
	seq.apply_transition("BOSS_CHECKPOINT_RESPAWN")
	_assert(seq.state.boss_phase == 4 and seq.state.rules.signed_contracts.size() == 1, "Respawn at checkpoint 4 must restore Phase 4 and 1 contract")


func _test_boss_scene_orbit_tear_ending_and_return_no_orphans() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for boss scene check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl._on_debug_jump_boss()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.BOSS_FIGHT, "F9 must enter BOSS_FIGHT in scene")
	_assert(ctrl._lich_presence._orbit_nodes.size() == 4, "Lich must show 4 orbiting 3D contracts in Phase 1")

	ctrl._on_debug_boss_next_phase()
	_assert(ctrl._lich_presence._orbit_nodes.size() == 3, "Orbit must drop to 3 contracts after Phase 1 tear")

	for _i: int in range(4):
		ctrl._on_debug_boss_next_phase()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE and ctrl.sequencer.state.table_mode == "ENDING", "Boss completion must open ENDING table")

	ctrl._on_table_card_selected(0)
	ctrl.return_to_main_menu()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.MAIN_MENU, "return_to_main_menu must land cleanly in MAIN_MENU")

	var phys_count: int = 0
	var area_cls: String = "Area" + "3D"
	var stack: Array[Node] = [ctrl]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D or n.is_class(area_cls):
			phys_count += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_count == 0, "Boss scene must contain 0 physics/area nodes")

	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Boss scene check must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_encounter_preset_json_player_and_studio_no_orphans() -> void:
	# 1. JSON round-trip & export of sonnet_boss.json
	var sonnet: CBEncounterPreset = CBEncounterPreset.build_sonnet_reference_preset()
	var json_str: String = sonnet.to_json_string(true)
	var parsed: CBEncounterPreset = CBEncounterPreset.from_json_string(json_str)
	_assert(parsed != null and parsed.phases.size() == 5 and parsed.id == "sonnet_boss", "JSON round-trip must preserve all 5 Sonnet phases")
	var json_path: String = "res://data/encounters/sonnet_boss.json"
	var save_err: Error = sonnet.save_to_file(json_path)
	_assert(save_err == OK, "Must save sonnet_boss.json cleanly, err=%d" % int(save_err))
	var reloaded: CBEncounterPreset = CBEncounterPreset.load_from_file(json_path)
	_assert(reloaded != null and reloaded.phases.size() == 5, "Must reload sonnet_boss.json from disk")

	# 1b. CUSTOM_RECT (13x7) walled & unwalled + turn-bound cumulative arena_edits
	var st_custom := CBWorldState.new()
	st_custom.player_pos = Vector2i.ZERO
	CBBossArenaMorpher.apply_mask(st_custom, "CUSTOM_RECT", false, 13, 7, true)
	_assert(st_custom.grid.size() == 15 * 9, "CUSTOM_RECT 13x7 walled must have 15x9=135 cells")
	var bfs_c: Dictionary = CBForestBuilder.bfs_distances(st_custom.grid, st_custom.player_pos)
	_assert(bfs_c.size() == 13 * 7, "CUSTOM_RECT 13x7 walled must have 91 passable floor cells")

	var turn_preset := CBEncounterPreset.create_default_template()
	var ph0: Dictionary = turn_preset.phases[0]
	var te2: Dictionary = CBEncounterPreset.ensure_turn_entry(ph0, 2)
	(te2["arena_edits"] as Array).append({"x": 1, "y": 1, "tile": int(CBTypes.TileType.WALL)})
	var pl_turn := CBEncounterPlayer.new()
	pl_turn.load_preset(turn_preset)
	var pv0: CBWorldState = pl_turn.build_preview_state(0, 0)
	var pv1: CBWorldState = pl_turn.build_preview_state(0, 1)
	var pv2: CBWorldState = pl_turn.build_preview_state(0, 2)
	var pv3: CBWorldState = pl_turn.build_preview_state(0, 3)
	_assert(pv0.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.FLOOR), "Turn 2 edit must NOT appear on Turn 0")
	_assert(pv1.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.FLOOR), "Turn 2 edit must NOT appear on Turn 1")
	_assert(pv2.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.WALL), "Turn 2 edit MUST appear on Turn 2")
	_assert(pv3.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.WALL), "Turn 2 edit MUST persist on Turn 3")

	# 2. Clean default template check + CBEncounterPlayer stop condition BEACONS_CLAIMED
	var clean_tpl: CBEncounterPreset = CBEncounterPreset.create_default_template()
	_assert(clean_tpl.phases.size() == 1, "Default template must start with 1 clean phase")
	var clean_t0: Dictionary = (clean_tpl.phases[0]["turns"] as Array)[0] as Dictionary
	_assert((clean_t0["lich_moves"] as Array).is_empty() and (clean_t0["cutscene"] as Array).is_empty(), "Default template must have 0 HAND_SLAM and 0 intro cutscene lines")

	var tpl: CBEncounterPreset = CBEncounterPreset.create_default_template()
	tpl.phases[0]["stop_condition"] = {"type": "BEACONS_CLAIMED", "target_count": 1, "loop_from_turn": 0}
	tpl.phases[0]["tiles_override"] = [{"x": 0, "y": -2, "tile": int(CBTypes.TileType.BOSS_BEACON)}]
	var t0_e: Dictionary = CBEncounterPreset.ensure_turn_entry(tpl.phases[0], 0)
	(t0_e["cutscene"] as Array).append(CBScriptedSequence.step_lich_say("Тест", CBTypes.VoiceTone.MOCKING, "DRAMATIC_BANNER", false))
	(t0_e["lich_moves"] as Array).append({"move": "HAND_SLAM", "target_a": [2, 2], "target_b": [2, 2], "dir": [0, 0], "cells": [], "countdown": 2, "params": {"shape": "1X1"}})
	var ph2_t: Dictionary = CBEncounterPreset.make_empty_phase(1)
	ph2_t["initial_enemies"] = [{"x": 0, "y": -2, "archetype": int(CBTypes.EnemyArchetype.LICH_AVATAR), "hp": 1}]
	tpl.phases.append(ph2_t)

	var pl := CBEncounterPlayer.new()
	pl.load_preset(tpl)
	var st := CBWorldState.new()
	var pacing := CBPacingProfile.create_on_game()
	var init_res: Dictionary = pl.start_phase(st, 0, 0)
	_assert(not (init_res["cutscene"] as Array).is_empty(), "Turn 0 must return cutscene steps")
	_assert(st.boss_active_telegraphs.size() == 1, "Turn 0 must queue HAND_SLAM telegraph")

	# Step toward beacon at (0, -2) from (0, 3) -> 5 steps North
	for _s: int in range(5):
		var sr: Dictionary = pl.step_turn(st, Vector2i(0, -1), pacing)
		_assert(bool(sr["valid_turn"]), "Player step in encounter must succeed")
		if String(sr["transition"]) == "NEXT_PHASE":
			break
	_assert(pl.phase_index == 1, "Claiming BOSS_BEACON must advance to Phase 2 (index 1)")
	_assert(st.enemies.size() == 1 and st.enemies[0].archetype == CBTypes.EnemyArchetype.LICH_AVATAR, "Phase 2 must spawn initial LICH_AVATAR")

	# 3. Studio scene instantiation, layers, LMB drag / RMB erase, Edit <-> Playtest toggle, 0 physics & 0 orphans
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://tools/cb_boss_studio.tscn") as PackedScene
	_assert(packed != null, "cb_boss_studio.tscn must load cleanly")
	if packed == null:
		return
	var studio: CBBossStudio = packed.instantiate() as CBBossStudio
	get_root().add_child(studio)
	studio._ready()
	_assert(not studio._is_playtesting and studio.preset.phases.size() == 1, "Studio must initialize in Edit mode with clean 1-phase template")
	studio.set_layer(CBBossStudio.StudioLayer.TERRAIN)
	studio._on_grid_cell_clicked(Vector2i(1, 0), true)
	studio.set_layer(CBBossStudio.StudioLayer.OBJECTS)
	studio._on_grid_cell_clicked(Vector2i(2, 0), false)
	studio._on_grid_cell_erased(Vector2i(2, 0))
	studio.set_layer(CBBossStudio.StudioLayer.ATTACKS)
	studio._on_grid_cell_clicked(Vector2i(0, 0), false)
	studio._on_add_lich_move()
	_assert((CBEncounterPreset.ensure_turn_entry(studio._cur_phase(), 0)["lich_moves"] as Array).size() == 1, "Adding attack on Turn 0 must succeed")
	studio._on_grid_cell_erased(Vector2i(0, 0))
	_assert((CBEncounterPreset.ensure_turn_entry(studio._cur_phase(), 0)["lich_moves"] as Array).is_empty(), "RMB erase on ATTACKS layer must remove attack at (0, 0)")

	studio.toggle_playtest()
	_assert(studio._is_playtesting, "Studio must enter Playtest mode")
	studio._on_playtest_move(Vector2i(0, -1))
	studio.toggle_playtest()
	_assert(not studio._is_playtesting, "Studio must return to Edit mode cleanly")

	var phys_count: int = 0
	var area_cls: String = "Area" + "3D"
	var stack: Array[Node] = [studio]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D or n.is_class(area_cls):
			phys_count += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_count == 0, "Boss Studio scene must contain 0 physics/area nodes")

	get_root().remove_child(studio)
	studio.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Boss Studio must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_camera_rotation_all_four_sides() -> void:
	# 1. Input rotation across all 4 camera sides (W/S/A/D)
	_assert(CBTypes.rotate_input_dir(Vector2i(0, -1), CBTypes.CameraSide.SOUTH) == Vector2i(0, -1), "SOUTH W must be (0,-1)")
	_assert(CBTypes.rotate_input_dir(Vector2i(1, 0), CBTypes.CameraSide.SOUTH) == Vector2i(1, 0), "SOUTH D must be (1,0)")
	_assert(CBTypes.rotate_input_dir(Vector2i(0, -1), CBTypes.CameraSide.EAST) == Vector2i(-1, 0), "EAST W must move toward -X")
	_assert(CBTypes.rotate_input_dir(Vector2i(1, 0), CBTypes.CameraSide.EAST) == Vector2i(0, -1), "EAST D must move toward -Z")
	_assert(CBTypes.rotate_input_dir(Vector2i(0, -1), CBTypes.CameraSide.NORTH) == Vector2i(0, 1), "NORTH W must move toward +Z")
	_assert(CBTypes.rotate_input_dir(Vector2i(1, 0), CBTypes.CameraSide.NORTH) == Vector2i(-1, 0), "NORTH D must move toward -X")
	_assert(CBTypes.rotate_input_dir(Vector2i(0, -1), CBTypes.CameraSide.WEST) == Vector2i(1, 0), "WEST W must move toward +X")
	_assert(CBTypes.rotate_input_dir(Vector2i(1, 0), CBTypes.CameraSide.WEST) == Vector2i(0, 1), "WEST D must move toward +Z")

	# 2. Sequence step builder
	var cam_step: Dictionary = CBScriptedSequence.step_camera_side(CBTypes.CameraSide.NORTH, 0.5)
	_assert(String(cam_step.get("cmd", "")) == "CAMERA_SIDE" and int(cam_step.get("side", -1)) == 2, "step_camera_side must build CAMERA_SIDE step")

	# 3. Lich opposite placement for all 4 sides
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.board_min = Vector2i(-4, -4)
	st.board_max = Vector2i(4, 4)

	var lich := CBLichPresence3D.new()
	lich.frame_for_board(st, true, CBTypes.CameraSide.SOUTH)
	_assert(lich._body.position.z < -4.0 and absf(lich._body.rotation_degrees.y) < 1.0, "SOUTH camera must place Lich at North (-Z) yaw=0")
	lich.frame_for_board(st, true, CBTypes.CameraSide.EAST)
	_assert(lich._body.position.x < -4.0 and absf(lich._body.rotation_degrees.y - 90.0) < 1.0, "EAST camera must place Lich at West (-X) yaw=90")
	lich.frame_for_board(st, true, CBTypes.CameraSide.NORTH)
	_assert(lich._body.position.z > 4.0 and absf(absf(lich._body.rotation_degrees.y) - 180.0) < 1.0, "NORTH camera must place Lich at South (+Z) yaw=180")
	lich.frame_for_board(st, true, CBTypes.CameraSide.WEST)
	_assert(lich._body.position.x > 4.0 and absf(lich._body.rotation_degrees.y + 90.0) < 1.0, "WEST camera must place Lich at East (+X) yaw=-90")
	lich.free()

	# 4. MasterController camera side + rotated move
	var main_packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(main_packed != null, "contract_main.tscn must load cleanly")
	if main_packed != null:
		var ctrl: CBMasterController = main_packed.instantiate() as CBMasterController
		get_root().add_child(ctrl)
		ctrl._ready()
		ctrl.sequencer.debug_skip_tutorial()
		ctrl._rebuild_all(true)
		ctrl.set_camera_side(CBTypes.CameraSide.EAST, 0.0)
		_assert(ctrl.get_camera_side() == CBTypes.CameraSide.EAST, "MasterController must update camera_side to EAST")
		_assert(absf(ctrl._camera.rotation_degrees.y - 90.0) < 1.0, "MasterController camera yaw must be 90 on EAST")
		var before_pos: Vector2i = ctrl.sequencer.state.player_pos
		ctrl._on_move_requested(Vector2i(0, -1))
		var after_pos: Vector2i = ctrl.sequencer.state.player_pos
		if before_pos != after_pos:
			_assert(after_pos - before_pos == Vector2i(-1, 0), "Pressing W on EAST camera must step (-1, 0) in world grid")
		get_root().remove_child(ctrl)
		ctrl.free()

	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Camera rotation test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_custom_tear_line_draw_and_terrain_arena_morph() -> void:
	# 1. CUSTOM_TEAR removes exact custom cells & kills enemies on them
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(0, 3)
	st.add_enemy(Vector2i(1, 1), 2, false, CBTypes.EnemyArchetype.STALKER)
	var ct_mv: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, {
		"move": "CUSTOM_TEAR",
		"target_a": [1, 1],
		"target_b": [2, 1],
		"dir": [0, 0],
		"cells": [[1, 1], [2, 1]],
		"countdown": 1,
		"params": {},
	})
	_assert(ct_mv != null and ct_mv.move == CBTypes.LichMove.CUSTOM_TEAR and ct_mv.preview_cells.size() == 2, "CUSTOM_TEAR must build 2 preview cells")
	var ct_evs: Array[CBTypes.TurnEvent] = []
	CBBossChoreographer.execute_boss_move(st, ct_mv, ct_evs, {})
	_assert(not st.grid.has(Vector2i(1, 1)) and not st.grid.has(Vector2i(2, 1)), "CUSTOM_TEAR must erase both custom cells")
	_assert(st.enemies.is_empty(), "CUSTOM_TEAR must remove enemy standing on torn cell")

	# 2. ARENA_MORPH with center & post_edits populates grown/crumbled preview (>1 cell) and applies post_edits
	var st2 := CBWorldState.new()
	st2.stage = CBTypes.Stage.BOSS_FIGHT
	CBBossArenaMorpher.apply_mask(st2, "WALLED_9X9", false)
	var am_mv: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st2, {
		"move": "ARENA_MORPH",
		"target_a": [2, -1],
		"target_b": [2, -1],
		"dir": [0, 0],
		"cells": [],
		"countdown": 1,
		"params": {
			"mask": "CUSTOM_RECT",
			"width": 5,
			"height": 5,
			"walled": true,
			"center": [2, -1],
			"post_edits": [{"x": 2, "y": -1, "tile": int(CBTypes.TileType.BOSS_BEACON)}],
		},
	})
	_assert(am_mv != null and am_mv.preview_cells.size() > 1, "ARENA_MORPH must populate full future footprint")
	_assert((am_mv.params.get("crumbled_preview", []) as Array).size() > 1, "ARENA_MORPH must populate crumbled_preview")
	var am_evs: Array[CBTypes.TurnEvent] = []
	CBBossChoreographer.execute_boss_move(st2, am_mv, am_evs, {})
	_assert(st2.get_tile(Vector2i(2, -1)) == int(CBTypes.TileType.BOSS_BEACON), "ARENA_MORPH must apply post_edits on centered grid")

	# 3. Boss Studio: ARENA_MORPH removed from ALL_MOVES, CUSTOM_TEAR added, A->B drag & Terrain morph preview
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://tools/cb_boss_studio.tscn") as PackedScene
	_assert(packed != null, "cb_boss_studio.tscn must load cleanly")
	if packed != null:
		var studio: CBBossStudio = packed.instantiate() as CBBossStudio
		get_root().add_child(studio)
		studio._ready()
		_assert(not CBBossStudio.ALL_MOVES.has("ARENA_MORPH"), "ARENA_MORPH must be removed from Attacks ALL_MOVES")
		_assert(CBBossStudio.ALL_MOVES.has("CUSTOM_TEAR"), "CUSTOM_TEAR must be in Attacks ALL_MOVES")

		# Line draw A->B on SHIFT_ROW
		studio.set_layer(CBBossStudio.StudioLayer.ATTACKS)
		studio._move_opt.select(CBBossStudio.ALL_MOVES.find("SHIFT_ROW"))
		studio._update_ability_inspector_visibility()
		studio._on_grid_cell_clicked(Vector2i(-1, 0), false)
		studio._on_grid_cell_clicked(Vector2i(2, 0), true)
		_assert(int(studio._dist_spin.value) == 3, "Line drag (-1,0)->(2,0) must set distance=3")
		var d_arr: Array = CBBossStudio.DIR_OPTIONS[studio._dir_opt.selected]["dir"] as Array
		_assert(int(d_arr[0]) == 1 and int(d_arr[1]) == 0, "Line drag (-1,0)->(2,0) must set direction (+1,0)")

		# Terrain ARENA_MORPH + immediate same-turn preview & post_edit
		studio.set_layer(CBBossStudio.StudioLayer.TERRAIN)
		studio._morph_center = Vector2i(1, 0)
		studio._morph_opt.select(CBBossStudio.MASKS.find("CUSTOM_RECT"))
		studio._morph_w_spin.value = 5
		studio._morph_h_spin.value = 5
		studio._add_or_update_terrain_morph()
		var prev_st: CBWorldState = studio.player.build_preview_state(0, 0)
		_assert(prev_st.board_min == Vector2i(-2, -3) and prev_st.board_max == Vector2i(4, 3), "Same-turn preview must show centered 5x5 walled arena around (1,0)")

		get_root().remove_child(studio)
		studio.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Custom tear & morph test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_camera_mode_and_morph_recenter() -> void:
	var cm_step: Dictionary = CBScriptedSequence.step_camera_mode(CBTypes.CameraMode.FOLLOW_HERO)
	_assert(String(cm_step.get("cmd", "")) == "CAMERA_MODE" and int(cm_step.get("mode", -1)) == 1, "step_camera_mode must build CAMERA_MODE step")

	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://tools/cb_boss_studio.tscn") as PackedScene
	_assert(packed != null, "cb_boss_studio.tscn must load cleanly")
	if packed != null:
		var studio: CBBossStudio = packed.instantiate() as CBBossStudio
		get_root().add_child(studio)
		studio._ready()
		# Center on morphed arena in ARENA_CENTER mode
		studio.set_layer(CBBossStudio.StudioLayer.TERRAIN)
		studio._morph_center = Vector2i(3, -2)
		studio._morph_opt.select(CBBossStudio.MASKS.find("CUSTOM_RECT"))
		studio._morph_w_spin.value = 5
		studio._morph_h_spin.value = 5
		studio._add_or_update_terrain_morph()
		studio._refresh_preview()
		_assert(absf(studio._studio_camera_anchor.x - 3.0) < 0.01 and absf(studio._studio_camera_anchor.y - (-3.1)) < 0.01, "ARENA_CENTER camera anchor must shift to morphed arena center (3, -2)")

		# FOLLOW_HERO mode follows player
		studio._camera_mode_opt.select(CBTypes.CameraMode.FOLLOW_HERO)
		studio._cur_phase()["camera_mode"] = CBTypes.CameraMode.FOLLOW_HERO
		studio.toggle_playtest()
		_assert(studio._studio_camera_mode == CBTypes.CameraMode.FOLLOW_HERO, "Playtest must load phase camera_mode=FOLLOW_HERO")
		studio.toggle_playtest()

		get_root().remove_child(studio)
		studio.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Camera mode test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))
